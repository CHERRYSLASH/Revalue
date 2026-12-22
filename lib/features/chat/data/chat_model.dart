class Message {
  final int id;
  final bool isMine;
  final String text;
  final DateTime sentAt;

  const Message({required this.id, required this.isMine, required this.text, required this.sentAt});

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id: json['id'],
        isMine: json['mine'],
        text: json['text'],
        sentAt: DateTime.fromMillisecondsSinceEpoch(json['sent_at'] * 1000),
      );
}

/// An answer from the server: the messages that are new, and whether the chat is still open.
class ChatUpdate {
  final List<Message> messages;
  final bool canSend;

  const ChatUpdate({required this.messages, required this.canSend});

  factory ChatUpdate.fromJson(Map<String, dynamic> json) => ChatUpdate(
        messages: [for (final message in json['messages']) Message.fromJson(message)],
        canSend: json['can_send'],
      );
}
