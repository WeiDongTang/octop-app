import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../app/theme.dart';
import '../../core/api/agent_service.dart';
import '../../core/api/api_client.dart';
import '../../core/api/chat_service.dart';
import '../../core/ws/chat_ws.dart';
import '../../shared/widgets/states.dart';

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

  final SpeechToText _speech = SpeechToText();
  bool _listening = false;

  @override
  void dispose() {
    _sub?.cancel();
    _ws?.close();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  /// 语音输入：本地 STT，识别结果填入输入框。
  Future<void> _startVoice() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize();
    if (!available) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('语音识别不可用')),
        );
      }
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        _inputCtrl.text = result.recognizedWords;
        setState(() {});
      },
      listenOptions: SpeechListenOptions(
        localeId: 'zh_CN',
        listenFor: const Duration(seconds: 30),
      ),
    );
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
      case ChatEventType.token:
        _appendDelta(event.text ?? '');
        break;
      case ChatEventType.reasoning:
        // 推理内容：暂时不展示，或可折叠。忽略以避免污染正文。
        break;
      case ChatEventType.toolCall:
      case ChatEventType.toolResult:
        // 工具调用：M1 阶段先忽略，后续做折叠卡片。
        break;
      case ChatEventType.done:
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
        timestamp: DateTime.now(),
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
                ? const EmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: '开始对话',
                    subtitle: '选择上方专家，发送第一条消息',
                  )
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
            onVoice: _startVoice,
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
  String? _error;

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
          // 默认选中第一个（如果还没选）。
          if (_selected == null && _agents.isNotEmpty) {
            _selected = _agents.first['id'];
            widget.onPick(_selected!);
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 16, color: scheme.error),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '专家列表加载失败',
                style: TextStyle(fontSize: 13, color: scheme.error),
              ),
            ),
            TextButton(
              onPressed: _load,
              child: const Text('重试', style: TextStyle(fontSize: 13)),
            ),
          ],
        ),
      );
    }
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

  String _formatTime(DateTime? t) {
    if (t == null) return '';
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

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
      child: GestureDetector(
        onLongPress: () => _copy(context),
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              isUser
                  ? Text(message.content,
                      style: TextStyle(color: fg, fontSize: 15))
                  : MarkdownBody(
                      data: message.content,
                      styleSheet: MarkdownStyleSheet.fromTheme(
                              Theme.of(context))
                          .copyWith(p: TextStyle(color: fg, fontSize: 15)),
                    ),
              if (message.timestamp != null) ...[
                const SizedBox(height: 4),
                Text(
                  _formatTime(message.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: fg.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: message.content));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已复制到剪贴板')),
      );
    }
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.sending,
    required this.onSend,
    required this.onVoice,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onVoice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(
          children: [
            // 麦克风按钮。
            GestureDetector(
              onTap: onVoice,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: scheme.surface,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.mic_none,
                  color: scheme.onSurface.withValues(alpha: 0.6),
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 8),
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
