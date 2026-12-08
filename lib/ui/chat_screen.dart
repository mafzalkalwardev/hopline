import 'package:material_ui/material_ui.dart';
import 'package:hopline/domain/chat_message.dart';
import 'package:hopline/session/mesh_controller.dart';
import 'package:hopline/ui/hop_entrance.dart';
import 'package:hopline/ui/theme.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({
    super.key,
    required this.controller,
    required this.chatId,
    required this.title,
  });

  final MeshController controller;
  final String chatId;
  final String title;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final error = await widget.controller.sendText(widget.chatId, _text.text);
    if (!mounted) {
      return;
    }
    setState(() => _error = error);
    if (error == null) {
      _text.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final messages = widget.controller.messages
                .where((message) => message.chatId == widget.chatId)
                .toList();
            return Column(
              children: [
                Expanded(
                  child: messages.isEmpty
                      ? const Center(child: Text('Nothing on this hop yet.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            return _Bubble(message: messages[index]);
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('chat-input'),
                          controller: _text,
                          minLines: 1,
                          maxLines: 4,
                          decoration: InputDecoration(
                            hintText: 'Write a note',
                            errorText: _error,
                          ),
                          onSubmitted: (_) => _send(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        key: const Key('chat-send'),
                        onPressed: _send,
                        icon: const Icon(Icons.send),
                        tooltip: 'Send',
                        style: IconButton.styleFrom(
                          backgroundColor: HoplineColors.amber,
                          foregroundColor: HoplineColors.ink,
                          minimumSize: const Size(48, 48),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.direction == 'out';
    final scheme = Theme.of(context).colorScheme;
    final status = switch (message.status) {
      'pending' => 'Pending',
      'delivered' => 'Delivered',
      'sent' => 'Sent',
      'undecryptable' => 'Unreadable',
      _ => message.direction == 'in' && message.hopCount > 0
          ? '${message.hopCount} hops'
          : '',
    };
    return HopEntrance(
      incoming: !mine,
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Card(
            color: mine ? HoplineColors.field : scheme.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: mine ? HoplineColors.paper : scheme.onSurface,
                    ),
                  ),
                  if (status.isNotEmpty)
                    Text(
                      status,
                      style: TextStyle(
                        fontSize: 12,
                        color: mine
                            ? HoplineColors.amber
                            : scheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
