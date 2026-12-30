import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

class OnboardingAnimatedText extends StatefulWidget {
  final Key pageKey;
  final String title;
  final String description;
  final bool isShort;

  const OnboardingAnimatedText({
    super.key,
    required this.pageKey,
    required this.title,
    required this.description,
    this.isShort = false,
  });

  @override
  State<OnboardingAnimatedText> createState() => _OnboardingAnimatedTextState();
}

class _OnboardingAnimatedTextState extends State<OnboardingAnimatedText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    final curved = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.28),
      end: Offset.zero,
    ).animate(curved);

    _animController.forward();
  }

  @override
  void didUpdateWidget(covariant OnboardingAnimatedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageKey != widget.pageKey) {
      _animController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingMedium.copyWith(
                color: AppColors.white,
                fontSize: widget.isShort ? 23 : 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: widget.isShort ? 8 : 10),
            Text(
              widget.description,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.white.withValues(alpha: 0.82),
                fontSize: widget.isShort ? 12.5 : 14,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}