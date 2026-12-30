import 'package:flutter/material.dart';
import '../utils/responsive.dart';
import '../utils/app_constants.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const Color _navColor = Color(0xFF17191B);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _inactive = Color(0xFF92979D);

  @override
  Widget build(BuildContext context) {
    final bool isSmallScreen = Responsive.isSmallPhone(context);

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: Responsive.maxBottomBarWidth,
          ),
          child: SizedBox(
            width: double.infinity,
            height: Responsive.bottomNavHeight,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                // Main Navigation Bar
                Positioned(
                  left: isSmallScreen ? 12 : 20,
                  right: isSmallScreen ? 12 : 20,
                  bottom: 16,
                  child: Container(
                    height: 68,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      color: _navColor,
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: AppConstants.bottomNavShadow,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildNavItem(
                            index: 0,
                            icon: Icons.home_rounded,
                            label: 'Home',
                            isSmallScreen: isSmallScreen,
                          ),
                        ),
                        Expanded(
                          child: _buildNavItem(
                            index: 1,
                            icon: Icons.search_rounded,
                            label: 'Search',
                            isSmallScreen: isSmallScreen,
                          ),
                        ),

                        // Space for floating AI button
                        SizedBox(width: isSmallScreen ? 64 : 76),

                        Expanded(
                          child: _buildNavItem(
                            index: 3,
                            icon: Icons.mail_outline_rounded,
                            label: 'Inbox',
                            isSmallScreen: isSmallScreen,
                          ),
                        ),
                        Expanded(
                          child: _buildNavItem(
                            index: 4,
                            icon: Icons.person_outline_rounded,
                            label: 'Profile',
                            isSmallScreen: isSmallScreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Floating Center AI Button
                Positioned(
                  top: 0,
                  child: _buildAiButton(isSmallScreen: isSmallScreen),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAiButton({required bool isSmallScreen}) {
    return Tooltip(
      message: 'AI Chatbot',
      child: InkWell(
        onTap: () => onTap(2),
        borderRadius: BorderRadius.circular(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: isSmallScreen ? 49 : 54,
              height: isSmallScreen ? 49 : 54,
              decoration: BoxDecoration(
                color: _white,
                shape: BoxShape.circle,
                border: Border.all(
                  color: currentIndex == 2 ? const Color(0xFFDADADA) : _white,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: _navColor,
                size: 27,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'AI Chat',
              style: TextStyle(
                color: _white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required bool isSmallScreen,
  }) {
    final bool isSelected = currentIndex == index;

    return Tooltip(
      message: label,
      child: InkWell(
        onTap: () => onTap(index),
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            color: isSelected
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: isSmallScreen ? 23 : 25,
                color: isSelected ? _white : _inactive,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: isSmallScreen ? 9 : 10,
                  color: isSelected ? _white : _inactive,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
