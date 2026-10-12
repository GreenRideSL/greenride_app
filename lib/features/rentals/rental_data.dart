import '../../core/constants/app_assets.dart';

class RentalBike {
  const RentalBike({
    required this.name,
    required this.type,
    required this.rating,
    required this.reviews,
    required this.price,
    required this.description,
    required this.specs,
    required this.stock,
    this.imageAsset = '',
  });

  final String name;
  final String type;
  final String rating;
  final String reviews;
  final int price;
  final String description;
  final String specs;
  final int stock;
  final String imageAsset;
}

const ecoCruiser = RentalBike(
  name: 'EcoCruiser V2',
  imageAsset: AppAssets.ecoCruiserBike,
  type: 'Electric',
  rating: '4.9',
  reviews: '128',
  price: 15,
  description: 'Perfect for effortless city commutes and gentle hills. Long-lasting battery and smooth riding experience.',
  specs: '80 km Range • 25 km/h Top Speed • Shimano 7-speed',
  stock: 7,
);
const aeroSprint = RentalBike(
  name: 'AeroSprint Pro',
  imageAsset: AppAssets.aeroSprintBike,
  type: 'Road',
  rating: '4.7',
  reviews: '85',
  price: 12,
  description: 'Built for speed and distance on paved roads. Ultra-lightweight frame and responsive handling.',
  specs: '8.4 kg Carbon Frame • 22-speed • Drop Bar',
  stock: 4,
);
const trailBlazer = RentalBike(
  name: 'TrailBlazer X',
  imageAsset: AppAssets.trailBlazerBike,
  type: 'Mountain',
  rating: '4.8',
  reviews: '210',
  price: 18,
  description: 'Tackle any terrain with full suspension and aggressive tread. Ideal for off-road adventures.',
  specs: 'Full Suspension • Hydraulic Disc • 29" Tires',
  stock: 3,
);

const rentalBikes = [ecoCruiser, aeroSprint, trailBlazer];

class RentalShop {
  const RentalShop({
    required this.name,
    required this.badge,
    required this.distance,
    required this.rating,
    required this.reviews,
    required this.status,
    required this.hours,
    required this.address,
    required this.availability,
    this.imageAsset = '',
  });

  final String name;
  final String badge;
  final String distance;
  final String rating;
  final String reviews;
  final String status;
  final String hours;
  final String address;
  final String availability;
  final String imageAsset;
}

const rentalShops = [
  RentalShop(
    name: 'GreenRide City Hub',
    badge: 'Featured Partner',
    distance: '0.8 km away',
    rating: '4.9',
    reviews: '184',
    status: 'Open Now',
    hours: 'Closes 9:00 PM',
    address: '123 Galle Road, Colombo 03',
    availability: '24 Bikes Available (10 Electric, 8 Road, 6 Mountain)',
    imageAsset: AppAssets.greenRideCityHubShop,
  ),
  RentalShop(
    name: 'GreenWheel Rentals',
    badge: 'Open 24/7 Access',
    distance: '1.4 km away',
    rating: '4.8',
    reviews: '96',
    status: 'Self-Service',
    hours: 'Always Open',
    address: '45 Viharamahadevi Park, Colombo 07',
    availability: '18 Bikes Available (8 Electric, 5 Classic, 5 Mountain)',
    imageAsset: AppAssets.greenWheelRentalsShop,
  ),
  RentalShop(
    name: 'GreenRide Trail & Lake Station',
    badge: 'Popular for Commutes',
    distance: '2.1 km away',
    rating: '4.9',
    reviews: '210',
    status: 'Open Now',
    hours: 'Closes 8:30 PM',
    address: 'Beira Lake Promenade, Colombo 02',
    availability: '32 Bikes Available (15 Electric, 12 City, 5 Cargo)',
    imageAsset: AppAssets.trailLakeStationShop,
  ),
];
