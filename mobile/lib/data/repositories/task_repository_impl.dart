import '../../domain/repositories/task_repository.dart';
import '../datasources/task_local_datasource.dart';
import '../datasources/task_remote_datasource.dart';
import '../models/task_model.dart';
import '../models/task_page.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskRemoteDatasource _remote;
  final TaskLocalDatasource _local;

  TaskRepositoryImpl({
    required TaskRemoteDatasource remote,
    required TaskLocalDatasource local,
  })  : _remote = remote,
        _local = local;

  @override
  Future<TaskPage> getTasks({
    int page = 1,
    int limit = 20,
    bool forceRefresh = false,
  }) async {
    // Page 1 is cache-first (unless forcing a refresh). Later pages always go
    // to the network — they aren't part of the offline snapshot.
    if (page == 1 && !forceRefresh) {
      final cached = await _local.getCachedFirstPage();
      if (cached != null) return cached;
    }

    try {
      final result = await _remote.getTasks(page: page, limit: limit);
      if (page == 1) {
        await _local.cacheFirstPage(result);
      }
      return result;
    } catch (e) {
      // On network failure for the first page, fall back to stale cache so the
      // app still shows something offline.
      if (page == 1) {
        final stale = await _local.getCachedFirstPage(ignoreTtl: true);
        if (stale != null) return stale;
      }
      rethrow;
    }
  }

  @override
  Future<TaskModel> getTask(String id) async {
    return _remote.getTask(id);
  }

  @override
  Future<TaskModel> createTask({
    required String title,
    required String description,
  }) async {
    final task = await _remote.createTask(title: title, description: description);
    await _local.clearCache(); // Invalidate list cache
    return task;
  }

  @override
  Future<TaskModel> updateStatus(String id, String status) async {
    final task = await _remote.updateStatus(id, status);
    await _local.clearCache(); // Invalidate list cache
    return task;
  }
}
