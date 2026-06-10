import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/app_theme.dart';
import '../providers/task_providers.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/loading_widget.dart';
import '../widgets/task_card.dart';

class TaskListScreen extends ConsumerStatefulWidget {
  const TaskListScreen({super.key});

  @override
  ConsumerState<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends ConsumerState<TaskListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Fetch on first build.
    Future.microtask(
      () => ref.read(taskListProvider.notifier).fetchTasks(),
    );
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  // Trigger the next page slightly before the very bottom for a smooth feel.
  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    try {
      await ref.read(taskListProvider.notifier).loadMore();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load more: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _onRefresh() async {
    await ref.read(taskListProvider.notifier).fetchTasks(forceRefresh: true);
  }

  void _onToggleStatus(String id, String currentStatus) async {
    try {
      await ref.read(taskListProvider.notifier).toggleStatus(id, currentStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus == 'done' ? 'Task marked as pending' : 'Task marked as done',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(taskListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _onRefresh,
          ),
        ],
      ),
      body: switch (state) {
        TaskListInitial() => const LoadingWidget(message: 'Initializing...'),
        TaskListLoading() => const LoadingWidget(message: 'Loading tasks...'),
        TaskListError(:final message) => ErrorStateWidget(
            message: message,
            onRetry: _onRefresh,
          ),
        TaskListLoaded(:final tasks, :final isLoadingMore) =>
          tasks.isEmpty
              ? EmptyStateWidget(
                  message: 'No tasks yet.\nTap + to create your first task.',
                  onAction: () => context.push('/add'),
                  actionLabel: 'Add Task',
                )
              : RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    // One extra slot for the trailing loader while fetching more.
                    itemCount: tasks.length + (isLoadingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= tasks.length) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 20),
                          child: Center(
                            child: SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      final task = tasks[index];
                      return TaskCard(
                        task: task,
                        onTap: () => context.push('/task/${task.id}'),
                        onToggleStatus: () => _onToggleStatus(task.id, task.status),
                      );
                    },
                  ),
                ),
      },
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}
