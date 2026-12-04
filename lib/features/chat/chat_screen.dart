import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/chat_service.dart';
import '../../core/ws/chat_ws.dart';

/// 聊天界面：专家会话流 + WebSocket 流式输出。
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  final List<ChatMessage> _messages = [];
  ChatWebSocket? _ws;
  StreamSubscription? _sub;
  bool _sending = false;
  String? _agentId;

  @override
  void dispose() {
    _sub?.cancel();
    _ws?.close();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _connect(String agentId) {
    _sub?.cancel();
    _ws?.close();
    _agentId = agentId;
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;

    final ws = ChatWebSocket(inst, agentId);
    _ws = ws;
    _sub = ws.stream.listen(_onEvent);
    ws.connect();
  }

  void _onEvent(ChatEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case ChatEventType.textDelta:
        _appendDelta(event.text ?? '');
        break;
      case ChatEventType.messageEnd:
      case ChatEventType.turnEnd:
        setState(() => _sending = false);
        break;
      case ChatEventType.error:
        final msg = event.data['message']?.toString() ?? '出错了';
        setState(() {
          _messages.add(ChatMessage(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            role: MessageRole.system,
            content: msg,
          ));
          _sending = false;
        });
        break;
      default:
        break;
    }
    _scrollToBottom();
  }

  void _appendDelta(String delta) {
    setState(() {
      if (_messages.isNotEmpty &&
          _messages.last.role == MessageRole.assistant &&
          _messages.last.streaming) {
        _messages[_messages.length - 1] =
            _messages.last.copyWith(content: _messages.last.content + delta);
      } else {
        _messages.add(ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          role: MessageRole.assistant,
          content: delta,
          streaming: true,
        ));
      }
    });
  }

  void _send() {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _ws == null) return;
    setState(() {
      _messages.add(ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        role: MessageRole.user,
        content: text,
      ));
      _sending = true;
    });
    _inputCtrl.clear();
    _ws!.send(text: text);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('对话'),
        actions: [
          if (_sending)
            IconButton(
              icon: const Icon(Icons.stop),
              onPressed: () => _ws?.stopGeneration(),
            ),
        ],
      ),
      body: Column(
        children: [
          if (_agentId == null) _AgentPicker(onPick: _connect),
          Expanded(
            child: _messages.isEmpty
                ? const Center(child: Text('选择一个专家开始对话'))
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length,
                    itemBuilder: (context, i) => _MessageBubble(
                      message: _messages[i],
                    ),
                  ),
          ),
          _InputBar(
            controller: _inputCtrl,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }
}

/// 专家选择器（简化版，M1 从专家列表拉取）。
class _AgentPicker extends ConsumerStatefulWidget {
  const _AgentPicker({required this.onPick});

  final void Function(String id) onPick;

  @override
  ConsumerState<_AgentPicker> createState() => _AgentPickerState();
}

class _AgentPickerState extends ConsumerState<_AgentPicker> {
  List<Map<String, String>> _agents = const [];
  String? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final inst = ref.read(instanceProvider).current;
    if (inst == null) return;
    try {
      final list = await AgentService(inst).list();
      if (mounted) {
        setState(() {
          _agents = list
              .map((a) => {'id': a.id, 'name': a.name})
              .toList();
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: DropdownButtonFormField<String>(
        initialValue: _selected,
        hint: const Text('选择专家'),
        items: _agents
            .map((a) => DropdownMenuItem(
                  value: a['id'],
                  child: Text(a['name'] ?? ''),
                ))
            .toList(),
        onChanged: (v) {
          setState(() => _selected = v);
          if (v != null) widget.onPick(v);
        },
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUser = message.role == MessageRole.user;
    final isSystem = message.role == MessageRole.system;
    if (isSystem) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            message.content,
            style: TextStyle(color: scheme.error, fontSize: 13),
          ),
        ),
      );
    }

    // iOS 消息气泡：用户蓝色，AI 深灰卡片。
    final bg = isUser ? kAppleBlue : scheme.surface;
    final fg = isUser ? Colors.white : scheme.onSurface;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: isUser
            ? Text(message.content, style: TextStyle(color: fg, fontSize: 15))
            : MarkdownBody(
                data: message.content,
                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                    .copyWith(p: TextStyle(color: fg, fontSize: 15)),
              ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.newline,
                decoration: InputDecoration(
                  hintText: '输入消息…',
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // iOS 风格圆形发送按钮。
            GestureDetector(
              onTap: sending ? null : onSend,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: sending
                      ? scheme.surfaceContainerHighest
                      : kAppleBlue,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.arrow_upward,
                  color: sending ? scheme.outline : Colors.white,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
