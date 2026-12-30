import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'boardingitem.dart';

class OnboardingBackdrop extends StatelessWidget {
  final OnboardingItem item;

  const OnboardingBackdrop({super.key, required this.item});

  Widget _buildFallback() {
    return Container(
      color: AppColors.primaryDark,
      child: Center(
        child: Icon(
          item.fallbackIcon,
          size: 84,
          color: AppColors.white.withValues(alpha: 0.75),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        item.image.startsWith('http')
            ? Image.network(
                item.image,
                fit: BoxFit.cover,
                alignment: const Alignment(0, 0.08),
                errorBuilder: (_, _, _) => _buildFallback(),
              )
            : Image.asset(
                item.image,
                fit: BoxFit.cover,
                alignment: const Alignment(0, 0.08),
                errorBuilder: (_, _, _) => _buildFallback(),
              ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.primaryDark.withValues(alpha: 0.45),
                Colors.transparent,
                AppColors.primaryDark.withValues(alpha: 0.55),
                AppColors.primaryDark.withValues(alpha: 0.95),
              ],
              stops: const [0.0, 0.25, 0.65, 1.0],
            ),
          ),
        ),
      ],
    );
  }
}
