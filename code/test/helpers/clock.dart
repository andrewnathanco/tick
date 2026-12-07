import 'package:tick/data/task_list_format.dart';

/// The time tests run at, passed to `ListsRepository(vault, now: testNow)`,
/// so the times stamped on items are known.
final testTime = DateTime(2026, 12, 3, 9, 30);
DateTime testNow() => testTime;

/// What an item added at [testTime] has after its text in the file.
const addedStamp = ' [added:: 2026-12-03T09:30]';

/// What an item changed at [testTime] has after its text in the file.
const updatedStamp = ' [updated:: 2026-12-03T09:30]';

/// An item as it is once added at [testTime], with ID [id].
TaskItem added(String text, [String? id]) =>
    TaskItem(text, added: testTime, id: id);

/// New item IDs in order, `id1`, `id2`…, passed to
/// `ListsRepository(vault, newId: countingIds())`, so the IDs given to
/// items are known.
String Function() countingIds() {
  var count = 0;
  return () => 'id${++count}';
}
