/// Octop API 错误封装。
///
/// 官方文档中每个端点返回结构化的 `error.code`（ErrorCode 枚举）与
/// `error.message`，这里统一解析并映射到本地化文案。
library;

class ApiException implements Exception {
  /// 原始 HTTP 状态码（无则为 -1）。
  final int statusCode;

  /// Octop 错误码字符串，例如 `AGENT_NOT_FOUND`。
  final String? code;

  /// 服务端返回的错误信息。
  final String message;

  const ApiException({
    required this.message,
    this.statusCode = -1,
    this.code,
  });

  @override
  String toString() => 'ApiException($statusCode, $code): $message';

  /// 是否为「令牌过期 / 未授权」，用于触发自动续期或重新登录。
  bool get isUnauthorized =>
      statusCode == 401 || code == 'TOKEN_EXPIRED' || code == 'UNAUTHORIZED';
}

/// Octop 官方 ErrorCode 枚举（摘录，随 API 文档同步）。
/// 详见 TencentCloud/Octop docs/api.md。
class ErrorCode {
  static const agentNotFound = 'AGENT_NOT_FOUND';
  static const agentNotRunning = 'AGENT_NOT_RUNNING';
  static const agentBusy = 'AGENT_BUSY';
  static const permissionDenied = 'PERMISSION_DENIED';
  static const unauthorized = 'UNAUTHORIZED';
  static const tokenExpired = 'TOKEN_EXPIRED';
  static const validationError = 'VALIDATION_ERROR';
  static const notFound = 'NOT_FOUND';
  static const conflict = 'CONFLICT';
  static const internalError = 'INTERNAL_ERROR';
  static const rateLimited = 'RATE_LIMITED';
  static const captchaRequired = 'CAPTCHA_REQUIRED';
  static const captchaInvalid = 'CAPTCHA_INVALID';
  static const accountLocked = 'ACCOUNT_LOCKED';
  static const invalidCredentials = 'INVALID_CREDENTIALS';
}
