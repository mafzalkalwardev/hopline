class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.originId,
    required this.text,
    required this.createdAtMillis,
    required this.status,
    required this.direction,
    required this.hopCount,
    required this.path,
    required this.kind,
    this.sealedJson,
  });

  final String id;
  final String chatId;
  final String originId;
  final String text;
  final int createdAtMillis;
  final String status;
  final String direction;
  final int hopCount;
  final List<String> path;
  final String kind;
  final String? sealedJson;

  ChatMessage copy({String? text, String? status, String? sealedJson}) {
    return ChatMessage(
      id: id,
      chatId: chatId,
      originId: originId,
      text: text ?? this.text,
      createdAtMillis: createdAtMillis,
      status: status ?? this.status,
      direction: direction,
      hopCount: hopCount,
      path: path,
      kind: kind,
      sealedJson: sealedJson ?? this.sealedJson,
    );
  }
}
