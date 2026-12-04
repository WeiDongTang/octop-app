import 'package:dio/dio.dart';

import 'api_client.dart';
import 'errors.dart';
import 'instance.dart';

/// 认证相关 API：
/// - 健康检查 `/api/health`
/// - 首次初始化 `/api/setup/*`
/// - 登录 `/api/auth/login`
/// - 当前用户 `/api/auth/me`
class AuthService {
  AuthService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 健康检查：确认实例可达、服务正常。
  Future<bool> checkHealth() async {
    try {
      final resp = await _dio.get('/health');
      return resp.statusCode == 200;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 登录，返回 { accessToken, refreshToken, expiresAt, user }。
  Future<LoginResult> login({
    required String username,
    required String password,
    String? captchaToken,
    String? captchaAnswer,
  }) async {
    try {
      final resp = await _dio.post('/auth/login', data: {
        'username': username,
        'password': password,
        if (captchaToken != null) 'captcha_token': captchaToken,
        if (captchaAnswer != null) 'captcha_answer': captchaAnswer,
      });
      final data = resp.data as Map<String, dynamic>;
      final token = data['access_token'] ?? data['token'];
      final refresh = data['refresh_token'];
      final expiresIn = data['expires_in'];
      final expiresAt = expiresIn is num
          ? DateTime.now().millisecondsSinceEpoch + (expiresIn.toInt() * 1000)
          : null;
      return LoginResult(
        accessToken: token?.toString(),
        refreshToken: refresh?.toString(),
        tokenExpiresAt: expiresAt,
      );
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 当前登录用户信息。
  Future<Map<String, dynamic>> me() async {
    try {
      final resp = await _dio.get('/auth/me');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 注销。
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}

class LoginResult {
  final String? accessToken;
  final String? refreshToken;
  final int? tokenExpiresAt;

  const LoginResult({
    this.accessToken,
    this.refreshToken,
    this.tokenExpiresAt,
  });
}
