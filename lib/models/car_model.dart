class CarModel {
  final String id;
  final String name;
  final String brand;
  final String imageUrl;
  final double rating;
  final int reviewsCount;
  final String location;
  final int seats;
  final double pricePerDay;
  final String? engineOutput;
  final String? maxSpeed;
  final String? singleChargeOrFuel;
  final String? autopilotType;
  final String? description;
  final String ownerName;
  final String ownerAvatar;
  final bool isOwnerVerified;
  bool isFavorite;

  CarModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.imageUrl,
    required this.rating,
    required this.reviewsCount,
    required this.location,
    required this.seats,
    required this.pricePerDay,
    this.engineOutput,
    this.maxSpeed,
    this.singleChargeOrFuel,
    this.autopilotType,
    this.description,
    this.ownerName = 'Hela Quintin',
    this.ownerAvatar =
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=400&q=80',
    this.isOwnerVerified = true,
    this.isFavorite = false,
  });
}

final List<CarModel> mockBestCars = [
  CarModel(
    id: 'c7',
    name: 'Toyota Fortuner Legender',
    brand: 'Toyota',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/fd/Toyota_Fortuner_4x2_Legender_2022.jpg',
    rating: 4.9,
    reviewsCount: 120,
    location: 'Lahore, Pakistan',
    seats: 7,
    pricePerDay: 25000,
    engineOutput: '201 HP',
    maxSpeed: '180 km/h',
    singleChargeOrFuel: '2.8L Diesel',
    autopilotType: 'Cruise Control',
    description:
        'A premium SUV with powerful performance, spacious interior and comfortable seating.',
    isFavorite: false,
  ),

  CarModel(
    id: 'c8',
    name: 'Honda Civic RS',
    brand: 'Honda',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/6/65/2022_Honda_Civic_RS_1.5_FE1_%2820220317%29_01.jpg',
    rating: 4.8,
    reviewsCount: 95,
    location: 'Islamabad, Pakistan',
    seats: 5,
    pricePerDay: 18000,
    engineOutput: '176 HP',
    maxSpeed: '220 km/h',
    singleChargeOrFuel: '1.5L Turbo Petrol',
    autopilotType: 'Honda Sensing',
    description:
        'A stylish sedan with sporty performance, modern features and premium comfort.',
    isFavorite: false,
  ),

  CarModel(
    id: 'c9',
    name: 'Toyota Mark X',
    brand: 'Toyota',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/fb/Toyota_Mark_X.jpg',
    rating: 4.7,
    reviewsCount: 80,
    location: 'Karachi, Pakistan',
    seats: 5,
    pricePerDay: 16000,
    engineOutput: '203 HP',
    maxSpeed: '190 km/h',
    singleChargeOrFuel: '2.5L V6 Petrol',
    autopilotType: 'Cruise Control',
    description:
        'A comfortable luxury sedan with a powerful engine and elegant exterior.',
    isFavorite: false,
  ),
];

final List<CarModel> mockNearbyCars = [
  CarModel(
    id: 'c10',
    name: 'Toyota Corolla Grande',
    brand: 'Toyota',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/f/f3/2015_Altis_Grande.jpg',
    rating: 4.8,
    reviewsCount: 110,
    location: 'Bahawalpur, Pakistan',
    seats: 5,
    pricePerDay: 12000,
    engineOutput: '138 HP',
    maxSpeed: '180 km/h',
    singleChargeOrFuel: '1.8L Petrol',
    autopilotType: 'Cruise Control',
    description:
        'A reliable and comfortable sedan suitable for family trips and city driving.',
    isFavorite: false,
  ),

  CarModel(
    id: 'c11',
    name: 'Kia Sportage AWD',
    brand: 'Kia',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/c/c0/2022_Kia_Sportage.jpg',
    rating: 4.9,
    reviewsCount: 90,
    location: 'Faisalabad, Pakistan',
    seats: 5,
    pricePerDay: 17000,
    engineOutput: '181 HP',
    maxSpeed: '200 km/h',
    singleChargeOrFuel: '2.0L Petrol',
    autopilotType: 'Drive Mode Select',
    description:
        'A modern SUV offering spacious seating, stylish design and a comfortable driving experience.',
    isFavorite: false,
  ),

  CarModel(
    id: 'c12',
    name: 'Honda Civic Oriel',
    brand: 'Honda',
    imageUrl:
        'https://upload.wikimedia.org/wikipedia/commons/c/c2/Honda_Civic_2019_Facelift.jpg',
    rating: 4.7,
    reviewsCount: 75,
    location: 'Multan, Pakistan',
    seats: 5,
    pricePerDay: 15000,
    engineOutput: '127 HP',
    maxSpeed: '180 km/h',
    singleChargeOrFuel: '1.5L Petrol',
    autopilotType: 'Cruise Control',
    description:
        'A comfortable sedan with an elegant design, smooth handling and modern interior.',
    isFavorite: false,
  ),
];
