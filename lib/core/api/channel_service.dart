import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 通道模型。
class Channel {
  final String id;
  final String kind;
  final String name;
  final bool enabled;
  final Map<String, dynamic> raw;

  const Channel({
    required this.id,
    required this.kind,
    required this.name,
    this.enabled = true,
    this.raw = const {},
  });

  factory Channel.fromJson(Map<String, dynamic> json) => Channel(
        id: json['id']?.toString() ?? json['cid']?.toString() ?? '',
        kind: json['kind']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        enabled: json['enabled'] as bool? ?? true,
        raw: json,
      );
}

/// IM 通道 API（飞书/钉钉/微信/企微等）。
class ChannelService {
  ChannelService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 通道列表。
  Future<List<Channel>> list(String agentId) async {
    try {
      final resp = await _dio.get('/agents/$agentId/channels');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['channels'] as List? ?? const []) : const []);
      return items
          .map((e) => Channel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 创建通道。
  Future<Channel> create(String agentId, Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.post('/agents/$agentId/channels', data: payload);
      return Channel.fromJson(resp.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除通道。
  Future<void> delete(String agentId, String channelId) async {
    try {
      await _dio.delete('/agents/$agentId/channels/$channelId');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 测试通道连通性。
  Future<Map<String, dynamic>> test(String agentId, String channelId) async {
    try {
      final resp = await _dio.post('/agents/$agentId/channels/$channelId/test');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 生成平台二维码（wecom / weixin / feishu / yuanbao）。
  Future<Map<String, dynamic>> generateQrcode(
    String agentId,
    String platform,
  ) async {
    try {
      final resp = await _dio
          .post('/agents/$agentId/channels/$platform/qrcode/generate');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
