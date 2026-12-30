import 'package:car_rental_system/screens/ai_chatbot_screen.dart';
import 'package:flutter/material.dart';

import '../widgets/custom_bottom_nav_bar.dart';
import 'communication/inbox_screen.dart';
import 'home/home_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/profile_screen.dart';
import 'search/search_screen.dart';

class MainNavWrapper extends StatefulWidget {
  final int initialIndex;

  const MainNavWrapper({super.key, this.initialIndex = 0});

  @override
  State<MainNavWrapper> createState() => _MainNavWrapperState();
}

class _MainNavWrapperState extends State<MainNavWrapper> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabChanged(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      // 0 - Home
      HomeScreen(
        onSearchTap: () => _onTabChanged(1),
        onNotificationTap: () => _onTabChanged(5),
        onProfileTap: () => _onTabChanged(4),
      ),

      // 1 - Search
      SearchScreen(onBackTap: () => _onTabChanged(0)),

      // 2 - AI Chatbot (Temporary screen)
      const AiChatbotScreen(),

      // 3 - Inbox
      InboxScreen(onBackTap: () => _onTabChanged(0)),

      // 4 - Profile
      ProfileScreen(
        onBackTap: () => _onTabChanged(0),
        onNotificationTap: () => _onTabChanged(5),
        onExploreTap: () => _onTabChanged(1),
      ),

      // 5 - Notifications (Accessible, but not in navbar)
      NotificationsScreen(onBackTap: () => _onTabChanged(0)),
    ];

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabChanged,
      ),
    );
  }
}

// Temporary placeholder.
// We will replace this with the actual AI Chatbot screen later.
class _AiChatbotPlaceholder extends StatelessWidget {
  const _AiChatbotPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text(
          'AI Chatbot Screen',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
