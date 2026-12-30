import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:car_rental_system/models/car_model.dart';
import 'package:car_rental_system/screens/favorites/favorites_screen.dart';
import 'package:car_rental_system/screens/profile/profile_screen.dart';
import 'package:car_rental_system/services/favorites_service.dart';

void main() {
  setUp(() {
    FavoritesService.instance.clearAll();
  });

  testWidgets('FavoritesScreen shows empty state when no cars are saved',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: FavoritesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Favorite Cars'), findsOneWidget);
    expect(find.text('No Favorite Cars Yet'), findsOneWidget);
    expect(find.text('Explore Cars'), findsOneWidget);
  });

  testWidgets('FavoritesScreen shows saved cars, supports remove + undo',
      (WidgetTester tester) async {
    final car = mockBestCars.first;
    FavoritesService.instance.add(car);

    await tester.pumpWidget(
      const MaterialApp(home: FavoritesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 Saved Car'), findsOneWidget);
    expect(find.text(car.name), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_rounded));
    await tester.pumpAndSettle();

    expect(find.text('No Favorite Cars Yet'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('1 Saved Car'), findsOneWidget);
    expect(find.text(car.name), findsOneWidget);
  });

  testWidgets('FavoritesScreen Clear All removes every saved car',
      (WidgetTester tester) async {
    FavoritesService.instance.add(mockBestCars[0]);
    FavoritesService.instance.add(mockBestCars[1]);

    await tester.pumpWidget(
      const MaterialApp(home: FavoritesScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 Saved Cars'), findsOneWidget);

    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    expect(find.text('Clear Favorites'), findsOneWidget);

    await tester.tap(find.text('Clear All').last);
    await tester.pumpAndSettle();

    expect(find.text('No Favorite Cars Yet'), findsOneWidget);
    expect(FavoritesService.instance.count, 0);
  });

  testWidgets('ProfileScreen Favorite Cars tile opens FavoritesScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ProfileScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorite Cars'));
    await tester.pumpAndSettle();

    expect(find.byType(FavoritesScreen), findsOneWidget);
  });
}
