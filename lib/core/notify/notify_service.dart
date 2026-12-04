import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// 本地推送通知服务。
/// 用于：定时任务触发提醒、专家消息通知等。
class NotifyService {
  NotifyService._();

  static final NotifyService instance = NotifyService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwin = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: darwin);
    await _plugin.initialize(settings);
    _initialized = true;
  }

  /// 发送一条通知。
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    await init();
    const android = AndroidNotificationDetails(
      'octop_channel',
      'Octop 通知',
      channelDescription: '定时任务与专家消息提醒',
      importance: Importance.high,
      priority: Priority.high,
    );
    const darwin = DarwinNotificationDetails();
    const details = NotificationDetails(android: android, iOS: darwin);
    await _plugin.show(id, title, body, details);
  }

  /// 请求权限（iOS 需要）。
  Future<void> requestPermissions() async {
    await init();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
  }
}
