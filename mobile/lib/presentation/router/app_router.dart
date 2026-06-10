import 'package:go_router/go_router.dart';
import '../screens/add_task_screen.dart';
import '../screens/task_detail_screen.dart';
import '../screens/task_list_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'taskList',
      builder: (context, state) => const TaskListScreen(),
    ),
    GoRoute(
      path: '/task/:id',
      name: 'taskDetail',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return TaskDetailScreen(taskId: id);
      },
    ),
    GoRoute(
      path: '/add',
      name: 'addTask',
      builder: (context, state) => const AddTaskScreen(),
    ),
  ],
);
