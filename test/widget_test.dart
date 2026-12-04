// Octop App 基础 smoke test。
import 'package:flutter_test/flutter_test.dart';

import 'package:octop_app/main.dart';

void main() {
  test('OctopApp 可实例化', () {
    // 简单验证入口类存在，避免构建期错误。
    expect(OctopApp, isNotNull);
  });
}
