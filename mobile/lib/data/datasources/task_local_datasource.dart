import 'dart:convert';
import 'package:hive/hive.dart';
import '../models/task_model.dart';
import '../models/task_page.dart';

/// Caches the first page of the task list for offline support.
///
/// Only page 1 is cached: it is what the user sees on launch, and keeping the
/// offline snapshot to a single page keeps the cache simple. Subsequent pages
/// are network-only.
class TaskLocalDatasource {
  static const String _boxName = 'tasks_cache';
  static const String _listKey = 'task_list';
  static const String _totalPagesKey = 'total_pages';
  static const String _timestampKey = 'cache_timestamp';
  static const Duration _cacheTtl = Duration(minutes: 5);

  Future<Box> get _box async => Hive.openBox(_boxName);

  Future<void> cacheFirstPage(TaskPage page) async {
    final box = await _box;
    final jsonList = page.items.map((t) => t.toJson()).toList();
    await box.put(_listKey, jsonEncode(jsonList));
    await box.put(_totalPagesKey, page.totalPages);
    await box.put(_timestampKey, DateTime.now().toIso8601String());
  }

  /// Returns the cached first page, or null when absent.
  ///
  /// When [ignoreTtl] is false the cache is treated as a freshness optimisation
  /// and expires after [_cacheTtl]. When true (offline fallback) age is ignored
  /// so the user still sees the last known data.
  Future<TaskPage?> getCachedFirstPage({bool ignoreTtl = false}) async {
    final box = await _box;
    final raw = box.get(_listKey);
    final timestamp = box.get(_timestampKey);
    if (raw == null || timestamp == null) return null;

    if (!ignoreTtl) {
      final cachedAt = DateTime.parse(timestamp as String);
      if (DateTime.now().difference(cachedAt) > _cacheTtl) return null;
    }

    final List<dynamic> decoded = jsonDecode(raw as String) as List<dynamic>;
    final items = decoded
        .map((json) => TaskModel.fromJson(json as Map<String, dynamic>))
        .toList();
    final totalPages = (box.get(_totalPagesKey) as int?) ?? 1;

    return TaskPage(items: items, page: 1, totalPages: totalPages);
  }

  Future<void> clearCache() async {
    final box = await _box;
    await box.clear();
  }
}
