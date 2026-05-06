import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageSender { user, bot, agent }

class ChatMessage {
  final String id;
  final String text;
  final MessageSender sender;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
  });

  factory ChatMessage.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    MessageSender sender;
    switch (data['sender']) {
      case 'bot':
        sender = MessageSender.bot;
        break;
      case 'agent':
        sender = MessageSender.agent;
        break;
      default:
        sender = MessageSender.user;
    }
    return ChatMessage(
      id: doc.id,
      text: data['text'] ?? '',
      sender: sender,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    String senderStr;
    switch (sender) {
      case MessageSender.bot:
        senderStr = 'bot';
        break;
      case MessageSender.agent:
        senderStr = 'agent';
        break;
      default:
        senderStr = 'user';
    }
    return {
      'text': text,
      'sender': senderStr,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}