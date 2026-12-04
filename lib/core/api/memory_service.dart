import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 记忆 API：每日记忆、MEMORY.md（strong）、USER.md（user）。
class MemoryService {
  MemoryService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 每日记忆文件列表。
  Future<List<String>> listDaily(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/memory/daily');
      final data = resp.data;
      if (data is List) return data.map((e) => e.toString()).toList();
      if (data is Map && data['files'] is List) {
        return (data['files'] as List).map((e) => e.toString()).toList();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 读取单个每日记忆。
  Future<String> readDaily(String agentId, String filename) async {
    try {
      final resp = await _dio.get('/agents/$agentId/memory/daily/$filename');
      return _asString(resp.data);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除单个每日记忆。
  Future<void> deleteDaily(String agentId, String filename) async {
    try {
      await _dio.delete('/agents/$agentId/memory/daily/$filename');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 读取 MEMORY.md（strong）。
  Future<String> readStrong(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/memory/strong');
      return _asString(resp.data);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 写入 MEMORY.md。
  Future<void> writeStrong(String agentId, String content) async {
    try {
      await _dio.put('/agents/$agentId/memory/strong', data: {'content': content});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 读取 USER.md。
  Future<String> readUser(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/memory/user');
      return _asString(resp.data);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 写入 USER.md。
  Future<void> writeUser(String agentId, String content) async {
    try {
      await _dio.put('/agents/$agentId/memory/user', data: {'content': content});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  String _asString(dynamic data) {
    if (data is String) return data;
    if (data is Map) {
      for (final key in ['content', 'text', 'data']) {
        final v = data[key];
        if (v is String) return v;
      }
    }
    return data?.toString() ?? '';
  }
}
