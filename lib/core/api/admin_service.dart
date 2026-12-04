import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 系统监控与用量 API（admin）。
class AdminService {
  AdminService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 概览：用户数、专家数等。
  Future<Map<String, dynamic>> overview() async {
    try {
      final resp = await _dio.get('/admin/overview');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 指标：消息总数、错误数、定时任务运行数等。
  Future<Map<String, dynamic>> metrics() async {
    try {
      final resp = await _dio.get('/admin/metrics');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 审计日志。
  Future<List<Map<String, dynamic>>> auditLog() async {
    try {
      final resp = await _dio.get('/admin/audit-log');
      final data = resp.data;
      if (data is List) return data.cast<Map<String, dynamic>>();
      return const [];
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 全局 token 用量（admin）。
  Future<Map<String, dynamic>> adminUsage() async {
    try {
      final resp = await _dio.get('/admin/usage');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 当前用户 token 用量。
  Future<Map<String, dynamic>> usageSummary() async {
    try {
      final resp = await _dio.get('/usage/summary');
      return resp.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
