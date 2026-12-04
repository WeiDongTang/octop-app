/// Octop 服务器实例模型。
///
/// Octop 是自托管平台，每个部署实例相互独立，
/// 移动端支持保存多个实例地址并一键切换。
class OctopInstance {
  final String id;
  final String name;

  /// 实例基础地址，例如 `https://octop.example.com`（不含 /api 后缀）。
  final String baseUrl;

  /// 登录用户名。
  final String username;

  /// 访问令牌（JWT），通过 flutter_secure_storage 加密保存，
  /// 正常情况下不落明文、不序列化到 Hive。
  final String? accessToken;

  /// 续签令牌。
  final String? refreshToken;

  /// 令牌过期时间戳（毫秒）。
  final int? tokenExpiresAt;

  /// 是否为当前选中实例。
  final bool isDefault;

  const OctopInstance({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.username,
    this.accessToken,
    this.refreshToken,
    this.tokenExpiresAt,
    this.isDefault = false,
  });

  /// 规整 baseUrl：去掉结尾的 `/api` 与多余斜杠。
  String get normalizedBaseUrl {
    var u = baseUrl.trim();
    if (u.endsWith('/')) u = u.substring(0, u.length - 1);
    if (u.endsWith('/api')) u = u.substring(0, u.length - 4);
    return u;
  }

  /// 完整 API 前缀，例如 `https://octop.example.com/api`。
  String get apiBase => '$normalizedBaseUrl/api';

  OctopInstance copyWith({
    String? name,
    String? baseUrl,
    String? username,
    String? accessToken,
    String? refreshToken,
    int? tokenExpiresAt,
    bool? isDefault,
    bool clearTokens = false,
  }) {
    return OctopInstance(
      id: id,
      name: name ?? this.name,
      baseUrl: baseUrl ?? this.baseUrl,
      username: username ?? this.username,
      accessToken: clearTokens ? null : (accessToken ?? this.accessToken),
      refreshToken: clearTokens ? null : (refreshToken ?? this.refreshToken),
      tokenExpiresAt:
          clearTokens ? null : (tokenExpiresAt ?? this.tokenExpiresAt),
      isDefault: isDefault ?? this.isDefault,
    );
  }

  /// 用于 Hive 持久化的纯数据版本（不含令牌）。
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'baseUrl': baseUrl,
        'username': username,
        'isDefault': isDefault,
      };

  factory OctopInstance.fromJson(Map<String, dynamic> json) => OctopInstance(
        id: json['id'] as String,
        name: json['name'] as String,
        baseUrl: json['baseUrl'] as String,
        username: json['username'] as String? ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
      );
}
