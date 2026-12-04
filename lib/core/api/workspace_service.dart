import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 工作区文件项。
class WorkspaceEntry {
  final String name;
  final String path;
  final bool isDir;
  final int? size;
  final Map<String, dynamic> raw;

  const WorkspaceEntry({
    required this.name,
    required this.path,
    this.isDir = false,
    this.size,
    this.raw = const {},
  });

  factory WorkspaceEntry.fromJson(Map<String, dynamic> json) => WorkspaceEntry(
        name: json['name']?.toString() ?? '',
        path: json['path']?.toString() ?? json['name']?.toString() ?? '',
        isDir: json['is_dir'] as bool? ?? json['type']?.toString() == 'dir',
        size: (json['size'] as num?)?.toInt(),
        raw: json,
      );
}

/// 工作区文件 API。
class WorkspaceService {
  WorkspaceService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 列目录（默认 `.`）。
  Future<List<WorkspaceEntry>> tree(String agentId, {String path = '.'}) async {
    try {
      final resp = await _dio.get('/agents/$agentId/workspace/tree',
          queryParameters: {'path': path});
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['entries'] as List? ?? const []) : const []);
      return items
          .map((e) => WorkspaceEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 读取文本文件内容。
  Future<String> readFile(String agentId, String path) async {
    try {
      final resp = await _dio.get('/agents/$agentId/workspace/file',
          queryParameters: {'path': path});
      final data = resp.data;
      if (data is String) return data;
      if (data is Map && data['content'] is String) {
        return data['content'] as String;
      }
      return data?.toString() ?? '';
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 写入文本文件。
  Future<void> writeFile(String agentId, String path, String content) async {
    try {
      await _dio.put('/agents/$agentId/workspace/file',
          data: {'path': path, 'content': content});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除文件。
  Future<void> deleteFile(String agentId, String path) async {
    try {
      await _dio.delete('/agents/$agentId/workspace/file',
          queryParameters: {'path': path});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 上传文件（multipart）。
  Future<void> upload(
    String agentId,
    String path,
    String fileName,
    List<int> bytes,
  ) async {
    try {
      final form = FormData.fromMap({
        'path': path,
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      await _dio.post('/agents/$agentId/workspace/upload', data: form);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
