import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../api/instance.dart';

/// 聊天流事件类型。
enum ChatEventType {
  /// 助手增量文本输出。
  textDelta,

  /// 一条消息开始。
  messageStart,

  /// 一条消息结束。
  messageEnd,

  /// 本轮（turn）开始。
  turnStart,

  /// 本轮结束。
  turnEnd,

  /// 工具调用开始。
  toolCall,

  /// 工具调用结果。
  toolResult,

  /// 错误。
  error,

  /// 状态/心跳。
  status,

  /// 未知事件。
  unknown,
}

/// 解析后的聊天流事件。
class ChatEvent {
  final ChatEventType type;
  final Map<String, dynamic> data;

  const ChatEvent(this.type, this.data);

  String? get text => data['text']?.toString() ?? data['delta']?.toString();

  bool get isTextDelta => type == ChatEventType.textDelta;
}

/// Octop 聊天 WebSocket 客户端。
///
/// 官方聊天通过 `WS /agents/{id}/chat/ws` 进行，事件流包含
/// turn 生命周期、消息增量、工具调用等。这里做事件解析与重连。
class ChatWebSocket {
  ChatWebSocket(this.instance, this.agentId);

  final OctopInstance instance;
  final String agentId;

  WebSocketChannel? _channel;
  StreamSubscription? _sub;
  bool _closed = false;

  final _controller = StreamController<ChatEvent>.broadcast();

  Stream<ChatEvent> get stream => _controller.stream;

  /// 构建 WebSocket URL：http->ws, https->wss。
  Uri _wsUri() {
    final base = instance.normalizedBaseUrl;
    final wsBase = base
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    final token = instance.accessToken ?? '';
    return Uri.parse('$wsBase/api/agents/$agentId/chat/ws?token=$token');
  }

  void connect() {
    _closed = false;
    _channel = WebSocketChannel.connect(_wsUri());
    _sub = _channel!.stream.listen(
      _onData,
      onError: (e) {
        if (!_closed) {
          _controller.add(ChatEvent(ChatEventType.error, {'message': '$e'}));
        }
      },
      onDone: () {
        if (!_closed) {
          _controller
              .add(const ChatEvent(ChatEventType.status, {'closed': true}));
        }
      },
    );
  }

  void _onData(dynamic raw) {
    if (raw is String) {
      _parse(raw);
    }
  }

  void _parse(String raw) {
    // 尝试按 JSON 解析；失败则当作纯文本增量。
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _controller.add(_mapEvent(decoded));
        return;
      }
      _controller.add(ChatEvent(ChatEventType.textDelta, {'text': raw}));
    } catch (_) {
      _controller.add(ChatEvent(ChatEventType.textDelta, {'text': raw}));
    }
  }

  ChatEvent _mapEvent(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? data['event']?.toString() ?? '';
    final payload = (data['data'] is Map<String, dynamic>)
        ? data['data'] as Map<String, dynamic>
        : data;
    switch (type) {
      case 'text':
      case 'delta':
      case 'token':
      case 'message_delta':
        return ChatEvent(ChatEventType.textDelta, payload);
      case 'message_start':
      case 'assistant_message_start':
        return ChatEvent(ChatEventType.messageStart, payload);
      case 'message_end':
      case 'message_complete':
      case 'assistant_message_end':
        return ChatEvent(ChatEventType.messageEnd, payload);
      case 'turn_start':
        return ChatEvent(ChatEventType.turnStart, payload);
      case 'turn_end':
      case 'turn_complete':
        return ChatEvent(ChatEventType.turnEnd, payload);
      case 'tool_call':
      case 'tool_start':
        return ChatEvent(ChatEventType.toolCall, payload);
      case 'tool_result':
      case 'tool_end':
        return ChatEvent(ChatEventType.toolResult, payload);
      case 'error':
        return ChatEvent(ChatEventType.error, payload);
      case 'status':
      case 'ping':
      case 'pong':
        return ChatEvent(ChatEventType.status, payload);
      default:
        // 有些实现直接发 {text: ...}
        if (payload['text'] != null || payload['delta'] != null) {
          return ChatEvent(ChatEventType.textDelta, payload);
        }
        return ChatEvent(ChatEventType.unknown, payload);
    }
  }

  /// 发送一条用户消息。
  void send({
    required String text,
    String? sessionId,
    List<Map<String, dynamic>>? attachments,
  }) {
    final msg = {
      'type': 'user_message',
      'text': text,
      if (sessionId != null) 'session_id': sessionId,
      if (attachments != null) 'attachments': attachments,
    };
    _channel?.sink.add(jsonEncode(msg));
  }

  /// 中途打断 / 引导（mid-turn steering）。
  void steer(String text) {
    _channel?.sink.add(jsonEncode({'type': 'steer', 'text': text}));
  }

  /// 停止当前生成。
  void stopGeneration() {
    _channel?.sink.add(jsonEncode({'type': 'stop'}));
  }

  Future<void> close() async {
    _closed = true;
    await _sub?.cancel();
    await _channel?.sink.close();
    await _controller.close();
  }
}
