import 'package:flutter/material.dart';

import 'catalog_form_support.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/feature_scaffold.dart';
import 'bike_details_screen.dart';
import 'rental_data.dart';
import 'reservation_screen.dart';
import 'rental_reviews_screen.dart';
import '../../services/greenride_api.dart';

class RentalShopDetailsScreen extends StatefulWidget {
  const RentalShopDetailsScreen({super.key, this.shopId});

  final int? shopId;

  @override
  State<RentalShopDetailsScreen> createState() =>
      _RentalShopDetailsScreenState();
}

class _RentalShopDetailsScreenState extends State<RentalShopDetailsScreen> {
  String _filter = 'All Bikes';
  bool _favorite = false;
  final _api = GreenRideApi();
  List<RentalBike> _bikes = [];
  RentalShop? _shop;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (widget.shopId == null) throw const ApiException(0, {});
      final response = await _api.rentalShop(widget.shopId!);
      final data = (response['data'] as Map<String, dynamic>?)?['shop'];
      if (data is! Map<String, dynamic>) throw const ApiException(0, {});
      if (!mounted) return;
      setState(() {
        _shop = RentalShop.fromApi(data);
        _favorite = data['is_favorite'] == true;
        _bikes = (data['bikes'] as List? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(
              (bike) => RentalBike.fromApi({
                ...bike,
                'shop': {...data}..remove('bikes'),
              }),
            )
            .toList();
      });
    } on ApiException {
      _error = 'Unable to load shop';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

<<<<<<< Updated upstream
=======
  Future<void> _editShop() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditShopScreen(shop: _shop!.raw)),
    );
    if (changed == true && mounted) {
      invalidateRentalCatalog();
      await _load();
    }
  }

  Future<void> _openBike(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) await _load();
  }

>>>>>>> Stashed changes
  Future<void> _toggleFavorite() async {
    final next = !_favorite;
    setState(() => _favorite = next);
    if (widget.shopId == null) return;
    try {
      await _api.setShopFavorite(widget.shopId!, next);
    } on ApiException {
      if (mounted) setState(() => _favorite = !next);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null || _shop == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(),
        body: const Center(child: Text('Unable to load shop')),
      );
    }
    final bikes = _filter == 'All Bikes'
        ? _bikes
        : _bikes.where((bike) => _filter == bike.type).toList();

    return FeatureScaffold(
      horizontalPadding: 16,
      children: [
        _ShopHeader(
          title: _shop!.name,
          subtitle: _shop!.badge,
          favorite: _favorite,
          onFavoritePressed: _toggleFavorite,
        ),
        const SizedBox(height: 7),
        _ShopInfoCard(shop: _shop!),
        RentalReviewsButton(id: widget.shopId!, name: _shop!.name, shop: true, onChanged: _load),
        const SizedBox(height: 13),
        _FleetStatusCard(counts: _shop!.fleetTotals),
        const SizedBox(height: 14),
        _CategoryFilters(
          selected: _filter,
          counts: _shop!.fleetTotals,
          onSelected: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: 14),
        if (bikes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'No bikes available yet',
                style: TextStyle(color: AppColors.greyText, fontSize: 13),
              ),
            ),
          ),
        for (final bike in bikes) ...[
          BikeRentalCard(
            bike: bike,
            onSpecsPressed: () => _openBike(BikeDetailsScreen(bike: bike)),
            onReservePressed: () => _openBike(ReservationScreen(bike: bike)),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader({
    required this.title,
    required this.subtitle,
    required this.favorite,
    required this.onFavoritePressed,
  });

  final String subtitle;

  final String title;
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
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 54),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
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
                    subtitle,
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
  const _ShopInfoCard({required this.shop});

  final RentalShop shop;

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
                catalogImage(url: shop.imageUrls.firstOrNull),
                if (shop.badge.isNotEmpty)
                  Positioned(
                    top: 11,
                    left: 11,
                    child: _ImageBadge(
                      icon: Icons.verified_rounded,
                      label: shop.badge,
                      foregroundColor: AppColors.white,
                      backgroundColor: Color(0xE61C9B55),
                    ),
                  ),
                if (shop.distance.isNotEmpty)
                  Positioned(
                    top: 11,
                    right: 11,
                    child: _ImageBadge(
                      icon: Icons.near_me_outlined,
                      label: shop.distance,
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
            Expanded(
              child: Text(
                shop.name,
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
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star_rounded, color: AppColors.orange, size: 16),
                  SizedBox(width: 2),
                  Text(
                    shop.rating,
                    style: TextStyle(
                      color: AppColors.darkText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 3),
                  Text(
                    '(${shop.reviews})',
                    style: TextStyle(color: AppColors.greyText, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Text(
                shop.status,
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
                shop.hours.isEmpty ? '' : 'Closes ${shop.hours}',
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
            Expanded(
              child: Text(
                shop.address,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.greyText, fontSize: 11.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: [
            for (final facility in shop.facilities)
              _FacilityChip(icon: Icons.check_circle_outline, label: facility),
          ],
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
  const _FleetStatusCard({required this.counts});

  final Map<String, int> counts;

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
            Expanded(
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
                    '${counts.values.fold(0, (sum, value) => sum + value)} Bikes In Stock',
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
            DecoratedBox(
              decoration: BoxDecoration(
                color: counts.values.any((count) => count > 0)
                    ? const Color(0xFF14B86E)
                    : AppColors.greyText,
                shape: BoxShape.circle,
              ),
              child: const SizedBox(width: 8, height: 8),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0xFFD8EFE0)),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final type in _fleetTypes(counts))
                SizedBox(
                  width: (constraints.maxWidth - 16) / 3,
                  child: _FleetCount(count: '${counts[type] ?? 0}', label: type),
                ),
            ],
          ),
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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

List<String> _fleetTypes(Map<String, int> counts) => [
  'Electric',
  'Road',
  'Mountain',
  ...counts.keys.where(
    (type) => !['Electric', 'Road', 'Mountain'].contains(type),
  ),
];

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({
    required this.selected,
    required this.onSelected,
    required this.counts,
  });

  final Map<String, int> counts;

  List<String> get _filters => [
    'All Bikes',
    ..._fleetTypes(counts),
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
            label: index == 0
                ? 'All ${counts.values.fold(0, (sum, value) => sum + value)}'
                : '${_filters[index]} (${counts[_filters[index]] ?? 0})',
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

  String get _features => bike.specs;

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
                catalogImage(url: bike.imageUrls.firstOrNull),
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
                text: bike.priceLabel,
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
