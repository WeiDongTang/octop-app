import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../api/instance.dart';

/// 聊天流事件类型（对齐 Octop harness stream chunk）。
enum ChatEventType {
  /// 文本增量 token（`{"type":"token","content":"..."}`）。
  token,

  /// 推理内容增量（`{"type":"reasoning","content":"..."}`）。
  reasoning,

  /// 工具调用开始。
  toolCall,

  /// 工具调用结果。
  toolResult,

  /// 本轮结束（`{"type":"done"}`）。
  done,

  /// 错误（`{"type":"error","message":"..."}`）。
  error,

  /// HITL 审批请求（`{"type":"hitl_required"}`）。
  hitlRequired,

  /// 心跳/状态。
  status,

  /// 未知事件。
  unknown,
}

/// 解析后的聊天流事件。
class ChatEvent {
  final ChatEventType type;
  final Map<String, dynamic> data;

  const ChatEvent(this.type, this.data);

  /// 文本增量内容。
  String? get text => data['content']?.toString();

  bool get isToken => type == ChatEventType.token;
}

/// Octop 聊天 WebSocket 客户端。
///
/// 官方协议：`WS /agents/{id}/chat/ws?token=<jwt>`。
/// - 发送帧：`{"type":"user_turn","text":"...","thread_id":...,"session_key":...}`
/// - 返回帧：harness stream chunk（`token` / `reasoning` / `tool_*` / `done` / `error`）。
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
    // 每个 frame 是单个 JSON 对象（可能带 "data:" 前缀，兼容 SSE 风格）。
    var line = raw.trim();
    if (line.startsWith('data:')) {
      line = line.substring(5).trim();
    }
    if (line.isEmpty) return;

    try {
      final decoded = jsonDecode(line);
      if (decoded is Map<String, dynamic>) {
        _controller.add(_mapEvent(decoded));
        return;
      }
    } catch (_) {
      // 非 JSON，忽略（也可能是心跳）。
    }
  }

  ChatEvent _mapEvent(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? '';
    switch (type) {
      case 'token':
        return ChatEvent(ChatEventType.token, data);
      case 'reasoning':
        return ChatEvent(ChatEventType.reasoning, data);
      case 'tool_call_chunk':
      case 'tool_call':
      case 'tool_start':
        return ChatEvent(ChatEventType.toolCall, data);
      case 'tool_result':
      case 'tool_end':
        return ChatEvent(ChatEventType.toolResult, data);
      case 'done':
        return ChatEvent(ChatEventType.done, data);
      case 'error':
        return ChatEvent(ChatEventType.error, data);
      case 'hitl_required':
        return ChatEvent(ChatEventType.hitlRequired, data);
      case 'pong':
      case 'status':
      case 'turn_status':
        return ChatEvent(ChatEventType.status, data);
      default:
        return ChatEvent(ChatEventType.unknown, data);
    }
  }

  /// 发送一条用户消息（`user_turn` 帧）。
  void send({
    required String text,
    String? threadId,
    String? sessionKey,
  }) {
    final msg = <String, dynamic>{
      'type': 'user_turn',
      'text': text,
      if (threadId != null) 'thread_id': threadId,
      if (sessionKey != null) 'session_key': sessionKey,
    };
    _channel?.sink.add(jsonEncode(msg));
  }

  /// 中途引导（mid-turn steering）。
  void steer(String text) {
    _channel?.sink.add(jsonEncode({
      'type': 'user_turn',
      'text': text,
      'delivery': 'steer',
    }));
  }

  /// 停止当前生成（cancel 需要 thread_id，这里用兼容方式）。
  void stopGeneration() {
    // Octop 协议里 cancel 需要 thread_id；无 thread_id 时无法精确 cancel。
    // 这里发送一个 steer 停止尝试，实际 stop 依赖会话管理。
    _channel?.sink.add(jsonEncode({'type': 'cancel'}));
  }

  Future<void> close() async {
    _closed = true;
    await _sub?.cancel();
    await _channel?.sink.close();
    await _controller.close();
  }
}
