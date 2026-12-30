import 'package:flutter/material.dart';
import '../models/brand_model.dart';
import '../utils/app_colors.dart';
import '../utils/app_text_styles.dart';

enum BrandCardStyle { circle, pill }

class BrandItemCard extends StatelessWidget {
  final BrandModel brand;
  final bool isSelected;
  final VoidCallback onTap;
  final BrandCardStyle style;

  const BrandItemCard({
    super.key,
    required this.brand,
    required this.isSelected,
    required this.onTap,
    this.style = BrandCardStyle.circle,
  });

  @override
  Widget build(BuildContext context) {
    if (style == BrandCardStyle.pill) {
      return _buildPillVariant();
    }
    return _buildCircleVariant();
  }

  Widget _buildFallbackIcon({required double size, required Color color}) {
    return Icon(
      brand.fallbackIcon ?? Icons.directions_car,
      color: color,
      size: size,
    );
  }

  Widget _buildBrandImage({
    required double size,
    required Color fallbackColor,
    required bool invertColors,
  }) {
    final String? path = brand.logoUrl?.trim();
    if (path == null || path.isEmpty) {
      return _buildFallbackIcon(size: size * 0.5, color: fallbackColor);
    }

    final bool isNetwork =
        path.startsWith('http://') || path.startsWith('https://');

    final Widget imageWidget = isNetwork
        ? Image.network(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                _buildFallbackIcon(size: size * 0.5, color: fallbackColor),
          )
        : Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                _buildFallbackIcon(size: size * 0.5, color: fallbackColor),
          );

    if (!invertColors) {
      return imageWidget;
    }

    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -1,
        0,
        0,
        0,
        255,
        0,
        -1,
        0,
        0,
        255,
        0,
        0,
        -1,
        0,
        255,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: imageWidget,
    );
  }

  Widget _buildCircleVariant() {
    final Color fallbackColor = isSelected
        ? Colors.white
        : AppColors.primaryDark;
    final bool isHaval =
        brand.id.toLowerCase() == 'haval' ||
        brand.name.toLowerCase() == 'haval';

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isHaval
                  ? Colors.black
                  : (isSelected ? AppColors.primaryDark : Colors.white),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? AppColors.primaryDark
                    : AppColors.cardBorder,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isSelected
                      ? AppColors.primaryDark.withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: isSelected ? 10 : 8,
                  offset: isSelected ? const Offset(0, 4) : const Offset(0, 2),
                ),
              ],
            ),
            child: ClipOval(
              child: Transform.scale(
                scale: isHaval ? 1.24 : 1.0,
                child: _buildBrandImage(
                  size: 64,
                  fallbackColor: fallbackColor,
                  invertColors: false,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            brand.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? AppColors.textPrimary
                  : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillVariant() {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryDark : Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: isSelected ? AppColors.primaryDark : AppColors.cardBorder,
            width: 1.2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.black87,
              ),
              child: ClipOval(
                child: _buildBrandImage(
                  size: 24,
                  fallbackColor: Colors.white,
                  invertColors: false,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              brand.name,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
