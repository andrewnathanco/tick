import 'package:material_ui/material_ui.dart';

/// Opens [child] in a bottom sheet with rounded top corners and a drag
/// handle. Drag it down or tap outside it to dismiss.
///
/// By default the sheet is only as tall as its contents. Set [fullHeight]
/// for a sheet that fills the screen below the status bar.
///
/// [child] scrolls inside the sheet if it doesn't fit. Set [scrollable] to
/// false when it handles scrolling itself, such as a `ListView`; give that a
/// `shrinkWrap: true` unless the sheet is [fullHeight].
///
/// The header is optional: a [title], with an optional [leading] widget such
/// as an avatar, and a round close button ([showClose], on by default for
/// full-height sheets).
///
/// Returns whatever the sheet is closed with, like `Navigator.pop`.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  required Widget child,
  String? title,
  Widget? leading,
  bool fullHeight = false,
  bool? showClose,
  bool scrollable = true,
  EdgeInsetsGeometry padding = AppSheet.defaultPadding,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true, // allow more than half the screen
    useSafeArea: true, // never go above the status bar
    showDragHandle: true,
    clipBehavior: Clip.antiAlias,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSheet.radius),
      ),
    ),
    // no colors here: they're fixed when the sheet opens. The theme's
    // (AppTheme's bottomSheetTheme) follow light and dark while it's open
    builder: (_) => AppSheet(
      title: title,
      leading: leading,
      fullHeight: fullHeight,
      showClose: showClose ?? fullHeight,
      scrollable: scrollable,
      padding: padding,
      child: child,
    ),
  );
}

/// The contents of a sheet opened with [showAppSheet]: an optional header,
/// then [child].
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.fullHeight = false,
    this.showClose = false,
    this.scrollable = true,
    this.padding = defaultPadding,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final bool fullHeight;
  final bool showClose;
  final bool scrollable;
  final EdgeInsetsGeometry padding;

  static const radius = 32.0;
  static const defaultPadding = EdgeInsets.fromLTRB(16, 8, 16, 24);

  bool get _hasHeader => title != null || leading != null || showClose;

  @override
  Widget build(BuildContext context) {
    Widget body = Padding(padding: padding, child: child);
    if (scrollable) body = SingleChildScrollView(child: body);

    return Padding(
      // keep text fields above the keyboard
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false, // the sheet already stops below the status bar
        child: Column(
          mainAxisSize: fullHeight ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (_hasHeader)
              _Header(title: title, leading: leading, showClose: showClose),
            fullHeight ? Expanded(child: body) : Flexible(child: body),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({this.title, this.leading, required this.showClose});

  final String? title;
  final Widget? leading;
  final bool showClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleText = title == null
        ? null
        : Text(
            title!,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          );

    final close = IconButton.filledTonal(
      tooltip: 'Close',
      icon: const Icon(Icons.close),
      style: IconButton.styleFrom(
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        foregroundColor: theme.colorScheme.onSurface,
        fixedSize: const Size.square(48),
      ),
      onPressed: () => Navigator.of(context).pop(),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: leading != null
            // with a leading widget: left-aligned, like a profile header
            ? Row(
                spacing: 16,
                children: [
                  leading!,
                  if (titleText != null) Expanded(child: titleText),
                  if (showClose) close,
                ],
              )
            // otherwise: centered title, close on the right
            : Stack(
                alignment: Alignment.center,
                children: [
                  ?titleText,
                  if (showClose)
                    Align(alignment: Alignment.centerRight, child: close),
                ],
              ),
      ),
    );
  }
}
