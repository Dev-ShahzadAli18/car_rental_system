import 'package:car_rental_system/utils/ai_chat_colors.dart';
import 'package:flutter/material.dart';

import 'ai_suggestion_card.dart';

class AiWelcomeSection extends StatelessWidget {
  final ValueChanged<String> onSuggestionTap;

  const AiWelcomeSection({super.key, required this.onSuggestionTap});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 35, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AiChatColors.black,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 25,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: AiChatColors.white,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 28),
          const Center(
            child: Text(
              'Hello, Welcome!',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: AiChatColors.black,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'Your smart car rental companion.\n'
              'How can I make your journey easier?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                height: 1.6,
                color: AiChatColors.grey,
              ),
            ),
          ),
          const SizedBox(height: 38),
          const Text(
            'WHAT CAN I HELP YOU WITH?',
            style: TextStyle(
              color: AiChatColors.grey,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          AiSuggestionCard(
            icon: Icons.directions_car_rounded,
            title: 'Find my perfect car',
            subtitle: 'Discover cars that match your needs',
            onTap: () => onSuggestionTap('Help me find the perfect rental car'),
          ),

          AiSuggestionCard(
            icon: Icons.calendar_month_rounded,
            title: 'Booking assistance',
            subtitle: 'Get help with your car reservation',
            onTap: () => onSuggestionTap('Help me with car booking'),
          ),

          AiSuggestionCard(
            icon: Icons.payments_outlined,
            title: 'Rental prices',
            subtitle: 'Understand prices and rental costs',
            onTap: () => onSuggestionTap('Tell me about car rental prices'),
          ),

          AiSuggestionCard(
            icon: Icons.location_on_outlined,
            title: 'Find cars near me',
            subtitle: 'Explore available nearby vehicles',
            onTap: () => onSuggestionTap('Help me find cars near my location'),
          ),

          const SizedBox(height: 12),
          const Center(
            child: Text(
              'Designed to make every journey better.',
              style: TextStyle(fontSize: 11, color: AiChatColors.grey),
            ),
          ),
        ],
      ),
    );
  }
}
