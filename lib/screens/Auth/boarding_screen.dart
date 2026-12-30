import 'package:flutter/material.dart';
import '../../functions/boarding.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../utils/responsive.dart';
import '../../widgets/boardingitem.dart';
import '../../widgets/custom_button.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final OnboardingController controller = OnboardingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentItem = onboardingList[controller.currentPage];
    final isLastPage = controller.currentPage == onboardingList.length - 1;

    return Scaffold(
      backgroundColor: const Color(0xFF101214),
      body: Stack(
        children: [
          // Background PageView with dark gradient overlay for text readability
          PageView.builder(
            controller: controller.pageController,
            itemCount: onboardingList.length,
            onPageChanged: (index) {
              setState(() {
                controller.changePage(index);
              });
            },
            itemBuilder: (context, index) {
              final item = onboardingList[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    item.image,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: const Color(0xFF101214),
                        child: Center(
                          child: Icon(
                            item.fallbackIcon,
                            color: Colors.white.withValues(alpha: 0.35),
                            size: 72,
                          ),
                        ),
                      );
                    },
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.65),
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.85),
                        ],
                        stops: const [0.0, 0.45, 1.0],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Safe Area UI Content Overlay
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: Responsive.maxFormWidth),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.horizontalPadding(context) + 4,
                    vertical: Responsive.isShortScreen(context) ? 10 : 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row with Circular App Icon & Skip
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: Responsive.scale(context, 56, min: 44, max: 60),
                            height: Responsive.scale(context, 56, min: 44, max: 60),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                Icons.directions_car_filled_rounded,
                                color: Colors.black,
                                size: Responsive.scale(context, 28, min: 22, max: 30),
                              ),
                            ),
                          ),
                          if (!isLastPage)
                            TextButton(
                              onPressed: () => controller.skipToLogin(context),
                              child: Text(
                                'SKIP',
                                style: AppTextStyles.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const Spacer(),

                      // Animated Text Content
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Column(
                          key: ValueKey<int>(controller.currentPage),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentItem.title,
                              style: AppTextStyles.headingMedium.copyWith(
                                color: Colors.white,
                                fontSize: Responsive.isShortScreen(context)
                                    ? 24
                                    : Responsive.scale(context, 32, min: 24, max: 36),
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                            if (currentItem.description.isNotEmpty) ...[
                              SizedBox(
                                height: Responsive.isShortScreen(context) ? 10 : 16,
                              ),
                              Text(
                                currentItem.description,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: Responsive.scale(
                                    context,
                                    14,
                                    min: 12,
                                    max: 16,
                                  ),
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      SizedBox(height: Responsive.isShortScreen(context) ? 16 : 24),

                      // Indicator Dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: onboardingList.asMap().entries.map((entry) {
                          final int index = entry.key;
                          final bool isSelected = controller.currentPage == index;

                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 6,
                            width: isSelected ? 24 : 6,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          );
                        }).toList(),
                      ),

                      SizedBox(height: Responsive.isShortScreen(context) ? 16 : 24),

                      // Action Button
                      CustomElevatedButton(
                        text: isLastPage ? 'Get Started' : 'Next',
                        backgroundColor: AppColors.primaryDark,
                        foregroundColor: Colors.white,
                        width: double.infinity,
                        height: Responsive.isShortScreen(context) ? 48 : 56,
                        radius: 28,
                        onTap: () {
                          setState(() {
                            if (isLastPage) {
                              controller.skipToLogin(context);
                            } else {
                              controller.nextPage(context, onboardingList.length);
                            }
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
