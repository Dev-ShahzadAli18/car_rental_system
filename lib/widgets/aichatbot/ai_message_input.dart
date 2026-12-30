import 'package:car_rental_system/utils/ai_chat_colors.dart';
import 'package:flutter/material.dart';

class AiMessageInput extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onSend;

  const AiMessageInput({
    super.key,
    required this.controller,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 105),
      decoration: const BoxDecoration(
        color: AiChatColors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: AiChatColors.background,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: const Color(0xFFE9EAEC)),
              ),
              child: TextField(
                controller: controller,
                textCapitalization: TextCapitalization.sentences,
                minLines: 1,
                maxLines: 4,
                onSubmitted: onSend,
                decoration: const InputDecoration(
                  hintText: 'Ask anything about cars...',
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: AiChatColors.grey,
                  ),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: AiChatColors.black,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: () => onSend(controller.text),
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.arrow_upward_rounded,
                  color: AiChatColors.white,
                  size: 23,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
