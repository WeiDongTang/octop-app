import 'package:dio/dio.dart';

import 'api_client.dart';
import 'instance.dart';

/// 聊天消息角色。
enum MessageRole { user, assistant, system, tool }

/// 聊天消息模型。
class ChatMessage {
  final String id;
  final MessageRole role;
  final String content;

  /// 是否为流式输出中的占位消息（内容尚未完整）。
  final bool streaming;

  /// 工具调用/结果等结构化数据（用于折叠展示）。
  final Map<String, dynamic>? toolData;

  final DateTime? timestamp;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.streaming = false,
    this.toolData,
    this.timestamp,
  });

  ChatMessage copyWith({String? content, bool? streaming}) => ChatMessage(
        id: id,
        role: role,
        content: content ?? this.content,
        streaming: streaming ?? this.streaming,
        toolData: toolData,
        timestamp: timestamp,
      );

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final roleStr = json['role']?.toString() ?? 'assistant';
    return ChatMessage(
      id: json['id']?.toString() ?? json['message_id']?.toString() ?? '',
      role: _parseRole(roleStr),
      content: json['content']?.toString() ?? '',
      toolData: json['tool'] as Map<String, dynamic>?,
      timestamp: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString())
          : null,
    );
  }

  static MessageRole _parseRole(String s) {
    switch (s) {
      case 'user':
        return MessageRole.user;
      case 'system':
        return MessageRole.system;
      case 'tool':
        return MessageRole.tool;
      default:
        return MessageRole.assistant;
    }
  }
}

/// 会话模型。
class Session {
  final String id;
  final String title;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Session({
    required this.id,
    required this.title,
    this.createdAt,
    this.updatedAt,
  });

  factory Session.fromJson(Map<String, dynamic> json) => Session(
        id: json['id']?.toString() ?? json['session_id']?.toString() ?? '',
        title: json['title']?.toString() ?? json['name']?.toString() ?? '',
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString())
            : null,
        updatedAt: json['updated_at'] != null
            ? DateTime.tryParse(json['updated_at'].toString())
            : null,
      );
}

/// 会话与历史消息 API。
class ChatService {
  ChatService(this.instance);

  final OctopInstance instance;

  Dio get _dio => ApiClient.create(instance).dio;

  /// 列出专家会话。
  Future<List<Session>> listSessions(String agentId) async {
    try {
      final resp =
          await _dio.get('/agents/$agentId/sessions');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['sessions'] as List? ?? const []) : const []);
      return items
          .map((e) => Session.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }

  /// 拉取会话历史消息。
  Future<List<ChatMessage>> history(String agentId, String sessionId) async {
    try {
      final resp = await _dio
          .get('/agents/$agentId/sessions/$sessionId/history');
      final data = resp.data;
      final items = data is List
          ? data
          : (data is Map ? (data['messages'] as List? ?? const []) : const []);
      return items
          .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiClient.toApiException(e);
    }
  }
}
