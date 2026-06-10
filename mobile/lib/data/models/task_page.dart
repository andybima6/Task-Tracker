import 'task_model.dart';

/// A single page of tasks plus the metadata needed to drive infinite scroll.
/// Mirrors the backend's `{ data, meta }` envelope.
class TaskPage {
  final List<TaskModel> items;
  final int page;
  final int totalPages;

  const TaskPage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  /// True when at least one more page can be fetched.
  bool get hasMore => page < totalPages;
}
