import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'errors.dart';
import 'instance.dart';

/// 全局实例状态。
class InstanceState {
  final List<OctopInstance> instances;
  final OctopInstance? current;
  final bool loading;

  const InstanceState({
    this.instances = const [],
    this.current,
    this.loading = false,
  });

  InstanceState copyWith({
    List<OctopInstance>? instances,
    OctopInstance? current,
    bool? loading,
  }) =>
      InstanceState(
        instances: instances ?? this.instances,
        current: current ?? this.current,
        loading: loading ?? this.loading,
      );
}

final instanceProvider =
    StateNotifierProvider<InstanceNotifier, InstanceState>((ref) {
  return InstanceNotifier();
});

/// 当前实例对应的 API 客户端。
final dioProvider = Provider<ApiClient?>((ref) {
  final current = ref.watch(instanceProvider).current;
  if (current == null) return null;
  return ApiClient.create(current);
});

class InstanceNotifier extends StateNotifier<InstanceState> {
  InstanceNotifier() : super(const InstanceState());

  void setInstances(List<OctopInstance> list) {
    final current = list.isEmpty
        ? null
        : (list.firstWhere((e) => e.isDefault, orElse: () => list.first));
    state = state.copyWith(instances: list, current: current);
  }

  void select(String id) {
    final inst = state.instances.firstWhere((e) => e.id == id);
    state = state.copyWith(
      instances: state.instances
          .map((e) => e.copyWith(isDefault: e.id == id))
          .toList(),
      current: inst,
    );
  }
}

/// 轻量封装 Dio，负责注入 baseUrl 与 JWT、解析错误。
class ApiClient {
  ApiClient._(this.instance);

  final OctopInstance instance;
  late final Dio dio = _build();

  static ApiClient create(OctopInstance instance) => ApiClient._(instance);

  Dio _build() {
    final d = Dio(BaseOptions(
      baseUrl: instance.apiBase,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 60),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    ));

    d.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = instance.accessToken;
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        // Octop 在续签响应头中返回新的访问令牌，自动回填。
        final newToken = response.headers.value('X-Octop-Access-Token');
        if (newToken != null && newToken.isNotEmpty) {
          _onTokenRefreshed(newToken);
        }
        handler.next(response);
      },
      onError: (e, handler) {
        handler.next(e);
      },
    ));

    return d;
  }

  void Function(String) _onTokenRefreshed = (_) {};

  void setOnTokenRefreshed(void Function(String) cb) => _onTokenRefreshed = cb;

  /// 解析 DioException 为统一的 [ApiException]。
  static ApiException toApiException(Object e) {
    if (e is ApiException) return e;
    if (e is DioException) {
      final resp = e.response;
      final status = resp?.statusCode ?? -1;
      String? code;
      String message = e.message ?? '请求失败';
      final data = resp?.data;
      if (data is Map && data['error'] is Map) {
        final err = data['error'] as Map;
        code = err['code']?.toString();
        message = err['message']?.toString() ?? message;
      } else if (data is Map && data['message'] is String) {
        message = data['message'] as String;
      }
      return ApiException(
        statusCode: status,
        code: code,
        message: message,
      );
    }
    return ApiException(message: e.toString());
  }
}
