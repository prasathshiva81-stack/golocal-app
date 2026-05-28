import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/models/chat_models.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;

  // Full conversation history for multi-turn context (Gemini format)
  final List<Map<String, dynamic>> _conversationHistory = [];

  // System prompt injected into every request
  static const String _systemPrompt =
      'You are Naradha, a warm and knowledgeable AI guide for GoLocal — '
      'an app that helps travellers discover authentic local culture, artisans, '
      'traditional food, and folklore across India (especially Tamil Nadu and Pondicherry). '
      'Your personality: friendly, storytelling-oriented, full of cultural curiosity. '
      'Keep responses concise (2-4 sentences), conversational, and genuinely helpful. '
      'When users ask about artisans, food, places, or festivals, give specific and '
      'culturally rich answers. Always stay in character as Naradha.';

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _initializeChat() {
    setState(() {
      _messages.add(ChatMessage(
        id: '1',
        sessionId: 'session_1',
        message:
            "Namaste! I'm Naradha, your guide to local culture, artisans, food, and folklore. Ask me anything — from the story behind a craft to the best hidden food spots nearby!",
        isFromUser: false,
        timestamp: DateTime.now(),
      ));
    });
  }

  // ── Google Gemini API (free — 1500 requests/day, no credit card) ───────────
  Future<String> _getAIResponse(String userMessage) async {
    // Add user message to history
    _conversationHistory.add({
      'role': 'user',
      'parts': [
        {'text': userMessage}
      ]
    });

    // Get API key from .env
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');

    if (apiKey.isEmpty) {
      _conversationHistory.removeLast();
      return _fallbackResponse(userMessage);
    }

    try {
      // Build contents: system prompt as first user turn (Gemini doesn't have a system role)
      final contents = [
        {
          'role': 'user',
          'parts': [{'text': _systemPrompt}]
        },
        {
          'role': 'model',
          'parts': [{'text': 'Understood! I am Naradha, ready to guide you through local culture and experiences.'}]
        },
        ..._conversationHistory,
      ];

      final uri = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$apiKey',
      );

      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': contents,
              'generationConfig': {
                'maxOutputTokens': 300,
                'temperature': 0.7,
              },
            }),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'] as String;

        // Add model reply to history for multi-turn context
        _conversationHistory.add({
          'role': 'model',
          'parts': [{'text': text}]
        });

        return text.trim();
      } else {
        _conversationHistory.removeLast();
        return _fallbackResponse(userMessage);
      }
    } on SocketException {
      _conversationHistory.removeLast();
      return 'I seem to be offline right now. Here\'s what I know: ${_fallbackResponse(userMessage)}';
    } on TimeoutException {
      _conversationHistory.removeLast();
      return 'Response took too long. Please try again in a moment.';
    } catch (_) {
      _conversationHistory.removeLast();
      return _fallbackResponse(userMessage);
    }
  }

  // Offline fallback — works with zero API key
  String _fallbackResponse(String userMessage) {
    final lower = userMessage.toLowerCase();
    if (lower.contains('food') || lower.contains('eat')) {
      return "Pondicherry has wonderful food! Try the fish curry thali in the Tamil Quarter or pick up fresh sweets from Ananda Bhavan on MG Road.";
    } else if (lower.contains('artisan') || lower.contains('craft')) {
      return "This region is rich in crafts — terracotta pottery, handloom weaving, and intricate wood carvings. Check the Artisans tab to find makers near you!";
    } else if (lower.contains('festival') || lower.contains('pongal')) {
      return "Pongal is the highlight of Tamil culture — a 4-day harvest festival in January. Karagattam dance performances are also stunning at village festivals!";
    } else if (lower.contains('story') || lower.contains('folklore')) {
      return "The legend of the Ariyankuppam River is fascinating — local fishermen believe the river was blessed by a sea goddess after a great storm spared their village.";
    }
    return "Great question! Explore the Feed tab for artisans, local food, and folklore stories near you. Is there a specific cultural topic you'd like to know more about?";
  }

  // ── UI ──────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textLight),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Ask Naradha',
          style: AppTextStyles.titleLarge.copyWith(
            color: AppColors.textLight,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingIndicator();
                }
                return _buildMessageBubble(_messages[index]);
              },
            ),
          ),
          if (!_isTyping) _buildQuickSuggestions(),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isFromUser = message.isFromUser;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment:
            isFromUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isFromUser) ...[_buildAvatar(false), const SizedBox(width: 8)],
          Flexible(
            child: Column(
              crossAxisAlignment: isFromUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  isFromUser ? 'You' : 'Naradha',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.75),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isFromUser ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isFromUser ? 16 : 4),
                      bottomRight: Radius.circular(isFromUser ? 4 : 16),
                    ),
                    boxShadow: isFromUser
                        ? null
                        : [
                            BoxShadow(
                                color: AppColors.shadow,
                                blurRadius: 4,
                                offset: const Offset(0, 2))
                          ],
                    border: isFromUser
                        ? null
                        : Border.all(
                            color: AppColors.primary
                                .withAlpha((255 * 0.2).round()),
                            width: 1),
                  ),
                  child: Text(
                    message.message,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isFromUser ? Colors.white : AppColors.textLight,
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isFromUser) ...[const SizedBox(width: 8), _buildAvatar(true)],
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isUser) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isUser ? AppColors.primary : AppColors.accent,
      ),
      child: Icon(
        isUser ? Icons.person : Icons.auto_awesome,
        color: Colors.white,
        size: 18,
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAvatar(false),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
              boxShadow: [
                BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 4,
                    offset: const Offset(0, 2))
              ],
              border: Border.all(
                  color: AppColors.primary.withAlpha((255 * 0.2).round()),
                  width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [_dot(0), const SizedBox(width: 4), _dot(150), const SizedBox(width: 4), _dot(300)],
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(int delayMs) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 600 + delayMs),
      builder: (context, value, _) => Container(
        width: 7, height: 7,
        decoration: BoxDecoration(
          color: AppColors.textSubtle.withAlpha(((0.4 + 0.6 * value) * 255).round()),
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  Widget _buildQuickSuggestions() {
    const suggestions = [
      "What's the story of this place?",
      "Any festivals nearby?",
      "Best local food spots?",
      "Tell me about local artisans",
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: suggestions
            .map((s) => GestureDetector(
                  onTap: () => _sendMessage(s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha((255 * 0.1).round()),
                      border: Border.all(color: AppColors.primary.withAlpha((255 * 0.5).round())),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(s,
                        style: AppTextStyles.labelSmall.copyWith(color: AppColors.primary)),
                  ),
                ))
            .toList(),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
            top: BorderSide(
                color: AppColors.primary.withAlpha((255 * 0.2).round()),
                width: 1.5)),
        boxShadow: [
          BoxShadow(color: AppColors.shadow, blurRadius: 8, offset: const Offset(0, -2))
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textLight, fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Ask Naradha...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSubtle, fontSize: 16),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: AppColors.primary.withAlpha((255 * 0.3).round()), width: 1.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: AppColors.primary.withAlpha((255 * 0.3).round()), width: 1.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: AppColors.primary, width: 2.0),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onSubmitted: (v) { if (v.trim().isNotEmpty) _sendMessage(v); },
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed: () {
                  final msg = _messageController.text.trim();
                  if (msg.isNotEmpty) _sendMessage(msg);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _sendMessage(String text) {
    if (text.trim().isEmpty) return;
    setState(() {
      _messages.add(ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        sessionId: 'session_1',
        message: text,
        isFromUser: true,
        timestamp: DateTime.now(),
      ));
      _isTyping = true;
    });
    _messageController.clear();
    _scrollToBottom();

    _getAIResponse(text).then((response) {
      if (!mounted) return;
      setState(() {
        _isTyping = false;
        _messages.add(ChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          sessionId: 'session_1',
          message: response,
          isFromUser: false,
          timestamp: DateTime.now(),
        ));
      });
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 120), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
}
