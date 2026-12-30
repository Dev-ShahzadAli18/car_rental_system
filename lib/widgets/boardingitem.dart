import 'package:flutter/material.dart';

class OnboardingItem {
  final String image;
  final String title;
  final String description;
  final IconData fallbackIcon;

  OnboardingItem({
    required this.image,
    required this.title,
    required this.description,
    this.fallbackIcon = Icons.directions_car_filled_rounded,
  });
}

List<OnboardingItem> onboardingList = [
  OnboardingItem(
    image: 'assets/yaris.webp',
    title: 'Welcome to\nChalo Rent',
    description: '',
    fallbackIcon: Icons.directions_car_filled_rounded,
  ),
  OnboardingItem(
    image: 'assets/frr.webp',
    title: 'Lets Start\nA New Experience\nWith Car rental.',
    description:
        "Discover your next adventure with Chalo Rent. we're here to provide you with a seamless car rental experience. Let's get started on your journey.",
    fallbackIcon: Icons.electric_car_rounded,
  ),
];
