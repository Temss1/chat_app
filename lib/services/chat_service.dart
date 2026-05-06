import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/chat_message.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  late GenerativeModel _model;
  late ChatSession _chatSession;

  ChatService() {
    _initAI();
  }

  void _initAI() {
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    print('DEBUG: API Key loaded: ${apiKey.isNotEmpty}');
    print('DEBUG: API Key starts with: ${apiKey.substring(0, 8)}');

    _model = GenerativeModel(
      model: 'gemini-2.0-flash',
      apiKey: apiKey,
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
  String get _userEmail => _auth.currentUser?.email ?? 'unknown';

  CollectionReference get _m
  essagesRef =>
      _firestore.collection('chats').doc(_userId).collection('messages');

  Future<void> _updateChatInfo() async {
    await _firestore.collection('chats').doc(_userId).set({
      'userId': _userId,
      'userEmail': _userEmail,
      'lastMessage': '',
      'lastMessageTime': Timestamp.now(),
      'agentActive': false,
      'unreadByAgent': true,
    }, SetOptions(merge: true));
  }

  Stream<List<ChatMessage>> getMessages() {
    return _messagesRef
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ChatMessage.fromFirestore(doc)).toList());
  }

  Stream<bool> get agentActiveStream => _firestore
      .collection('chats')
      .doc(_userId)
      .snapshots()
      .map((doc) => doc.data()?['agentActive'] ?? false);

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    await _updateChatInfo();

    // Save user message
    await _messagesRef.add({
      'text': text.trim(),
      'sender': 'user',
      'timestamp': Timestamp.now(),
    });

    await _firestore.collection('chats').doc(_userId).update({
      'lastMessage': text.trim(),
      'lastMessageTime': Timestamp.now(),
      'unreadByAgent': true,
    });

    // Check if human agent is active
    final chatDoc = await _firestore.collection('chats').doc(_userId).get();
    final agentActive = chatDoc.data()?['agentActive'] ?? false;
    if (agentActive) return; // Human agent will reply

    // Call Gemini AI
    try {
      print('DEBUG: Calling Gemini...');
      final response = await _chatSession.sendMessage(
        Content.text(text.trim()),
      );
      print('DEBUG: Gemini responded: ${response.text}');

      final botReply = response.text ?? "I'm sorry, I couldn't process that.";

      await _messagesRef.add({
        'text': botReply,
        'sender': 'bot',
        'timestamp': Timestamp.now(),
      });

    } catch (e) {
      print('DEBUG GEMINI ERROR: $e');
      // Show the actual error to help debug — no hardcoded fallback
      await _messagesRef.add({
        'text': 'Error: $e',
        'sender': 'bot',
        'timestamp': Timestamp.now(),
      });
    }
  }

  Future<void> clearChat() async {
    final batch = _firestore.batch();
    final docs = await _messagesRef.get();
    for (final doc in docs.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    _initAI();
  }
}