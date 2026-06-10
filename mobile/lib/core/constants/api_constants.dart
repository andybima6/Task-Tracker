abstract class ApiConstants {
  /// Base URL — change to your machine's IP for physical device testing.
  /// Android emulator: 10.0.2.2
  /// iOS simulator / desktop: localhost
 static const String baseUrl = 'http://localhost:8000/api';

  static const String tasks = '/tasks';
  static String taskById(String id) => '/tasks/$id';
  static String taskStatus(String id) => '/tasks/$id/status';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);
}
