import Flutter
import UIKit
import UniformTypeIdentifiers

/// Lets Dart use a folder outside the app as a vault, such as an Obsidian
/// vault in iCloud Drive (Dart side: `ChannelFolderAccess`).
///
/// The folder is picked once with the system folder picker. iOS then gives a
/// bookmark: a saved permission that reopens the folder on later launches
/// without asking again. Files are read and written with file coordination,
/// so iCloud (and apps like Obsidian) see consistent files, and files iCloud
/// hasn't downloaded yet are downloaded first.
final class VaultFoldersPlugin: NSObject, FlutterPlugin, UIDocumentPickerDelegate {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "io.pickuptech.tick/folders",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(VaultFoldersPlugin(), channel: channel)
  }

  /// Folders opened this run, by the handle given to Dart. Only touched on
  /// [queue].
  private var open: [String: URL] = [:]

  /// Everything but the picker runs here, one call at a time, off the main
  /// thread: coordinated reads can wait on iCloud.
  private let queue = DispatchQueue(label: "io.pickuptech.tick.folders")

  /// The picker's caller, while it's showing.
  private var pendingPick: FlutterResult?

  /// How long to wait for iCloud to download a file before giving up.
  private static let downloadTimeout: TimeInterval = 30

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "pick":
      pick(result)
    case "open":
      run(result) { try self.openFolder(args["bookmark"] as? String ?? "") }
    case "close":
      run(result) {
        self.close(args["handle"] as? String ?? "")
        return nil
      }
    case "list":
      run(result) {
        let target = try self.target(args)
        return self.list(target.url, relative: target.path)
      }
    case "exists":
      run(result) { self.exists(try self.url(args)) }
    case "read":
      run(result) { try self.read(self.url(args)) }
    case "write":
      run(result) {
        try self.write(self.url(args), contents: args["contents"] as? String ?? "")
        return nil
      }
    case "delete":
      run(result) {
        try self.delete(self.url(args))
        return nil
      }
    case "modified":
      run(result) { try self.modified(self.url(args)) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: Picking

  private func pick(_ result: @escaping FlutterResult) {
    guard pendingPick == nil else {
      result(FlutterError(code: "failed", message: "The folder picker is already open", details: nil))
      return
    }
    guard let presenter = Self.topViewController() else {
      result(FlutterError(code: "failed", message: "Nowhere to show the folder picker", details: nil))
      return
    }
    let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.folder])
    picker.delegate = self
    picker.allowsMultipleSelection = false
    pendingPick = result
    presenter.present(picker, animated: true)
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let result = pendingPick else { return }
    pendingPick = nil
    guard let url = urls.first else {
      result(nil)
      return
    }
    let accessing = url.startAccessingSecurityScopedResource()
    defer { if accessing { url.stopAccessingSecurityScopedResource() } }
    do {
      let bookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
      result(["name": url.lastPathComponent, "bookmark": bookmark.base64EncodedString()])
    } catch {
      result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    pendingPick?(nil)
    pendingPick = nil
  }

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    var top = (windows.first { $0.isKeyWindow } ?? windows.first)?.rootViewController
    while let presented = top?.presentedViewController { top = presented }
    return top
  }

  // MARK: Opening

  /// Opens the folder a bookmark points to, and keeps it open until [close].
  /// Returns a handle for the other calls, and the bookmark to save next
  /// time (iOS sometimes asks for a fresh one).
  private func openFolder(_ bookmark: String) throws -> [String: Any] {
    guard let data = Data(base64Encoded: bookmark) else {
      throw FolderError.unavailable("The saved folder can't be read")
    }
    var stale = false
    let url: URL
    do {
      url = try URL(resolvingBookmarkData: data, options: [], relativeTo: nil, bookmarkDataIsStale: &stale)
    } catch {
      throw FolderError.unavailable("The folder was moved or deleted")
    }
    guard url.startAccessingSecurityScopedResource() else {
      throw FolderError.unavailable("Tick no longer has access to \"\(url.lastPathComponent)\"")
    }
    var isFolder: ObjCBool = false
    guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isFolder), isFolder.boolValue else {
      url.stopAccessingSecurityScopedResource()
      throw FolderError.unavailable("\"\(url.lastPathComponent)\" was moved or deleted")
    }

    var current = bookmark
    if stale, let fresh = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil) {
      current = fresh.base64EncodedString()
    }
    let handle = UUID().uuidString
    open[handle] = url
    return ["handle": handle, "bookmark": current]
  }

  private func close(_ handle: String) {
    open.removeValue(forKey: handle)?.stopAccessingSecurityScopedResource()
  }

  /// The file or folder a call is about. Dart checks paths too; this makes
  /// sure nothing outside the open folder is ever reached.
  private func url(_ args: [String: Any]) throws -> URL {
    try target(args).url
  }

  /// The file or folder a call is about, inside the open folder, and its
  /// path from there.
  ///
  /// The path is checked by its parts alone, not against the file system:
  /// iOS gives the same folder different paths depending on whether things
  /// exist yet (`/private/var/…` or `/var/…`).
  private func target(_ args: [String: Any]) throws -> (url: URL, path: String) {
    guard let handle = args["handle"] as? String, let root = open[handle] else {
      throw FolderError.unavailable("The folder isn't open")
    }
    let path = args["path"] as? String ?? ""
    let parts = path.split(separator: "/", omittingEmptySubsequences: false)
    let inside = path.isEmpty || (
      !path.hasPrefix("/") && !path.contains("\\")
        && parts.allSatisfy { !$0.isEmpty && $0 != "." && $0 != ".." }
    )
    guard inside else {
      throw FolderError.failed("\(path) is outside the folder")
    }
    let url = parts.reduce(root) { url, part in url.appendingPathComponent(String(part)) }
    return (path.isEmpty ? root : url, path)
  }

  // MARK: Files

  /// Where iCloud keeps a file it hasn't downloaded: `.name.icloud` beside it.
  private func placeholder(_ url: URL) -> URL {
    url.deletingLastPathComponent().appendingPathComponent(".\(url.lastPathComponent).icloud")
  }

  private func exists(_ url: URL) -> Bool {
    let files = FileManager.default
    return files.fileExists(atPath: url.path) || files.fileExists(atPath: placeholder(url).path)
  }

  /// Files directly in a folder, as paths from the vault's root, sorted.
  /// Hidden files are left out, but files still in iCloud are included by
  /// their real names.
  private func list(_ folder: URL, relative prefix: String) -> [String] {
    let entries: [URL]
    do {
      entries = try FileManager.default.contentsOfDirectory(
        at: folder,
        includingPropertiesForKeys: [.isRegularFileKey],
        options: []
      )
    } catch {
      return [] // no such folder
    }

    var names = Set<String>()
    for entry in entries {
      guard (try? entry.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true else { continue }
      var name = entry.lastPathComponent
      if name.hasPrefix("."), name.hasSuffix(".icloud") {
        name = String(name.dropFirst().dropLast(".icloud".count))
      }
      if name.isEmpty || name.hasPrefix(".") { continue }
      names.insert(name)
    }
    return names.sorted().map { prefix.isEmpty ? $0 : "\(prefix)/\($0)" }
  }

  /// The file's text, or nil if there's no file.
  private func read(_ url: URL) throws -> String? {
    guard exists(url) else { return nil }
    try download(url)

    var text: String?
    var failure: Error?
    var coordination: NSError?
    NSFileCoordinator(filePresenter: nil).coordinate(readingItemAt: url, options: [], error: &coordination) { url in
      do {
        text = try String(contentsOf: url, encoding: .utf8)
      } catch {
        failure = error
      }
    }
    if let error = coordination ?? failure { throw FolderError.failed(error.localizedDescription) }
    return text
  }

  /// Asks iCloud for a file that isn't on the device yet, and waits for it.
  private func download(_ url: URL) throws {
    let files = FileManager.default
    if files.fileExists(atPath: url.path) { return }
    try? files.startDownloadingUbiquitousItem(at: url)
    let deadline = Date().addingTimeInterval(Self.downloadTimeout)
    while !files.fileExists(atPath: url.path) {
      if Date() > deadline {
        throw FolderError.failed("\"\(url.lastPathComponent)\" didn't download from iCloud")
      }
      Thread.sleep(forTimeInterval: 0.2)
    }
  }

  /// Replaces the file's text in one go, creating it and its folders if
  /// needed.
  private func write(_ url: URL, contents: String) throws {
    var failure: Error?
    var coordination: NSError?
    NSFileCoordinator(filePresenter: nil).coordinate(writingItemAt: url, options: .forReplacing, error: &coordination) { url in
      do {
        try FileManager.default.createDirectory(
          at: url.deletingLastPathComponent(),
          withIntermediateDirectories: true
        )
        try contents.write(to: url, atomically: true, encoding: .utf8)
      } catch {
        failure = error
      }
    }
    if let error = coordination ?? failure { throw FolderError.failed(error.localizedDescription) }
  }

  private func delete(_ url: URL) throws {
    let files = FileManager.default
    let target = files.fileExists(atPath: url.path) ? url : placeholder(url)
    guard files.fileExists(atPath: target.path) else { return }

    var failure: Error?
    var coordination: NSError?
    NSFileCoordinator(filePresenter: nil).coordinate(writingItemAt: target, options: .forDeleting, error: &coordination) { url in
      do {
        try files.removeItem(at: url)
      } catch {
        failure = error
      }
    }
    if let error = coordination ?? failure { throw FolderError.failed(error.localizedDescription) }
  }

  /// When the file last changed, in milliseconds since 1970, or nil if
  /// there's no file.
  private func modified(_ url: URL) throws -> Int? {
    let files = FileManager.default
    let target = files.fileExists(atPath: url.path) ? url : placeholder(url)
    guard files.fileExists(atPath: target.path) else { return nil }
    // fresh values, not ones cached from an earlier look
    var fresh = target
    fresh.removeAllCachedResourceValues()
    let date = try fresh.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    return date.map { Int($0.timeIntervalSince1970 * 1000) }
  }

  // MARK: Running calls

  /// Runs [work] on [queue] and answers Dart on the main thread. [work]
  /// returns what Dart gets: nil, or a value Flutter can send (a string,
  /// number, bool, list or map of those). Anything else crashes the app,
  /// so calls with nothing to answer return nil explicitly.
  private func run(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      let answer: Any?
      do {
        answer = try work()
      } catch let error as FolderError {
        answer = error.flutterError
      } catch {
        answer = FlutterError(code: "failed", message: error.localizedDescription, details: nil)
      }
      DispatchQueue.main.async { result(answer) }
    }
  }
}

private enum FolderError: Error {
  /// The folder can't be reached: moved, deleted, or access was lost.
  case unavailable(String)
  case failed(String)

  var flutterError: FlutterError {
    switch self {
    case .unavailable(let message):
      return FlutterError(code: "unavailable", message: message, details: nil)
    case .failed(let message):
      return FlutterError(code: "failed", message: message, details: nil)
    }
  }
}
