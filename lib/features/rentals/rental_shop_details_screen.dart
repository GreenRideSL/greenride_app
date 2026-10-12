import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/feature_scaffold.dart';
import 'bike_details_screen.dart';
import 'rental_data.dart';
import 'reservation_screen.dart';

/*
class RentalShopDetailsScreen extends StatefulWidget {
  const RentalShopDetailsScreen({super.key});

  @override
  State<RentalShopDetailsScreen> createState() =>
      _RentalShopDetailsScreenState();
}

class _RentalShopDetailsScreenState extends State<RentalShopDetailsScreen> {
  String _filter = 'All 24';
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final bikes = _filter == 'All 24'
        ? rentalBikes
        : rentalBikes.where((bike) => _filter.startsWith(bike.type)).toList();
    return FeatureScaffold(
      children: [
        FeatureHeader(
          title: 'GreenRide City Hub',
          subtitle: '● Verified Station',
          trailing: IconButton(
            tooltip: 'Favorite shop',
            onPressed: () => setState(() => _favorite = !_favorite),
            icon: Icon(
              _favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: AppColors.primaryGreen,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: const RentalArtwork(
            label: 'Featured Partner',
            shop: true,
            height: 195,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Chip(label: Text('Featured Partner')),
            Text('0.8 km away', style: AppTextStyles.caption),
          ],
        ),
        const SizedBox(height: 12),
        GreenCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'GreenRide City Hub',
                      style: AppTextStyles.sectionTitle,
                    ),
                  ),
                  RentalRating(rating: '4.9', reviews: '184'),
                ],
              ),
              const SizedBox(height: 5),
              const Text(
                'Open Now  •  Closes 9:00 PM',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.lightBorder),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 19,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 5),
                  const Expanded(
                    child: Text(
                      '123 Galle Road, Colombo 03',
                      style: AppTextStyles.caption,
                    ),
                  ),
                  TextButton(
                    onPressed: () => showFeatureMessage(
                      context,
                      'Directions are a preview only.',
                    ),
                    child: const Text('Directions'),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              const Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Chip(label: Text('Free Helmets')),
                  Chip(label: Text('Locks Included')),
                  Chip(label: Text('24/7 Support')),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GreenCard(
          color: AppColors.lightGreen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('FLEET STATUS', style: AppTextStyles.caption),
              const Text('24 Bikes Available Now', style: AppTextStyles.label),
              const SizedBox(height: 11),
              const Row(
                children: [
                  Expanded(
                    child: _FleetCount(count: '10', label: 'Electric'),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: _FleetCount(count: '8', label: 'Road'),
                  ),
                  SizedBox(width: 7),
                  Expanded(
                    child: _FleetCount(count: '6', label: 'Mountain'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 15),
        RentalFilterRow(
          options: const [
            'All 24',
            'Electric (10)',
            'Road (8)',
            'Mountain (6)',
          ],
          selected: _filter,
          onSelect: (value) => setState(() => _filter = value),
        ),
        const SizedBox(height: 15),
        for (final bike in bikes) ...[
          RentalBikeCard(
            bike: bike,
            fleet: true,
            onDetails: () =>
                openFeatureScreen(context, BikeDetailsScreen(bike: bike)),
            onReserve: () =>
                openFeatureScreen(context, ReservationScreen(bike: bike)),
          ),
          const SizedBox(height: 15),
        ],
      ],
    );
  }
}

class _FleetCount extends StatelessWidget {
  const _FleetCount({required this.count, required this.label});
  final String count;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(
          count,
          style: const TextStyle(
            color: AppColors.primaryGreen,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: AppTextStyles.caption.copyWith(fontSize: 11)),
      ],
    ),
  );
}
*/

class RentalShopDetailsScreen extends StatefulWidget {
  const RentalShopDetailsScreen({super.key});

  @override
  State<RentalShopDetailsScreen> createState() =>
      _RentalShopDetailsScreenState();
}

class _RentalShopDetailsScreenState extends State<RentalShopDetailsScreen> {
  String _filter = 'All 24';
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final bikes = _filter == 'All 24'
        ? rentalBikes
        : rentalBikes.where((bike) => _filter.startsWith(bike.type)).toList();

    return FeatureScaffold(
      horizontalPadding: 16,
      children: [
        _ShopHeader(
          favorite: _favorite,
          onFavoritePressed: () => setState(() => _favorite = !_favorite),
        ),
        const SizedBox(height: 7),
        const _ShopInfoCard(),
        const SizedBox(height: 13),
        const _FleetStatusCard(),
        const SizedBox(height: 14),
        _CategoryFilters(
          selected: _filter,
          onSelected: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: 14),
        for (final bike in bikes) ...[
          BikeRentalCard(
            bike: bike,
            onSpecsPressed: () =>
                openFeatureScreen(context, BikeDetailsScreen(bike: bike)),
            onReservePressed: () =>
                openFeatureScreen(context, ReservationScreen(bike: bike)),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({required this.favorite, required this.onFavoritePressed});

  final bool favorite;
  final VoidCallback onFavoritePressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 62,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 20,
              color: AppColors.darkText,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 54),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'GreenRide City Hub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 16,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.secondaryGreen,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(width: 6, height: 6),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Verified Station',
                    style: TextStyle(
                      color: AppColors.greyText,
                      fontSize: 10,
                      height: 1,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            tooltip: 'Favorite shop',
            onPressed: onFavoritePressed,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: AppColors.primaryGreen,
              size: 23,
            ),
          ),
        ),
      ],
    ),
  );
}

class _ShopInfoCard extends StatelessWidget {
  const _ShopInfoCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 13),
    decoration: _cardDecoration(radius: 21),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 2.08,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  AppAssets.greenRideCityHubShop,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.lightGreen,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: AppColors.primaryGreen,
                      size: 54,
                    ),
                  ),
                ),
                const Positioned(
                  top: 11,
                  left: 11,
                  child: _ImageBadge(
                    icon: Icons.verified_rounded,
                    label: 'Featured Partner',
                    foregroundColor: AppColors.white,
                    backgroundColor: Color(0xE61C9B55),
                  ),
                ),
                const Positioned(
                  top: 11,
                  right: 11,
                  child: _ImageBadge(
                    icon: Icons.near_me_outlined,
                    label: '0.8 km away',
                    foregroundColor: AppColors.darkText,
                    backgroundColor: Color(0xF2FFFFFF),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 13),
        Row(
          children: [
            const Expanded(
              child: Text(
                'GreenRide City Hub',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 19,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.25,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFAE8),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: AppColors.orange, size: 16),
                  SizedBox(width: 2),
                  Text(
                    '4.9',
                    style: TextStyle(
                      color: AppColors.darkText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 3),
                  Text(
                    '(184)',
                    style: TextStyle(color: AppColors.greyText, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Text(
                'Open Now',
                style: TextStyle(
                  color: AppColors.secondaryGreen,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 8),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF98A2B3),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(width: 4, height: 4),
              ),
              SizedBox(width: 8),
              Text(
                'Closes 9:00 PM',
                style: TextStyle(color: AppColors.greyText, fontSize: 11.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.lightBorder),
        const SizedBox(height: 7),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: AppColors.primaryGreen,
              size: 17,
            ),
            const SizedBox(width: 5),
            const Expanded(
              child: Text(
                '123 Galle Road, Colombo 03',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.greyText, fontSize: 11.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              _FacilityChip(
                icon: Icons.sports_motorsports_outlined,
                label: 'Free Helmets',
              ),
              SizedBox(width: 5),
              _FacilityChip(
                icon: Icons.lock_outline_rounded,
                label: 'Locks Included',
              ),
              SizedBox(width: 5),
              _FacilityChip(
                icon: Icons.headset_mic_outlined,
                label: '24/7 Support',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ImageBadge extends StatelessWidget {
  const _ImageBadge({
    required this.icon,
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final Color foregroundColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14101828),
          blurRadius: 6,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: foregroundColor, size: 13),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: foregroundColor,
            fontSize: 10.5,
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    ),
  );
}

class _FacilityChip extends StatelessWidget {
  const _FacilityChip({required this.icon, this.label});

  final IconData icon;
  final String? label;

  @override
  Widget build(BuildContext context) => Container(
    height: 25,
    padding: EdgeInsets.symmetric(horizontal: label == null ? 7 : 8),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: AppColors.primaryGreen, size: 12),
        if (label != null) ...[
          const SizedBox(width: 4),
          Text(
            label!,
            style: const TextStyle(
              color: AppColors.greyText,
              fontSize: 9.5,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    ),
  );
}

class _FleetStatusCard extends StatelessWidget {
  const _FleetStatusCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
    decoration: BoxDecoration(
      color: const Color(0xFFECFAF1),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFD1F0DC)),
    ),
    child: Column(
      children: [
        Row(
          children: [
            const CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.primaryGreen,
              child: Icon(
                Icons.pedal_bike_rounded,
                color: AppColors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'FLEET STATUS',
                    style: TextStyle(
                      color: AppColors.greyText,
                      fontSize: 9.5,
                      height: 1.1,
                      letterSpacing: 0.3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    '24 Bikes Available Now',
                    style: TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 14,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF14B86E),
                shape: BoxShape.circle,
              ),
              child: SizedBox(width: 8, height: 8),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0xFFD8EFE0)),
        const SizedBox(height: 10),
        const Row(
          children: [
            Expanded(
              child: _FleetCount(count: '10', label: 'Electric'),
            ),
            SizedBox(width: 8),
            Expanded(
              child: _FleetCount(count: '8', label: 'Road'),
            ),
            SizedBox(width: 8),
            Expanded(
              child: _FleetCount(count: '6', label: 'Mountain'),
            ),
          ],
        ),
      ],
    ),
  );
}

class _FleetCount extends StatelessWidget {
  const _FleetCount({required this.count, required this.label});

  final String count;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: const Color(0xFFE3F2E8)),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          count,
          style: const TextStyle(
            color: AppColors.primaryGreen,
            fontSize: 13,
            height: 1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.greyText,
            fontSize: 9.5,
            height: 1,
          ),
        ),
      ],
    ),
  );
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({required this.selected, required this.onSelected});

  static const _filters = <String>[
    'All 24',
    'Electric (10)',
    'Road (8)',
    'Mountain (6)',
  ];

  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    physics: const BouncingScrollPhysics(),
    child: Row(
      children: [
        for (var index = 0; index < _filters.length; index++) ...[
          _CategoryChip(
            label: _filters[index],
            selected: selected == _filters[index],
            onTap: () => onSelected(_filters[index]),
          ),
          if (index != _filters.length - 1) const SizedBox(width: 7),
        ],
      ],
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.primaryGreen : AppColors.white,
    shape: StadiumBorder(
      side: BorderSide(
        color: selected ? AppColors.primaryGreen : AppColors.lightBorder,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.white : AppColors.darkText,
            fontSize: 11.5,
            height: 1,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}

class BikeRentalCard extends StatelessWidget {
  const BikeRentalCard({
    super.key,
    required this.bike,
    required this.onSpecsPressed,
    required this.onReservePressed,
  });

  final RentalBike bike;
  final VoidCallback onSpecsPressed;
  final VoidCallback onReservePressed;

  String get _features => switch (bike.name) {
    'EcoCruiser V2' => '80 km Range • 25 km/h Top Speed • Shimano 7-speed',
    'AeroSprint Pro' => '8.4 kg Carbon Frame • 22-speed • Drop Bar',
    'TrailBlazer X' => 'Full Suspension • Hydraulic Disc • 29" Tires',
    _ => bike.specs,
  };

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(11, 11, 11, 12),
    decoration: _cardDecoration(radius: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AspectRatio(
          aspectRatio: 387 / 185,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  bike.imageAsset,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: AppColors.lightGreen,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.pedal_bike_rounded,
                      color: AppColors.primaryGreen,
                      size: 58,
                    ),
                  ),
                ),
                Positioned(
                  right: 9,
                  bottom: 9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xCC202938),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${bike.stock} in stock',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 9.5,
                        height: 1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                bike.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 18,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text.rich(
              TextSpan(
                text: '\$${bike.price}',
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 20,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
                children: const [
                  TextSpan(
                    text: '/hr',
                    style: TextStyle(
                      color: AppColors.greyText,
                      fontSize: 10,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            const Icon(Icons.star_rounded, color: AppColors.orange, size: 15),
            const SizedBox(width: 3),
            Text(
              bike.rating,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '(${bike.reviews} reviews)',
              style: const TextStyle(color: AppColors.greyText, fontSize: 10),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF7F8FA),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: const Color(0xFFF0F2F4)),
          ),
          child: Text(
            _features,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.greyText,
              fontSize: 10.5,
              height: 1.25,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onSpecsPressed,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 39),
                  foregroundColor: AppColors.darkText,
                  side: const BorderSide(color: AppColors.lightBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('View Specs'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                onPressed: onReservePressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 39),
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Reserve Now'),
                      SizedBox(width: 5),
                      Icon(Icons.arrow_forward_rounded, size: 14),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

BoxDecoration _cardDecoration({required double radius}) => BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: const Color(0xFFF0F2F1)),
  boxShadow: const [
    BoxShadow(color: Color(0x0D101828), blurRadius: 14, offset: Offset(0, 4)),
  ],
);
