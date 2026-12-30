import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'boardingitem.dart';

class OnboardingCarCard extends StatelessWidget {
  final OnboardingItem item;

  const OnboardingCarCard({
    super.key,
    required this.item,
  });

  Widget _buildFallback() {
    return Container(
      color: AppColors.surface,
      child: Center(
        child: Container(
          width: 110,
          height: 110,
          decoration: const BoxDecoration(
            color: AppColors.primaryDark,
            shape: BoxShape.circle,
          ),
          child: Icon(
            item.fallbackIcon,
            size: 56,
            color: AppColors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: item.image.startsWith('http')
            ? Image.network(
                item.image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildFallback(),
              )
            : Image.asset(
                item.image,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _buildFallback(),
              ),
      ),
    );
  }
}