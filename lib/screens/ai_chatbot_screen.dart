import 'package:car_rental_system/utils/ai_chat_colors.dart';
import 'package:car_rental_system/utils/responsive.dart';
import 'package:car_rental_system/widgets/aichatbot/ai_message_bubble.dart';
import 'package:car_rental_system/widgets/aichatbot/ai_message_input.dart';
import 'package:car_rental_system/widgets/aichatbot/ai_welcome_section.dart';
import 'package:car_rental_system/widgets/aichatbot/custpm_ai_chat_header.dart';
import 'package:flutter/material.dart';

import '../../models/ai_chat_message.dart';

class AiChatbotScreen extends StatefulWidget {
  const AiChatbotScreen({super.key});

  @override
  State<AiChatbotScreen> createState() => _AiChatbotScreenState();
}

class _AiChatbotScreenState extends State<AiChatbotScreen> {
  final TextEditingController _messageController = TextEditingController();

  final ScrollController _scrollController = ScrollController();

  final List<AiChatMessage> _messages = [];

  void _sendMessage(String text) {
    final message = text.trim();

    if (message.isEmpty) return;

    setState(() {
      _messages.add(AiChatMessage(text: message, isUser: true));
    });

    _messageController.clear();
    _scrollToBottom();
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
    });

    _messageController.clear();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AiChatColors.background,
      body: SafeArea(
        bottom: false,
        child: ResponsiveContentWrapper(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: Responsive.bottomNavPadding(context, extra: 0),
            ),
            child: Column(
              children: [
                AiChatHeader(onNewChat: _clearChat),

                Expanded(
                  child: _messages.isEmpty
                      ? AiWelcomeSection(onSuggestionTap: _sendMessage)
                      : ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.fromLTRB(
                            Responsive.horizontalPadding(context),
                            22,
                            Responsive.horizontalPadding(context),
                            20,
                          ),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            return AiMessageBubble(message: _messages[index]);
                          },
                        ),
                ),

                AiMessageInput(
                  controller: _messageController,
                  onSend: _sendMessage,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
