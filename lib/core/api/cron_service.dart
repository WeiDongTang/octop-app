import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 定时任务（Cron）模型。
class CronJob {
  final String id;
  final String? name;
  final String trigger;
  final String prompt;
  final String? sessionKey;
  final bool freshThread;
  final bool enabled;
  final String? model;
  final String? taskType;
  final Map<String, dynamic> raw;

  const CronJob({
    required this.id,
    this.name,
    required this.trigger,
    required this.prompt,
    this.sessionKey,
    this.freshThread = false,
    this.enabled = true,
    this.model,
    this.taskType,
    this.raw = const {},
  });

  factory CronJob.fromJson(Map<String, dynamic> json) => CronJob(
        id: json['id']?.toString() ?? json['cid']?.toString() ?? '',
        name: json['name']?.toString(),
        trigger: json['trigger']?.toString() ?? '',
        prompt: json['prompt']?.toString() ?? '',
        sessionKey: json['session_key']?.toString(),
        freshThread: json['fresh_thread'] as bool? ?? false,
        enabled: json['enabled'] as bool? ?? true,
        model: json['model']?.toString(),
        taskType: json['task_type']?.toString(),
        raw: json,
      );
}

/// 定时任务 API。
class CronService {
  CronService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 列出专家的定时任务。
  Future<List<CronJob>> list(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/cron');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['cron'] as List? ?? const []) : const []);
      return items
          .map((e) => CronJob.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 创建定时任务。
  Future<CronJob> create(String agentId, Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.post('/agents/$agentId/cron', data: payload);
      final data = resp.data;
      final map = data is Map
          ? (data['cron'] as Map<String, dynamic>? ?? data as Map<String, dynamic>)
          : <String, dynamic>{};
      return CronJob.fromJson(map);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 更新定时任务。
  Future<CronJob> update(
    String agentId,
    String cronId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final resp = await _dio
          .patch('/agents/$agentId/cron/$cronId', data: payload);
      final data = resp.data;
      final map = data is Map
          ? (data['cron'] as Map<String, dynamic>? ?? data as Map<String, dynamic>)
          : <String, dynamic>{};
      return CronJob.fromJson(map);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除定时任务。
  Future<void> delete(String agentId, String cronId) async {
    try {
      await _dio.delete('/agents/$agentId/cron/$cronId');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 立即运行（脱离计划）。
  Future<void> runNow(String agentId, String cronId) async {
    try {
      await _dio.post('/agents/$agentId/cron/$cronId/run-now');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
