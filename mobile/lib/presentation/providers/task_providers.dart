import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/dio_client.dart';
import '../../data/datasources/task_local_datasource.dart';
import '../../data/datasources/task_remote_datasource.dart';
import '../../data/models/task_model.dart';
import '../../data/repositories/task_repository_impl.dart';
import '../../domain/repositories/task_repository.dart';

// ---------------------------------------------------------------------------
// Dependency providers
// ---------------------------------------------------------------------------

final dioClientProvider = Provider<DioClient>((_) => DioClient());

final taskRemoteDatasourceProvider = Provider<TaskRemoteDatasource>(
  (ref) => TaskRemoteDatasource(ref.read(dioClientProvider)),
);

final taskLocalDatasourceProvider = Provider<TaskLocalDatasource>(
  (_) => TaskLocalDatasource(),
);

final taskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepositoryImpl(
    remote: ref.read(taskRemoteDatasourceProvider),
    local: ref.read(taskLocalDatasourceProvider),
  ),
);

// ---------------------------------------------------------------------------
// State definitions
// ---------------------------------------------------------------------------

sealed class TaskListState {
  const TaskListState();
}

class TaskListInitial extends TaskListState {
  const TaskListInitial();
}

class TaskListLoading extends TaskListState {
  const TaskListLoading();
}

class TaskListLoaded extends TaskListState {
  final List<TaskModel> tasks;
  final bool hasMore;
  final bool isLoadingMore;

  const TaskListLoaded(
    this.tasks, {
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  TaskListLoaded copyWith({
    List<TaskModel>? tasks,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return TaskListLoaded(
      tasks ?? this.tasks,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class TaskListError extends TaskListState {
  final String message;
  const TaskListError(this.message);
}

// ---------------------------------------------------------------------------
// Task list notifier
// ---------------------------------------------------------------------------

class TaskListNotifier extends StateNotifier<TaskListState> {
  final TaskRepository _repository;
  static const int _limit = 20;
  int _page = 1;

  TaskListNotifier(this._repository) : super(const TaskListInitial());

  /// Loads (or reloads) the first page.
  Future<void> fetchTasks({bool forceRefresh = false}) async {
    state = const TaskListLoading();
    _page = 1;
    try {
      final result = await _repository.getTasks(
        page: 1,
        limit: _limit,
        forceRefresh: forceRefresh,
      );
      state = TaskListLoaded(result.items, hasMore: result.hasMore);
    } catch (e) {
      state = TaskListError(e.toString());
    }
  }

  /// Appends the next page. No-op when already loading or no pages remain.
  Future<void> loadMore() async {
    final current = state;
    if (current is! TaskListLoaded) return;
    if (!current.hasMore || current.isLoadingMore) return;

    state = current.copyWith(isLoadingMore: true);
    try {
      final next = await _repository.getTasks(page: _page + 1, limit: _limit);
      _page += 1;
      state = TaskListLoaded(
        [...current.tasks, ...next.items],
        hasMore: next.hasMore,
        isLoadingMore: false,
      );
    } catch (e) {
      // Keep what we have; let the UI surface the error.
      state = current.copyWith(isLoadingMore: false);
      rethrow;
    }
  }

  /// Toggles a task's status with an optimistic update and rollback on failure.
  Future<void> toggleStatus(String id, String currentStatus) async {
    final newStatus = currentStatus == 'done' ? 'pending' : 'done';
    final previous = state;

    if (state is TaskListLoaded) {
      final loaded = state as TaskListLoaded;
      final updated = loaded.tasks
          .map((t) => t.id == id ? t.copyWith(status: newStatus) : t)
          .toList();
      state = loaded.copyWith(tasks: updated);
    }

    try {
      await _repository.updateStatus(id, newStatus);
    } catch (_) {
      state = previous; // Rollback on failure
      rethrow;
    }
  }
}

final taskListProvider =
    StateNotifierProvider<TaskListNotifier, TaskListState>(
  (ref) => TaskListNotifier(ref.read(taskRepositoryProvider)),
);

// ---------------------------------------------------------------------------
// Task detail — simple FutureProvider family
// ---------------------------------------------------------------------------

final taskDetailProvider =
    FutureProvider.family<TaskModel, String>((ref, id) async {
  final repo = ref.read(taskRepositoryProvider);
  return repo.getTask(id);
});
