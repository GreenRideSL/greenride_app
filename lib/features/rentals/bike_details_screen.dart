import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import 'rental_data.dart';
import 'reservation_screen.dart';
import '../../services/greenride_api.dart';

class BikeDetailsScreen extends StatefulWidget {
  const BikeDetailsScreen({super.key, this.bike = ecoCruiser});

  final RentalBike bike;

  @override
  State<BikeDetailsScreen> createState() => _BikeDetailsScreenState();
}

class BikeFeatureCard extends StatelessWidget {
  const BikeFeatureCard({super.key, required this.features});

  final List<BikeFeature> features;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < features.length; index++) ...[
        if (index > 0) const SizedBox(width: 6),
        Expanded(child: _FeatureTile(feature: features[index])),
      ],
    ],
  );
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({required this.feature});

  final BikeFeature feature;

  @override
  Widget build(BuildContext context) => Container(
    height: 96,
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.softGrey,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(feature.icon, color: AppColors.primaryGreen, size: 23),
        const SizedBox(height: 7),
        Text(
          feature.label,
          textAlign: TextAlign.center,
          maxLines: 3,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 12,
            height: 1.15,
          ),
        ),
      ],
    ),
  );
}

class BikeSpecificationCard extends StatelessWidget {
  const BikeSpecificationCard({super.key, required this.specifications});

  final List<BikeSpecification> specifications;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    child: Column(
      children: [
        for (var index = 0; index < specifications.length; index++) ...[
          _DetailRow(specification: specifications[index]),
          if (index < specifications.length - 1)
            const Divider(height: 1, color: AppColors.lightBorder),
        ],
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.specification});

  final BikeSpecification specification;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 43,
    child: Row(
      children: [
        Icon(specification.icon, color: AppColors.primaryGreen, size: 19),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            specification.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 14),
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            specification.value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(fontSize: 14),
          ),
        ),
      ],
    ),
  );
}

class PickupLocationCard extends StatelessWidget {
  const PickupLocationCard({super.key, required this.onChange});

  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => _SelectionCard(
    icon: Icons.location_on_rounded,
    title: 'GreenRide City Hub',
    subtitle: '123 Main Street, Colombo 03',
    onChange: onChange,
  );
}

class AvailabilityCard extends StatelessWidget {
  const AvailabilityCard({super.key, required this.onChange});

  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => _SelectionCard(
    icon: Icons.calendar_month_outlined,
    title: 'Today, 9 Sep 2026',
    subtitle: 'Available now',
    onChange: onChange,
  );
}

class _SelectionCard extends StatelessWidget {
  const _SelectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onChange,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 23),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: onChange,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Change',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primaryGreen,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class BikeFeature {
  const BikeFeature(this.icon, this.label);

  final IconData icon;
  final String label;
}

class BikeSpecification {
  const BikeSpecification(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;
}

class BikeImageGallery extends StatelessWidget {
  const BikeImageGallery({
    super.key,
    required this.bike,
    required this.selectedIndex,
    required this.onImageSelected,
  });

  final RentalBike bike;
  final int selectedIndex;
  final ValueChanged<int> onImageSelected;

  static const _alignments = <Alignment>[
    Alignment.center,
    Alignment(-.24, -.56),
    Alignment(.26, -.5),
    Alignment(.56, -.16),
    Alignment(0, .3),
  ];

  static const _zooms = <double>[1, 2.35, 2.25, 2.05, 1.9];

  String get _heroAsset =>
      bike.name == ecoCruiser.name ? AppAssets.ecoCruiserHero : bike.imageAsset;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: 1.52,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _BikePhoto(
                asset: _heroAsset,
                alignment: _alignments[selectedIndex],
                zoom: _zooms[selectedIndex],
              ),
              Positioned(
                left: 15,
                top: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightGreen,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.mutedGreen),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 17,
                        color: AppColors.primaryGreen,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        bike.type,
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 13,
                bottom: 13,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.darkText.withValues(alpha: .62),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    '${selectedIndex + 1}/5',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 9,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _GalleryArrow(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => onImageSelected(
                      (selectedIndex + _alignments.length - 1) %
                          _alignments.length,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 9,
                top: 0,
                bottom: 0,
                child: Center(
                  child: _GalleryArrow(
                    icon: Icons.chevron_right_rounded,
                    onTap: () => onImageSelected(
                      (selectedIndex + 1) % _alignments.length,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          for (var index = 0; index < 5; index++) ...[
            if (index > 0) const SizedBox(width: 8),
            Expanded(
              child: _GalleryThumbnail(
                asset: _heroAsset,
                alignment: _alignments[index],
                zoom: _zooms[index],
                selected: selectedIndex == index,
                onTap: () => onImageSelected(index),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}

class _GalleryThumbnail extends StatelessWidget {
  const _GalleryThumbnail({
    required this.asset,
    required this.alignment,
    required this.zoom,
    required this.selected,
    required this.onTap,
  });

  final String asset;
  final Alignment alignment;
  final double zoom;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? AppColors.primaryGreen : Colors.transparent,
            width: selected ? 2 : 0,
          ),
        ),
        child: _BikePhoto(asset: asset, alignment: alignment, zoom: zoom),
      ),
    ),
  );
}

class _BikePhoto extends StatelessWidget {
  const _BikePhoto({
    required this.asset,
    required this.alignment,
    required this.zoom,
  });

  final String asset;
  final Alignment alignment;
  final double zoom;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
        return Image.asset(asset, fit: BoxFit.cover, alignment: alignment);
      }

      return ClipRect(
        child: OverflowBox(
          alignment: alignment,
          minWidth: constraints.maxWidth * zoom,
          maxWidth: constraints.maxWidth * zoom,
          minHeight: constraints.maxHeight * zoom,
          maxHeight: constraints.maxHeight * zoom,
          child: Image.asset(
            asset,
            width: constraints.maxWidth * zoom,
            height: constraints.maxHeight * zoom,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              color: AppColors.lightGreen,
              alignment: Alignment.center,
              child: const Icon(
                Icons.pedal_bike_rounded,
                color: AppColors.primaryGreen,
                size: 96,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _GalleryArrow extends StatelessWidget {
  const _GalleryArrow({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Ink(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: .68),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 22,
          color: AppColors.darkText.withValues(alpha: .8),
        ),
      ),
    ),
  );
}

class _BikeSummary extends StatelessWidget {
  const _BikeSummary({required this.bike, required this.description});

  final RentalBike bike;
  final String description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              bike.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.screenTitle.copyWith(fontSize: 24),
            ),
          ),
          const SizedBox(width: 10),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '\$${bike.price}',
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const TextSpan(
                  text: '/hr',
                  style: TextStyle(
                    color: AppColors.greyText,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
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
          const Icon(Icons.star_rounded, color: AppColors.orange, size: 18),
          const SizedBox(width: 3),
          Text(
            bike.rating,
            style: const TextStyle(
              color: AppColors.darkText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '(${bike.reviews} reviews)',
            style: const TextStyle(color: AppColors.greyText, fontSize: 14),
          ),
        ],
      ),
      const SizedBox(height: 13),
      Text(description, style: AppTextStyles.body),
    ],
  );
}

class _BikeDetailsScreenState extends State<BikeDetailsScreen> {
  int _imageIndex = 0;
  bool _favorite = false;
  final _api = GreenRideApi();
  RentalBike? _loadedBike;

  RentalBike get bike => _loadedBike ?? widget.bike;

  bool get _isEcoCruiser => bike.name == ecoCruiser.name;

  @override
  void initState() {
    super.initState();
    _favorite = widget.bike.isFavorite;
    _loadBike();
  }

  Future<void> _loadBike() async {
    if (widget.bike.id == null) return;
    try {
      final response = await _api.rentalBike(widget.bike.id!);
      final data = response['data'];
      final value = data is Map<String, dynamic> && data['bike'] is Map<String, dynamic>
          ? data['bike'] as Map<String, dynamic>
          : data is Map<String, dynamic>
              ? data
              : null;
      if (value != null && mounted) {
        setState(() {
          _loadedBike = RentalBike.fromApi(value);
          _favorite = _loadedBike!.isFavorite;
        });
      }
    } on ApiException {
      // Keep the catalog item when the local API is unavailable.
    }
  }

  Future<void> _toggleFavorite() async {
    final next = !_favorite;
    setState(() => _favorite = next);
    if (bike.id == null) return;
    try {
      await _api.setBikeFavorite(bike.id!, next);
    } on ApiException {
      if (mounted) setState(() => _favorite = !next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final specifications = _specificationsFor(bike);
    final features = _featuresFor(bike);
    final description = _isEcoCruiser
        ? 'Perfect for effortless city commutes and gentle hills. Long-lasting battery and a smooth, comfortable ride.'
        : bike.description;

    return FeatureScaffold(
      showNavigation: false,
      backgroundColor: AppColors.background,
      bottomAction: SafeArea(
        top: false,
        child: Container(
          color: AppColors.white,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: PrimaryGreenButton(
            label: 'Reserve Now',
            leadingIcon: Icons.calendar_today_outlined,
            trailingIcon: null,
            onPressed: () =>
                openFeatureScreen(context, ReservationScreen(bike: bike)),
          ),
        ),
      ),
      children: [
        FeatureHeader(
          title: 'Bike Details',
          trailing: IconButton(
            tooltip: 'Favorite bike',
            onPressed: _toggleFavorite,
            icon: Icon(
              _favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: AppColors.primaryGreen,
              size: 27,
            ),
          ),
        ),
        const SizedBox(height: 8),
        BikeImageGallery(
          bike: bike,
          selectedIndex: _imageIndex,
          onImageSelected: (index) => setState(() => _imageIndex = index),
        ),
        const SizedBox(height: 20),
        _BikeSummary(bike: bike, description: description),
        const SizedBox(height: 18),
        BikeFeatureCard(features: features),
        const SizedBox(height: 26),
        const Text('Bike Details', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 12),
        BikeSpecificationCard(specifications: specifications),
        const SizedBox(height: 25),
        const Text('Pickup Location', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 11),
        PickupLocationCard(
          onChange: () => showFeatureMessage(
            context,
            'Pickup location selection is a preview only.',
          ),
        ),
        const SizedBox(height: 25),
        const Text('Availability', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 11),
        AvailabilityCard(
          onChange: () => showFeatureMessage(
            context,
            'Availability selection is a preview only.',
          ),
        ),
      ],
    );
  }

  static List<BikeSpecification> _specificationsFor(RentalBike bike) {
    switch (bike.type) {
      case 'Road':
        return const [
          BikeSpecification(Icons.pedal_bike_outlined, 'Type', 'Road Bike'),
          BikeSpecification(Icons.route_outlined, 'Best Use', 'Paved roads'),
          BikeSpecification(Icons.settings_outlined, 'Gears', '22-speed'),
          BikeSpecification(Icons.scale_outlined, 'Weight', '8.4 kg'),
          BikeSpecification(
            Icons.people_outline,
            'Recommended Height',
            '165 – 190 cm',
          ),
        ];
      case 'Mountain':
        return const [
          BikeSpecification(Icons.pedal_bike_outlined, 'Type', 'Mountain Bike'),
          BikeSpecification(Icons.terrain_outlined, 'Best Use', 'Off-road'),
          BikeSpecification(Icons.settings_outlined, 'Gears', '12-speed'),
          BikeSpecification(Icons.scale_outlined, 'Weight', '14 kg'),
          BikeSpecification(
            Icons.people_outline,
            'Recommended Height',
            '165 – 195 cm',
          ),
        ];
      default:
        return const [
          BikeSpecification(
            Icons.pedal_bike_outlined,
            'Type',
            'Electric Hybrid',
          ),
          BikeSpecification(
            Icons.battery_std_outlined,
            'Battery Range',
            'Up to 80 km',
          ),
          BikeSpecification(
            Icons.settings_outlined,
            'Gears',
            'Shimano 7-speed',
          ),
          BikeSpecification(Icons.scale_outlined, 'Weight', '22 kg'),
          BikeSpecification(
            Icons.people_outline,
            'Recommended Height',
            '160 – 190 cm',
          ),
        ];
    }
  }

  static List<BikeFeature> _featuresFor(RentalBike bike) {
    switch (bike.type) {
      case 'Road':
        return const [
          BikeFeature(Icons.speed_rounded, 'Lightweight\nFrame'),
          BikeFeature(Icons.route_rounded, 'Long\nDistance'),
          BikeFeature(Icons.settings_rounded, '22-speed'),
          BikeFeature(Icons.pedal_bike_rounded, 'Drop\nBar'),
        ];
      case 'Mountain':
        return const [
          BikeFeature(Icons.terrain_rounded, 'Trail\nReady'),
          BikeFeature(Icons.tune_rounded, 'Full\nSuspension'),
          BikeFeature(Icons.security_rounded, 'Disc\nBrakes'),
          BikeFeature(Icons.pedal_bike_rounded, '29-inch\nTires'),
        ];
      default:
        return const [
          BikeFeature(Icons.eco_rounded, 'Long\nBattery\nLife'),
          BikeFeature(Icons.bolt_rounded, 'Pedal\nAssist'),
          BikeFeature(Icons.settings_outlined, 'Shimano\nGears'),
          BikeFeature(Icons.shopping_bag_outlined, 'Rear\nRack'),
        ];
    }
  }
}

