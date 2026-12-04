import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 系统 API：健康检查、服务器信息、系统命令、用户管理。
class SystemService {
  SystemService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 健康检查。
  Future<Map<String, dynamic>> health() async {
    try {
      final resp = await _dio.get('/health');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 服务器信息。
  Future<Map<String, dynamic>> server() async {
    try {
      final resp = await _dio.get('/server');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 系统命令列表。
  Future<Map<String, dynamic>> commands() async {
    try {
      final resp = await _dio.get('/system/commands');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 执行系统命令（如重启）。
  Future<void> executeCommand(String source, String action) async {
    try {
      await _dio.post('/system/commands/$source/$action');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}

/// 用户模型（admin 接口）。
class OctopUser {
  final String id;
  final String username;
  final String role;
  final String? displayName;
  final String? email;
  final bool enabled;

  const OctopUser({
    required this.id,
    required this.username,
    required this.role,
    this.displayName,
    this.email,
    this.enabled = true,
  });

  factory OctopUser.fromJson(Map<String, dynamic> json) => OctopUser(
        id: json['id']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        role: json['role']?.toString() ?? 'user',
        displayName: json['display_name']?.toString(),
        email: json['email']?.toString(),
        enabled: json['enabled'] as bool? ?? true,
      );
}

/// 用户管理 API（admin 权限）。
class UserService {
  UserService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  Future<List<OctopUser>> list() async {
    try {
      final resp = await _dio.get('/users');
      final data = resp.data;
      final items = data is List ? data : const [];
      return items
          .map((e) => OctopUser.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  Future<OctopUser> create(Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.post('/users', data: payload);
      return OctopUser.fromJson(resp.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  Future<void> delete(String id) async {
    try {
      await _dio.delete('/users/$id');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  Future<void> resetPassword(String id, String newPassword) async {
    try {
      await _dio.post('/users/$id/reset-password',
          data: {'new_password': newPassword});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  Future<void> unlockLogin(String id) async {
    try {
      await _dio.post('/users/$id/unlock-login');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
