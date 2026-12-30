import 'package:flutter/material.dart';

/// Shared responsive helpers built on [MediaQuery.sizeOf] and
/// [MediaQuery.paddingOf] so layouts adapt smoothly from small phones
/// (< 360dp) to large phones, tablets (>= 600dp), and desktop (>= 1024dp).
class Responsive {
  static const double smallPhoneBreakpoint = 360.0;
  static const double tabletBreakpoint = 600.0;
  static const double desktopBreakpoint = 1024.0;
  static const double shortScreenBreakpoint = 640.0;

  static const double _designBaseWidth = 390.0;

  static const double maxContentWidth = 720.0;
  static const double maxWideContentWidth = 860.0;
  static const double maxFormWidth = 460.0;
  static const double maxBottomBarWidth = 520.0;
  static const double maxModalWidth = 520.0;

  /// Height of the floating bottom nav bar (including floating AI button).
  static const double bottomNavHeight = 102.0;

  static Size size(BuildContext context) => MediaQuery.sizeOf(context);

  static double screenWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static double screenHeight(BuildContext context) =>
      MediaQuery.sizeOf(context).height;

  static EdgeInsets viewPadding(BuildContext context) =>
      MediaQuery.paddingOf(context);

  static double bottomInset(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom;

  static bool isSmallPhone(BuildContext context) =>
      screenWidth(context) < smallPhoneBreakpoint;

  static bool isMobile(BuildContext context) =>
      screenWidth(context) < tabletBreakpoint;

  static bool isTablet(BuildContext context) =>
      screenWidth(context) >= tabletBreakpoint &&
      screenWidth(context) < desktopBreakpoint;

  static bool isDesktop(BuildContext context) =>
      screenWidth(context) >= desktopBreakpoint;

  static bool isShortScreen(BuildContext context) =>
      screenHeight(context) < shortScreenBreakpoint;

  static bool isLandscape(BuildContext context) =>
      screenWidth(context) > screenHeight(context);

  /// Proportional scale based on a 390dp phone width, safely clamped.
  static double scale(
    BuildContext context,
    double size, {
    double? min,
    double? max,
  }) {
    final scaled = size * (screenWidth(context) / _designBaseWidth);
    final lower = min ?? size * 0.85;
    final upper = max ?? size * 1.25;
    return scaled.clamp(lower, upper);
  }

  /// Consistent horizontal screen padding for every viewport size.
  static double horizontalPadding(BuildContext context) {
    final width = screenWidth(context);
    if (width >= desktopBreakpoint) return 32.0;
    if (width >= tabletBreakpoint) return 28.0;
    if (width < smallPhoneBreakpoint) return 14.0;
    return 20.0;
  }

  /// Bottom scroll clearance so content never hides behind the floating nav bar
  /// or the system gesture/navigation bar.
  static double bottomNavPadding(BuildContext context, {double extra = 20.0}) {
    return bottomNavHeight + bottomInset(context) + extra;
  }

  /// Responsive height for the horizontal car carousel on HomeScreen.
  static double bestCarsCarouselHeight(BuildContext context) => value<double>(
        context,
        smallPhone: 235.0,
        mobile: 250.0,
        tablet: 265.0,
        desktop: 275.0,
      );

  /// Responsive height for the featured/nearby banner card.
  static double bannerCardHeight(BuildContext context) => value<double>(
        context,
        smallPhone: 132.0,
        mobile: 150.0,
        tablet: 170.0,
        desktop: 185.0,
      );

  /// Responsive hero image height on CarDetailsScreen based on window height.
  static double carDetailsImageHeight(BuildContext context) =>
      (screenHeight(context) * 0.27).clamp(160.0, 300.0);

  /// Calculates card aspect ratio inside a grid so cards keep consistent height
  /// without overflowing on narrow phones or stretching tall on tablets.
  static double gridCardAspectRatio(
    double availableWidth,
    int crossAxisCount, {
    double spacing = 14.0,
  }) {
    final itemWidth =
        (availableWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;
    final targetCardHeight =
        availableWidth < smallPhoneBreakpoint ? 232.0 : 250.0;
    return (itemWidth / targetCardHeight).clamp(0.55, 0.92);
  }

  /// Returns responsive values based on current window width.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? smallPhone,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    if (isSmallPhone(context) && smallPhone != null) return smallPhone;
    return mobile;
  }

  /// Calculates responsive grid column count based on available container width.
  static int gridColumns(
    double width, {
    int phone = 2,
    int tablet = 3,
    int desktop = 4,
  }) {
    if (width >= desktopBreakpoint) return desktop;
    if (width >= tabletBreakpoint) return tablet;
    if (width < 300) return 1;
    return phone;
  }

  /// Column count for the feature cards grid on CarDetailsScreen.
  static int featureGridColumns(double width) {
    if (width >= tabletBreakpoint) return 6;
    if (width < 320) return 2;
    return 3;
  }
}

/// Centers content and constrains maximum width on tablets and desktops.
class ResponsiveContentWrapper extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContentWrapper({
    super.key,
    required this.child,
    this.maxWidth = Responsive.maxContentWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }
    return content;
  }
}

/// Reusable floating bottom action bar that handles SafeArea and max-width.
class ResponsiveBottomBar extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? margin;

  const ResponsiveBottomBar({
    super.key,
    required this.child,
    this.maxWidth = Responsive.maxBottomBarWidth,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final horizontal = Responsive.horizontalPadding(context);
    final effectiveMargin =
        margin ?? EdgeInsets.fromLTRB(horizontal, 0, horizontal, 16);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(padding: effectiveMargin, child: child),
          ),
        ),
      ),
    );
  }
}
