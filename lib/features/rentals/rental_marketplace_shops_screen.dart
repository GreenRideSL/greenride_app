import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import 'marketplace_header_filter.dart';
import 'rental_data.dart';
import 'rental_marketplace_bikes_screen.dart';
import 'rental_reviews_screen.dart';
import 'rental_shop_details_screen.dart';
import 'rental_widgets.dart';
import 'catalog_form_support.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';

class RentalMarketplaceShopsScreen extends StatefulWidget {
  const RentalMarketplaceShopsScreen({super.key});

  @override
  State<RentalMarketplaceShopsScreen> createState() =>
      _RentalMarketplaceShopsScreenState();
}

class _RentalMarketplaceShopsScreenState
    extends State<RentalMarketplaceShopsScreen> {
  String _location = 'All Locations';
  String _query = '';
  final _api = GreenRideApi();
  List<RentalShop> _shops = const [];
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    final cached = AppDataStore.instance.rentalShopsData;
    if (cached != null) _shops = cached.map(RentalShop.fromApi).toList();
    _loadShops();
  }

  Future<void> _loadShops() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    try {
      final response = await _api.rentalShops();
      final raw = response['data'];
      if (raw is! List) throw const ApiException(0, {});
      final shops = raw
          .whereType<Map<String, dynamic>>()
          .map(RentalShop.fromApi)
          .toList();
      AppDataStore.instance.rentalShopsData = raw
          .whereType<Map<String, dynamic>>()
          .toList();
      if (mounted) setState(() => _shops = shops);
    } on ApiException {
      _loadFailed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  List<RentalShop> get _visibleShops => _shops.where((shop) {
    final query = _query.trim().toLowerCase();
    final matchesQuery =
        query.isEmpty ||
        shop.name.toLowerCase().contains(query) ||
        shop.address.toLowerCase().contains(query);
    final matchesLocation =
        _location == 'All Locations' ||
        shop.address.toLowerCase().contains(_location.toLowerCase());
    return matchesQuery && matchesLocation;
  }).toList();

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    backgroundColor: AppColors.white,
    children: [
      MarketplaceHeaderFilter(
        selectedMarketplace: 1,
        onMarketplaceSelected: (index) {
          if (index == 0) {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute<void>(
                builder: (_) => const RentalMarketplaceBikesScreen(),
              ),
            );
          }
        },
        secondaryOptions: [
          'All Locations',
          ..._shops
              .map((shop) => shop.address.split(',').last.trim())
              .where((value) => value.isNotEmpty)
              .toSet(),
        ],
        selectedSecondary: _location,
        onSecondarySelected: (value) => setState(() => _location = value),
        showSearch: true,
        onSearchChanged: (value) => setState(() => _query = value),
        onSearchFilterTap: () =>
            showFeatureMessage(context, 'Choose a location filter below.'),
      ),
      const SizedBox(height: 26),
      if (_loading && _shops.isEmpty)
        const Center(child: CircularProgressIndicator())
      else if (_visibleShops.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            _loadFailed && _shops.isEmpty
                ? 'Unable to load shops'
                : _shops.isEmpty
                ? 'No rental shops available'
                : 'No matching shops found',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.greyText, fontSize: 13),
          ),
        ),
      for (final shop in _visibleShops) ...[
        _ShopCard(shop: shop, onReturn: _loadShops),
        const SizedBox(height: 16),
      ],
    ],
  );
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop, required this.onReturn});
  final Future<void> Function() onReturn;
  final RentalShop shop;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(21),
      border: Border.all(color: AppColors.lightBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D101828),
          blurRadius: 16,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShopCardImage(shop: shop),
        Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: Text(shop.name, style: AppTextStyles.label)),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lightGreen,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        shop.status,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Offstage(
                offstage: true,
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    RentalRating(rating: shop.rating, reviews: shop.reviews),
                    Text('• ${shop.hours}', style: AppTextStyles.caption),
                  ],
                ),
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  RentalRating(rating: shop.rating, reviews: shop.reviews),
                  Text('\u2022 ${shop.hours}', style: AppTextStyles.caption),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: AppColors.greyText,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(shop.address, style: AppTextStyles.caption),
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(
                      width: 7,
                      height: 7,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.secondaryGreen,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        shop.availability,
                        style: AppTextStyles.caption.copyWith(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              const Divider(height: 1, color: AppColors.lightBorder),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: shop.id == null
                          ? null
                          : () async {
                              await Navigator.of(context).push<void>(
                                MaterialPageRoute<void>(
                                  builder: (_) => RentalReviewsScreen(
                                    id: shop.id!,
                                    name: shop.name,
                                    shop: true,
                                  ),
                                ),
                              );
                              if (context.mounted) await onReturn();
                            },
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        foregroundColor: AppColors.primaryGreen,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Read Reviews'),
                            SizedBox(width: 4),
                            Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: () async {
                      await Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              RentalShopDetailsScreen(shopId: shop.id),
                        ),
                      );
                      if (context.mounted) await onReturn();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryGreen,
                    ),
                    child: const Text('View Fleet'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ShopCardImage extends StatelessWidget {
  const _ShopCardImage({required this.shop});

  final RentalShop shop;

  @override
  Widget build(BuildContext context) {
    if (shop.imageUrls.isNotEmpty) {
      return SizedBox(
        height: 165,
        width: double.infinity,
        child: catalogImage(url: shop.imageUrls.first),
      );
    }
    if (shop.imageAsset.isEmpty) {
      return RentalArtwork(label: shop.badge, shop: true, height: 165);
    }

    return SizedBox(
      width: double.infinity,
      height: 165,
      child: Image.asset(
        shop.imageAsset,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            RentalArtwork(label: shop.badge, shop: true, height: 165),
      ),
    );
  }
}
