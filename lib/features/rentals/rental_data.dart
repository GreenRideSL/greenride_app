import '../../core/constants/app_assets.dart';
import '../../core/config/app_config.dart';

class RentalBike {
  const RentalBike({
    this.id,
    this.shopId,
    required this.name,
    required this.type,
    required this.rating,
    required this.reviews,
    required this.price,
    required this.description,
    required this.specs,
    required this.stock,
    this.imageAsset = '',
    this.imageUrls = const [],
    this.isFavorite = false,
    this.hourlyRateMinor,
    this.raw = const {},
  });

  final int? id;
  final int? shopId;
  final String name;
  final String type;
  final String rating;
  final String reviews;
  final int price;
  final String description;
  final String specs;
  final int stock;
  final String imageAsset;
  final List<String> imageUrls;
  final bool isFavorite;
  final int? hourlyRateMinor;
  final Map<String, dynamic> raw;
  String get currency => raw['currency'] as String? ?? AppConfig.currencyCode;
  String get priceLabel => hourlyRateMinor == null
      ? '—'
      : '$currency ${(hourlyRateMinor! / 100).toStringAsFixed(2)}';
  List<String> get features =>
      (raw['features'] as List?)?.whereType<String>().toList() ?? [];
  List<Map<String, dynamic>> get specifications =>
      (raw['specs'] as List?)?.whereType<Map<String, dynamic>>().toList() ?? [];
  bool get isAvailable => raw['is_available'] == true;
  bool get canEdit => raw['can_edit'] == true;

  factory RentalBike.fromApi(Map<String, dynamic> value) {
    final imageUrls =
        (value['image_urls'] as List?)?.whereType<String>().toList() ??
        const <String>[];
    final rate = (value['hourly_rate_minor'] as num?)?.toInt();
    return RentalBike(
      raw: value,
      id: (value['id'] as num?)?.toInt(),
      shopId: (value['shop_id'] as num?)?.toInt(),
      name: value['name'] as String? ?? 'GreenRide bike',
      type: value['type'] as String? ?? 'Bike',
      rating: (value['rating_average'] as num?)?.toStringAsFixed(1) ?? '—',
      reviews: '${value['rating_count'] ?? 0}',
      price: rate == null ? 0 : (rate / 100).round(),
      description: value['description'] as String? ?? '',
      specs:
          (value['specs'] as List?)
              ?.whereType<Map>()
              .map(
                (item) =>
                    '${item['label'] ?? item['name'] ?? ''}: ${item['value'] ?? ''}',
              )
              .join(' • ') ??
          '',
      stock: (value['stock_quantity'] as num?)?.toInt() ?? 0,
      imageUrls: imageUrls,
      hourlyRateMinor: rate,
      isFavorite: value['is_favorite'] as bool? ?? false,
    );
  }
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
    this.id,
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
    this.raw = const {},
  });

  final int? id;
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
  final Map<String, dynamic> raw;
  List<String> get imageUrls =>
      (raw['image_urls'] as List?)?.whereType<String>().toList() ?? [];
  List<String> get facilities =>
      (raw['facilities'] as List?)?.whereType<String>().toList() ?? [];
  bool get canEdit => raw['can_edit'] == true;
  Map<String, int> get fleetTotals {
    final totals = raw['fleet_totals'];
    // Older API responses encode an empty fleet as [] instead of {}.
    if (totals is! Map) return {};
    return totals.map(
      (key, value) => MapEntry('$key', (value as num).toInt()),
    );
  }
  int get fleetCount => fleetTotals.values.fold(0, (sum, count) => sum + count);

  factory RentalShop.fromApi(Map<String, dynamic> value) {
    final facilities =
        (value['facilities'] as List?)?.whereType<String>().join(', ') ?? '';
    final fleet = value['fleet_totals'];
    return RentalShop(
      raw: value,
      id: (value['id'] as num?)?.toInt(),
      name: value['name'] as String? ?? 'Rental shop',
      badge: value['badge'] as String? ?? '',
      distance: value['distance_m'] is num
          ? '${((value['distance_m'] as num) / 1000).toStringAsFixed(1)} km away'
          : '',
      rating: (value['rating_average'] as num?)?.toStringAsFixed(1) ?? '—',
      reviews: '${value['rating_count'] ?? 0}',
      status: value['is_open'] == true
          ? 'Open Now'
          : value['is_open'] == false
          ? 'Closed'
          : 'Status unavailable',
      hours: value['closes_at'] as String? ?? '',
      address: value['address'] as String? ?? '',
      availability: facilities.isEmpty
          ? (fleet is Map
                ? '${fleet.values.whereType<num>().fold<num>(0, (sum, value) => sum + value)} bikes in fleet'
                : '')
          : facilities,
      imageAsset: '',
    );
  }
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
