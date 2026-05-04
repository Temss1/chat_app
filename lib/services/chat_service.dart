import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/chat_message.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static const String _geminiApiKey = 'AIzaSyCD4m4Q3FqQ-sjmNfjHm3QasMaEryS5sXQ';

  late GenerativeModel _model;
  late ChatSession _chatSession;

  ChatService() {
    _initAI();
  }

  void _initAI() {
    _model = GenerativeModel(
      model: 'gemini-1.5-flash-latest',
      apiKey: _geminiApiKey,
      systemInstruction: Content.system(
        '''You are a helpful and empathetic customer support assistant named Aria.
        Your role is to:
        - Listen carefully to user complaints and concerns
        - Respond with empathy and understanding
        - Provide helpful solutions or escalation paths
        - Be professional, friendly, and concise
        - Ask clarifying questions when needed
        - Always acknowledge the user frustration before offering solutions
        Keep responses brief (2-4 sentences) unless more detail is needed.''',
      ),
    );
    _chatSession = _model.startChat();
  }

  String get _userId => _auth.currentUser!.uid;

  CollectionReference get _messagesRef =>
      _firestore.collection('chats').doc(_userId).collection('messages');

  // Stream of messages (real-time)
  Stream<List<ChatMessage>> getMessages() {
    return _messagesRef
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList());
  }

  Future<void> sendMessage(String text) async {
  if (text.trim().isEmpty) return;

  // Save user message
  await _messagesRef.add({
    'text': text.trim(),
    'sender': 'user',
    'timestamp': Timestamp.now(),
  });

  // Try up to 3 times
  int attempts = 0;
  while (attempts < 3) {
    try {
      attempts++;
      print('DEBUG: Attempt $attempts to call Gemini...');

      // Wait longer each retry
      await Future.delayed(Duration(seconds: attempts * 3));

      final response = await _chatSession.sendMessage(
        Content.text(text.trim()),
      );

      final botReply = response.text ?? "I'm sorry, I couldn't process that.";

      await _messagesRef.add({
        'text': botReply,
        'sender': 'bot',
        'timestamp': Timestamp.now(),
      });

      print('DEBUG: Success on attempt $attempts');
      return; // Exit loop on success

    } catch (e) {
      print('DEBUG ERROR attempt $attempts: $e');

      if (attempts == 3) {
        // All attempts failed
        await _messagesRef.add({
          'text': 'Our AI assistant is currently busy. Please wait a moment and try again.',
          'sender': 'bot',
          'timestamp': Timestamp.now(),
        });
      }
    }
  }
}
  // Clear chat history
  Future<void> clearChat() async {
    final batch = _firestore.batch();
    final docs = await _messagesRef.get();
    for (final doc in docs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    _initAI(); // Reset AI session
  }
}