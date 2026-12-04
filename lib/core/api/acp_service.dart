import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// ACP（Agent Client Protocol）运行器 API。
class AcpService {
  AcpService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 当前用户全局运行器列表。
  Future<Map<String, dynamic>> list() async {
    try {
      final resp = await _dio.get('/acp');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 更新全局运行器。
  Future<void> update(Map<String, dynamic> payload) async {
    try {
      await _dio.put('/acp', data: payload);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 探测 runner（返回安装脚本和 Octop prompt）。
  Future<Map<String, dynamic>> probe(String command) async {
    try {
      final resp = await _dio.post('/acp/probe', data: {'command': command});
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 专家 ACP 配置（全局 runners + tool_enabled）。
  Future<Map<String, dynamic>> agentAcp(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/acp');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 切换专家的 acp_runner 工具开关。
  Future<void> toggleAgentTool(String agentId, bool enabled) async {
    try {
      await _dio.put('/agents/$agentId/acp/tool', data: {'enabled': enabled});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
