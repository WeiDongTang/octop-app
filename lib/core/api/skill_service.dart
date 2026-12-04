import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 技能模型。
class Skill {
  final String slug;
  final String? name;
  final String? description;
  final bool enabled;
  final bool isPlugin;
  final Map<String, dynamic> raw;

  const Skill({
    required this.slug,
    this.name,
    this.description,
    this.enabled = true,
    this.isPlugin = false,
    this.raw = const {},
  });

  factory Skill.fromJson(Map<String, dynamic> json) => Skill(
        slug: json['slug']?.toString() ?? json['name']?.toString() ?? '',
        name: json['name']?.toString() ?? json['slug']?.toString(),
        description: json['description']?.toString(),
        enabled: json['enabled'] as bool? ?? true,
        isPlugin: json['is_plugin'] as bool? ?? false,
        raw: json,
      );
}

/// 技能 API（含 Skill Hub）。
class SkillService {
  SkillService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 已安装技能列表。
  Future<List<Skill>> list(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/skills');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['skills'] as List? ?? const []) : const []);
      return items
          .map((e) => Skill.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 启用/禁用技能。
  Future<void> setEnabled(String agentId, String slug, bool enabled) async {
    try {
      await _dio.put('/agents/$agentId/skills/$slug', data: {'enabled': enabled});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// Skill Hub 搜索。
  Future<List<Skill>> hubSearch(String agentId, String query) async {
    try {
      final resp = await _dio.get('/agents/$agentId/skills/hub/search',
          queryParameters: {'q': query});
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['results'] as List? ?? const []) : const []);
      return items
          .map((e) => Skill.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 从 Skill Hub 安装技能。
  Future<void> hubInstall(String agentId, String slug, {String? version}) async {
    try {
      await _dio.post('/agents/$agentId/skills/hub/install', data: {
        'slug': slug,
        if (version != null) 'version': version,
      });
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
