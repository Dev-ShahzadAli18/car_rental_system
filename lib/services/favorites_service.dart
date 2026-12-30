import 'package:flutter/foundation.dart';

import '../models/car_model.dart';

/// Shared favorite-cars state so Home, Search, Car Details, and Favorites
/// always stay in sync.
class FavoritesService extends ChangeNotifier {
  FavoritesService._() {
    for (final car in _allCars()) {
      if (car.isFavorite) {
        _favoriteCars[car.id] = car;
      }
    }
  }

  static final FavoritesService instance = FavoritesService._();

  final Map<String, CarModel> _favoriteCars = {};

  static Iterable<CarModel> _allCars() sync* {
    yield* mockBestCars;
    yield* mockNearbyCars;
  }

  List<CarModel> get favoriteCars => List.unmodifiable(_favoriteCars.values);

  int get count => _favoriteCars.length;

  bool isFavorite(CarModel car) => _favoriteCars.containsKey(car.id);

  void toggle(CarModel car) {
    if (_favoriteCars.containsKey(car.id)) {
      remove(car);
    } else {
      add(car);
    }
  }

  void add(CarModel car) {
    final alreadyAdded = _favoriteCars.containsKey(car.id);
    _favoriteCars[car.id] = car;
    _setCarFlag(car, true);
    if (!alreadyAdded) {
      notifyListeners();
    }
  }

  void remove(CarModel car) {
    final removed = _favoriteCars.remove(car.id);
    _setCarFlag(car, false);
    if (removed != null) {
      notifyListeners();
    }
  }

  void clearAll() {
    if (_favoriteCars.isEmpty) return;
    final removedCars = _favoriteCars.values.toList();
    _favoriteCars.clear();
    for (final car in removedCars) {
      _setCarFlag(car, false);
    }
    notifyListeners();
  }

  void _setCarFlag(CarModel target, bool value) {
    target.isFavorite = value;
    for (final car in _allCars()) {
      if (car.id == target.id) {
        car.isFavorite = value;
      }
    }
  }
}
