import 'package:car_rental_system/utils/ai_chat_colors.dart';
import 'package:flutter/material.dart';

class AiChatHeader extends StatelessWidget {
  final VoidCallback onNewChat;

  const AiChatHeader({super.key, required this.onNewChat});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: const BoxDecoration(
        color: AiChatColors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: const BoxDecoration(
              color: AiChatColors.black,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AiChatColors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Qent AI',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AiChatColors.black,
                  ),
                ),
                SizedBox(height: 4),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 4,
                      backgroundColor: AiChatColors.green,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Your personal rental assistant',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AiChatColors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onNewChat,
            tooltip: 'New chat',
            icon: const Icon(
              Icons.add_comment_outlined,
              color: AiChatColors.black,
            ),
          ),
        ],
      ),
    );
  }
}
