import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../api/instance.dart';

/// 本地存储：
/// - 实例元数据（地址/用户名等）存 Hive
/// - 令牌（JWT）存 flutter_secure_storage（系统钥匙串/Keystore 加密）
class InstanceStore {
  InstanceStore._();

  static const _boxName = 'octop_instances';
  static const _key = 'instances';

  static final _secure = FlutterSecureStorage();

  static Future<Box> get _box async => Hive.openBox(_boxName);

  /// 读取所有实例（令牌从安全存储补充）。
  static Future<List<OctopInstance>> loadAll() async {
    final box = await _box;
    final raw = box.get(_key);
    if (raw == null) return const [];
    final list = (raw as List).cast<Map>();
    final result = <OctopInstance>[];
    for (final m in list) {
      final json = Map<String, dynamic>.from(m);
      final inst = OctopInstance.fromJson(json);
      final tokens = await _loadTokens(inst.id);
      result.add(inst.copyWith(
        accessToken: tokens['accessToken'],
        refreshToken: tokens['refreshToken'],
        tokenExpiresAt: tokens['expiresAt'],
      ));
    }
    return result;
  }

  /// 保存实例元数据（不含令牌）。
  static Future<void> saveMeta(OctopInstance inst) async {
    final box = await _box;
    final raw = box.get(_key);
    final list = raw == null ? <Map>[] : (raw as List).cast<Map>();
    final idx = list.indexWhere((e) => e['id'] == inst.id);
    final json = inst.toJson();
    if (idx >= 0) {
      list[idx] = json;
    } else {
      list.add(json);
    }
    await box.put(_key, list);
  }

  /// 删除实例及其令牌。
  static Future<void> remove(String id) async {
    final box = await _box;
    final raw = box.get(_key);
    if (raw != null) {
      final list = (raw as List).cast<Map>();
      list.removeWhere((e) => e['id'] == id);
      await box.put(_key, list);
    }
    await _secure.delete(key: 'token_$id');
    await _secure.delete(key: 'refresh_$id');
    await _secure.delete(key: 'expires_$id');
  }

  /// 保存令牌到安全存储。
  static Future<void> saveTokens(
    String id, {
    String? accessToken,
    String? refreshToken,
    int? expiresAt,
  }) async {
    if (accessToken != null) {
      await _secure.write(key: 'token_$id', value: accessToken);
    }
    if (refreshToken != null) {
      await _secure.write(key: 'refresh_$id', value: refreshToken);
    }
    if (expiresAt != null) {
      await _secure.write(key: 'expires_$id', value: '$expiresAt');
    }
  }

  static Future<Map<String, dynamic>> _loadTokens(String id) async {
    final access = await _secure.read(key: 'token_$id');
    final refresh = await _secure.read(key: 'refresh_$id');
    final expiresStr = await _secure.read(key: 'expires_$id');
    return {
      'accessToken': access,
      'refreshToken': refresh,
      'expiresAt': expiresStr != null ? int.tryParse(expiresStr) : null,
    };
  }
}

/// 简单的 JSON 工具（避免引入额外依赖用于枚举等）。
String jsonEncodeSafe(dynamic v) => jsonEncode(v);
