import 'package:flutter/material.dart';

class BrandModel {
  final String id;
  final String name;
  final IconData? fallbackIcon;
  final String? logoUrl;
  final bool isSelected;

  const BrandModel({
    required this.id,
    required this.name,
    this.fallbackIcon,
    this.logoUrl,
    this.isSelected = false,
  });

  BrandModel copyWith({
    String? id,
    String? name,
    IconData? fallbackIcon,
    String? logoUrl,
    bool? isSelected,
  }) {
    return BrandModel(
      id: id ?? this.id,
      name: name ?? this.name,
      fallbackIcon: fallbackIcon ?? this.fallbackIcon,
      logoUrl: logoUrl ?? this.logoUrl,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

const List<BrandModel> mockBrands = [
  BrandModel(
    id: 'all',
    name: 'ALL',
    fallbackIcon: Icons.all_inclusive,
    isSelected: true,
  ),
  BrandModel(
    id: 'honda',
    name: 'Honda',
    logoUrl: 'assets/brands/honda.webp',
    fallbackIcon: Icons.directions_car,
  ),
  BrandModel(
    id: 'toyota',
    name: 'Toyota',
    logoUrl: ' assets/brands/toyota.webp',
    fallbackIcon: Icons.directions_car_filled,
  ),
  BrandModel(
    id: 'haval',
    name: 'Haval',
    logoUrl: 'assets/brands/haval.webp',
    fallbackIcon: Icons.all_inbox,
  ),
  BrandModel(
    id: 'suzuki',
    name: 'Suzuki',
    logoUrl: ' assets/brands/suzuki.webp',
    fallbackIcon: Icons.commute,
  ),
  BrandModel(
    id: 'kia',
    name: 'Kia',
    logoUrl: 'assets/brands/kia.webp',
    fallbackIcon: Icons.electric_car,
  ),
];
