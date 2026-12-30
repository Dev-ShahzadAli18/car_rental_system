import 'package:flutter/material.dart';

import '../../models/car_model.dart';
import '../../services/favorites_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/responsive.dart';
import '../../widgets/car_card.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_button.dart';
import '../booking/booking_details_screen.dart';
import '../car_details/car_details_screen.dart';

class FavoritesScreen extends StatelessWidget {
  final VoidCallback? onExploreTap;

  const FavoritesScreen({super.key, this.onExploreTap});

  void _openDetails(BuildContext context, CarModel car) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CarDetailsScreen(car: car)),
    );
  }

  void _openBooking(BuildContext context, CarModel car) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookingDetailsScreen(car: car)),
    );
  }

  void _removeFavorite(BuildContext context, CarModel car) {
    final service = FavoritesService.instance;
    service.remove(car);

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${car.name} removed from favorites'),
        backgroundColor: AppColors.primaryDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Undo',
          textColor: AppColors.accentYellow,
          onPressed: () => service.add(car),
        ),
      ),
    );
  }

  void _confirmClearAll(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Clear Favorites',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'Remove all saved cars from your favorites list?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              FavoritesService.instance.clearAll();
            },
            child: const Text(
              'Clear All',
              style: TextStyle(
                color: AppColors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = FavoritesService.instance;
    final horizontal = Responsive.horizontalPadding(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(
        type: AppBarType.simple,
        title: 'Favorite Cars',
        maxWidth: Responsive.maxWideContentWidth,
        onBackTap: () => Navigator.of(context).maybePop(),
      ),
      body: ListenableBuilder(
        listenable: service,
        builder: (context, _) {
          final favorites = service.favoriteCars;
          if (favorites.isEmpty) {
            return _buildEmptyState(context);
          }

          return ResponsiveContentWrapper(
            maxWidth: Responsive.maxWideContentWidth,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                10,
                horizontal,
                Responsive.bottomInset(context) + 32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '${favorites.length} Saved ${favorites.length == 1 ? 'Car' : 'Cars'}',
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.titleSmall.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: Responsive.scale(context, 16, min: 14, max: 18),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => _confirmClearAll(context),
                        child: Text(
                          'Clear All',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final double availableWidth = constraints.maxWidth;
                      final int crossAxisCount =
                          Responsive.gridColumns(availableWidth);
                      final double aspectRatio = Responsive.gridCardAspectRatio(
                        availableWidth,
                        crossAxisCount,
                      );

                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: favorites.length,
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: aspectRatio,
                        ),
                        itemBuilder: (context, index) {
                          final car = favorites[index];
                          return CarCard(
                            car: car,
                            showBookNowButton: true,
                            onTap: () => _openDetails(context, car),
                            onBookNow: () => _openBooking(context, car),
                            onFavoriteToggle: () =>
                                _removeFavorite(context, car),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final double circleSize =
        Responsive.scale(context, 120, min: 92, max: 140);
    final double horizontal = Responsive.horizontalPadding(context) + 16;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Responsive.maxFormWidth),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: circleSize,
                height: circleSize,
                decoration: const BoxDecoration(
                  color: Color(0xFFEFF1F4),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.favorite_border_rounded,
                    size: circleSize * 0.45,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'No Favorite Cars Yet',
                textAlign: TextAlign.center,
                style: AppTextStyles.title.copyWith(
                  fontSize: Responsive.scale(context, 18, min: 16, max: 22),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Tap the heart icon on any car to save it here for quick booking.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 24),
              CustomElevatedButton(
                text: 'Explore Cars',
                backgroundColor: AppColors.primaryDark,
                foregroundColor: Colors.white,
                height: 48,
                radius: 24,
                onTap: () {
                  if (onExploreTap != null) {
                    Navigator.of(context).pop();
                    onExploreTap!();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
