import '../../data/models/task_model.dart';
import '../../data/models/task_page.dart';

/// Repository contract — defines what the presentation layer can do
/// without knowing how data is fetched or stored.
abstract class TaskRepository {
  /// Fetches a page of tasks. Page 1 is cache-first (with offline fallback);
  /// later pages are fetched from the network for infinite scroll.
  Future<TaskPage> getTasks({
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
  });

  Future<TaskModel> getTask(String id);
  Future<TaskModel> createTask({required String title, required String description});
  Future<TaskModel> updateStatus(String id, String status);
}
