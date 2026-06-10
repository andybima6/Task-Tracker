import '../../core/constants/api_constants.dart';
import '../../core/network/dio_client.dart';
import '../models/task_model.dart';
import '../models/task_page.dart';

class TaskRemoteDatasource {
  final DioClient _client;

  TaskRemoteDatasource(this._client);

  /// Fetches one page of tasks. Reads the `meta.totalPages` field so the caller
  /// can decide whether more pages remain (drives infinite scroll).
  Future<TaskPage> getTasks({int page = 1, int limit = 20}) async {
    final response = await _client.get(
      ApiConstants.tasks,
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = response.data as Map<String, dynamic>;
    final List<dynamic> items = data['data'] as List<dynamic>;
    final meta = data['meta'] as Map<String, dynamic>?;
    final totalPages = (meta?['totalPages'] as int?) ?? 1;

    return TaskPage(
      items: items
          .map((json) => TaskModel.fromJson(json as Map<String, dynamic>))
          .toList(),
      page: page,
      totalPages: totalPages,
    );
  }

  Future<TaskModel> getTask(String id) async {
    final response = await _client.get(ApiConstants.taskById(id));
    return TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TaskModel> createTask({
    required String title,
    required String description,
  }) async {
    final response = await _client.post(
      ApiConstants.tasks,
      data: {'title': title, 'description': description},
    );
    return TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<TaskModel> updateStatus(String id, String status) async {
    final response = await _client.patch(
      ApiConstants.taskStatus(id),
      data: {'status': status},
    );
    return TaskModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }
}
