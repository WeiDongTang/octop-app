import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 模型供应商（Provider）模型。
class ModelProvider {
  final String id;
  final String name;
  final String kind;
  final String? baseUrl;
  final String? model;
  final Map<String, dynamic> raw;

  const ModelProvider({
    required this.id,
    required this.name,
    required this.kind,
    this.baseUrl,
    this.model,
    this.raw = const {},
  });

  factory ModelProvider.fromJson(Map<String, dynamic> json) => ModelProvider(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        kind: json['kind']?.toString() ?? '',
        baseUrl: json['base_url']?.toString(),
        model: json['model']?.toString(),
        raw: json,
      );
}

/// 模型供应商与模型 API。
class ProviderService {
  ProviderService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 供应商列表。
  Future<List<ModelProvider>> list() async {
    try {
      final resp = await _dio.get('/providers');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['providers'] as List? ?? const []) : const []);
      return items
          .map((e) => ModelProvider.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 测试供应商连通性。
  Future<Map<String, dynamic>> test(String id) async {
    try {
      final resp = await _dio.post('/providers/$id/test');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除供应商。
  Future<void> delete(String id) async {
    try {
      await _dio.delete('/providers/$id');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 已解析的模型列表。
  Future<List<Map<String, dynamic>>> models() async {
    try {
      final resp = await _dio.get('/models');
      final data = resp.data;
      if (data is List) return data.cast<Map<String, dynamic>>();
      return const [];
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 当前激活模型。
  Future<Map<String, dynamic>> activeModel() async {
    try {
      final resp = await _dio.get('/models/active');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 切换激活模型（admin）。
  Future<void> setActiveModel(String providerName, String model) async {
    try {
      await _dio.put('/models/active',
          data: {'provider_name': providerName, 'model': model});
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}

/// 连接器实例模型。
class ConnectorInstance {
  final String id;
  final String name;
  final String kind;
  final bool enabled;
  final Map<String, dynamic> raw;

  const ConnectorInstance({
    required this.id,
    required this.name,
    required this.kind,
    this.enabled = true,
    this.raw = const {},
  });

  factory ConnectorInstance.fromJson(Map<String, dynamic> json) =>
      ConnectorInstance(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        kind: json['kind']?.toString() ?? json['connector']?.toString() ?? '',
        enabled: json['enabled'] as bool? ?? true,
        raw: json,
      );
}

/// 连接器 API（目录、实例、OAuth）。
class ConnectorService {
  ConnectorService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 连接器目录。
  Future<List<Map<String, dynamic>>> catalog() async {
    try {
      final resp = await _dio.get('/connectors/catalog');
      final data = resp.data;
      if (data is List) return data.cast<Map<String, dynamic>>();
      if (data is Map && data['connectors'] is List) {
        return (data['connectors'] as List).cast<Map<String, dynamic>>();
      }
      return const [];
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 连接器实例列表。
  Future<List<ConnectorInstance>> instances() async {
    try {
      final resp = await _dio.get('/connector-instances');
      final data = resp.data;
      final items = data is List ? data : const [];
      return items
          .map((e) => ConnectorInstance.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 创建连接器实例。
  Future<ConnectorInstance> createInstance(Map<String, dynamic> payload) async {
    try {
      final resp = await _dio.post('/connector-instances', data: payload);
      return ConnectorInstance.fromJson(resp.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 删除连接器实例。
  Future<void> deleteInstance(String id) async {
    try {
      await _dio.delete('/connector-instances/$id');
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 测试连接器实例。
  Future<Map<String, dynamic>> testInstance(String id) async {
    try {
      final resp = await _dio.post('/connector-instances/$id/test');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 开始 OAuth 授权，返回授权 URL / state_id。
  Future<Map<String, dynamic>> startOAuth(String kind) async {
    try {
      final resp = await _dio.post('/connectors/oauth/$kind/start');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}

/// 语音 API（STT / TTS）。
class VoiceService {
  VoiceService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 当前语音配置（active TTS/STT）。
  Future<Map<String, dynamic>> active() async {
    try {
      final resp = await _dio.get('/voice/active');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 语音转文字（STT）。
  Future<String> stt(List<int> audio, {String? language}) async {
    try {
      final resp = await _dio.post('/voice/stt', data: {
        'audio': audio,
        if (language != null) 'language': language,
      });
      final data = resp.data;
      if (data is Map) {
        return data['text']?.toString() ?? '';
      }
      return data?.toString() ?? '';
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 文字转语音（TTS），返回音频字节。
  Future<List<int>> tts(String text, {String? voice}) async {
    try {
      final resp = await _dio.post(
        '/voice/tts',
        data: {'text': text, if (voice != null) 'voice': voice},
        options: Options(responseType: ResponseType.bytes),
      );
      return resp.data as List<int>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
