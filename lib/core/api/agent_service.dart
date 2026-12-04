import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// Agent（专家）数据模型。
class Agent {
  final String id;
  final String name;
  final String? description;
  final String? avatar;
  final String? personaMbti;
  final String? state; // running / stopped
  final String? defaultModel;
  final String? systemPrompt;
  final String? icon;
  final bool enabled;
  final int unreadCount;
  final Map<String, dynamic> raw;

  const Agent({
    required this.id,
    required this.name,
    this.description,
    this.avatar,
    this.personaMbti,
    this.state,
    this.defaultModel,
    this.systemPrompt,
    this.icon,
    this.enabled = true,
    this.unreadCount = 0,
    this.raw = const {},
  });

  factory Agent.fromJson(Map<String, dynamic> json) => Agent(
        id: json['id']?.toString() ?? json['agent_id']?.toString() ?? '',
        name: json['name']?.toString() ?? json['display_name']?.toString() ?? '',
        description: json['description']?.toString(),
        avatar: json['avatar']?.toString(),
        personaMbti:
            json['persona_mbti']?.toString() ?? json['personaMbti']?.toString(),
        state: json['state']?.toString() ?? json['status']?.toString(),
        defaultModel: json['default_model']?.toString(),
        systemPrompt: json['system_prompt']?.toString(),
        icon: json['icon']?.toString(),
        enabled: json['enabled'] as bool? ?? true,
        unreadCount: (json['unread_count'] as num?)?.toInt() ?? 0,
        raw: json,
      );

  bool get isRunning => state == 'running';
}

/// Agent（专家）相关 API。
class AgentService {
  AgentService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 列出当前用户的专家。
  Future<List<Agent>> list({String scope = 'mine'}) async {
    try {
      final resp = await _dio.get('/agents', queryParameters: {'scope': scope});
      final data = resp.data;
      final items = _extractList(data);
      return items.map((e) => Agent.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 单个专家详情。
  Future<Agent> get(String id) async {
    try {
      final resp = await _dio.get('/agents/$id');
      final data = resp.data;
      final map = data is Map
          ? (data['agent'] as Map<String, dynamic>? ?? data as Map<String, dynamic>)
          : <String, dynamic>{};
      return Agent.fromJson(map);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 创建专家。
  Future<Agent> create(Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.post('/agents', data: payload);
      final data = resp.data;
      final map = data is Map
          ? (data['agent'] as Map<String, dynamic>? ?? data as Map<String, dynamic>)
          : <String, dynamic>{};
      return Agent.fromJson(map);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 启动专家。
  Future<void> start(String id) async {
    try {
      await _dio.post('/agents/$id/start');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 停止专家。
  Future<void> stop(String id) async {
    try {
      await _dio.post('/agents/$id/stop');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 重载专家。
  Future<void> reload(String id) async {
    try {
      await _dio.post('/agents/$id/reload');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除专家。
  Future<void> delete(String id) async {
    try {
      await _dio.delete('/agents/$id');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 更新专家（PATCH，body 为 create body 的子集）。
  Future<Agent> update(String id, Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.patch('/agents/$id', data: payload);
      final data = resp.data;
      final map = data is Map
          ? (data['agent'] as Map<String, dynamic>? ?? data as Map<String, dynamic>)
          : <String, dynamic>{};
      return Agent.fromJson(map);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 标记已读（清除未读角标）。
  Future<void> markRead(String id) async {
    try {
      await _dio.post('/agents/$id/read');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 专家运行状态详情。
  Future<Map<String, dynamic>> status(String id) async {
    try {
      final resp = await _dio.get('/agents/$id/status');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 工具设置（built-in + 插件工具，含 enable/disableable 标记）。
  Future<Map<String, dynamic>> toolSettings(String id) async {
    try {
      final resp = await _dio.get('/agents/$id/tool-settings');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 切换单个工具的启用状态（热同步，无需 reload）。
  Future<void> toggleTool(
    String id,
    String toolName, {
    required bool enabled,
    String? pluginId,
  }) async {
    try {
      await _dio.patch('/agents/$id/tool-settings/$toolName', data: {
        'enabled': enabled,
        if (pluginId != null) 'plugin_id': pluginId,
      });
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  List _extractList(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      for (final key in ['agents', 'items', 'results', 'data']) {
        final v = data[key];
        if (v is List) return v;
      }
    }
    return const [];
  }
}
