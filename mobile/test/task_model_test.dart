import 'package:flutter_test/flutter_test.dart';
import 'package:task_tracker/data/models/task_model.dart';

void main() {
  group('TaskModel', () {
    final sampleJson = {
      '_id': '6650a1b2c3d4e5f6a7b8c9d0',
      'title': 'Test task',
      'description': 'A description for testing',
      'status': 'pending',
      'createdAt': '2025-06-01T10:00:00.000Z',
      'updatedAt': '2025-06-01T10:00:00.000Z',
    };

    test('fromJson creates correct model', () {
      final task = TaskModel.fromJson(sampleJson);

      expect(task.id, '6650a1b2c3d4e5f6a7b8c9d0');
      expect(task.title, 'Test task');
      expect(task.description, 'A description for testing');
      expect(task.status, 'pending');
      expect(task.isPending, true);
      expect(task.isDone, false);
    });

    test('fromJson handles "id" key (alternative to "_id")', () {
      final json = Map<String, dynamic>.from(sampleJson);
      json.remove('_id');
      json['id'] = 'alt-id-123';

      final task = TaskModel.fromJson(json);
      expect(task.id, 'alt-id-123');
    });

    test('toJson produces valid map', () {
      final task = TaskModel.fromJson(sampleJson);
      final json = task.toJson();

      expect(json['id'], task.id);
      expect(json['title'], task.title);
      expect(json['status'], 'pending');
    });

    test('copyWith updates only specified fields', () {
      final task = TaskModel.fromJson(sampleJson);
      final done = task.copyWith(status: 'done');

      expect(done.status, 'done');
      expect(done.isDone, true);
      expect(done.title, task.title); // unchanged
      expect(done.id, task.id); // unchanged
    });

    test('equality is based on id', () {
      final a = TaskModel.fromJson(sampleJson);
      final b = TaskModel.fromJson(sampleJson);
      expect(a, equals(b));
    });
  });
}
