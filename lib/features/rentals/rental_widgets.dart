import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/profile_avatar.dart';
import '../profile/profile_screen.dart';
import 'rental_data.dart';
import 'rental_reviews_screen.dart';

class RentalBikePhoto extends StatelessWidget {
  const RentalBikePhoto({super.key, required this.bike});
  final RentalBike bike;

  @override
  Widget build(BuildContext context) {
    Widget fallback() => ColoredBox(
      color: AppColors.lightGreen,
      child: const Center(
        child: Icon(
          Icons.pedal_bike_rounded,
          color: AppColors.primaryGreen,
          size: 36,
        ),
      ),
    );
    if (bike.imageUrls.isNotEmpty) {
      return Image.network(
        bike.imageUrls.first,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback(),
      );
    }
    return bike.imageAsset.isEmpty
        ? fallback()
        : Image.asset(
            bike.imageAsset,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => fallback(),
          );
  }
}

class RentalBrandHeader extends StatelessWidget {
  const RentalBrandHeader({
    super.key,
    this.showProfile = true,
    this.logoHeight = 30,
  });

  final bool showProfile;
  final double logoHeight;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Image.asset(
        AppAssets.greenrideWordmark,
        width: 112,
        height: logoHeight,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
      ),
      const Spacer(),
      if (showProfile)
        ProfileAvatar(
          size: 40,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          ),
        ),
    ],
  );
}

class RentalSegment extends StatelessWidget {
  const RentalSegment({
    super.key,
    required this.selected,
    required this.onSelect,
    this.maxWidth,
  });

  final int selected;
  final ValueChanged<int> onSelect;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.softGrey,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Row(
          children: [
            for (var index = 0; index < 2; index++)
              Expanded(
                child: InkWell(
                  onTap: () => onSelect(index),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    decoration: BoxDecoration(
                      color: selected == index
                          ? AppColors.secondaryGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            index == 0
                                ? Icons.pedal_bike_rounded
                                : Icons.home_outlined,
                            size: 16,
                            color: selected == index
                                ? AppColors.white
                                : AppColors.greyText,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            index == 0 ? 'Bikes' : 'Rental Shops',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selected == index
                                  ? AppColors.white
                                  : AppColors.greyText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class RentalFilterRow extends StatelessWidget {
  const RentalFilterRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var index = 0; index < options.length; index++) ...[
        Expanded(
          flex: options[index].length < 7 ? 26 : options[index].length + 20,
          child: SizedBox(
            width: double.infinity,
            child: ChoiceChip(
              label: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(options[index], maxLines: 1),
              ),
              selected: selected == options[index],
              onSelected: (_) => onSelect(options[index]),
              showCheckmark: false,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: const VisualDensity(horizontal: -1, vertical: -1),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              labelPadding: EdgeInsets.zero,
              shape: const StadiumBorder(),
              selectedColor: AppColors.lightGreen,
              backgroundColor: AppColors.white,
              side: BorderSide(
                color: selected == options[index]
                    ? AppColors.mutedGreen
                    : AppColors.lightBorder,
              ),
              labelStyle: TextStyle(
                color: selected == options[index]
                    ? AppColors.primaryGreen
                    : AppColors.darkText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        if (index != options.length - 1) const SizedBox(width: 8),
      ],
    ],
  );
}

class RentalArtwork extends StatelessWidget {
  const RentalArtwork({
    super.key,
    required this.label,
    this.shop = false,
    this.height = 180,
    this.showLabel = true,
  });

  final String label;
  final bool shop;
  final double height;
  final bool showLabel;

  @override
  Widget build(BuildContext context) {
    final color = shop ? const Color(0xFF217C70) : AppColors.primaryGreen;
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: shop
              ? const [Color(0xFFE3F5ED), Color(0xFFB5DCD5)]
              : const [Color(0xFFF1F8F4), Color(0xFFC7E8D3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -34,
            top: -58,
            child: Icon(
              Icons.circle,
              size: 210,
              color: AppColors.white.withValues(alpha: .25),
            ),
          ),
          Positioned(
            left: -28,
            bottom: -78,
            child: Icon(
              Icons.circle,
              size: 190,
              color: AppColors.white.withValues(alpha: .25),
            ),
          ),
          Center(
            child: Icon(
              shop ? Icons.storefront_rounded : Icons.pedal_bike_rounded,
              size: height * .48,
              color: color.withValues(alpha: .82),
            ),
          ),
          if (showLabel)
            Positioned(
              left: 16,
              top: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RentalRating extends StatelessWidget {
  const RentalRating({super.key, required this.rating, required this.reviews});
  final String rating;
  final String reviews;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: AppColors.orange, size: 18),
        const SizedBox(width: 2),
        Text(
          rating,
          style: const TextStyle(
            color: AppColors.darkText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 4),
        Text('($reviews reviews)', style: AppTextStyles.caption),
      ],
    ),
  );
}

class RentalPrice extends StatelessWidget {
  const RentalPrice({super.key, required this.price, this.label});
  final String? label;
  final int price;
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: label ?? '${AppConfig.currencyCode} ${price.toStringAsFixed(2)}',
      style: const TextStyle(
        color: AppColors.primaryGreen,
        fontSize: 23,
        fontWeight: FontWeight.w800,
      ),
      children: const [
        TextSpan(
          text: '/hr',
          style: TextStyle(
            color: AppColors.greyText,
            fontSize: 12,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    ),
  );
}

class RentalBikeCard extends StatelessWidget {
  const RentalBikeCard({
    super.key,
    required this.bike,
    required this.onDetails,
    this.onReserve,
    this.fleet = false,
  });

  final RentalBike bike;
  final VoidCallback onDetails;
  final VoidCallback? onReserve;
  final bool fleet;

  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A101828),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            _BikeCardImage(bike: bike),
            if (fleet)
              Positioned(
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.darkText.withValues(alpha: .75),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${bike.stock} in stock',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 21, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bike.name,
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 23,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  RentalPrice(price: bike.price, label: bike.priceLabel),
                ],
              ),
              const SizedBox(height: 6),
              RentalRating(rating: bike.rating, reviews: bike.reviews),
              const SizedBox(height: 9),
              Text(
                fleet ? bike.specs : bike.description,
                maxLines: fleet ? 2 : 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.body.copyWith(
                  color: const Color(0xFF344054),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 11),
              const Divider(height: 1, color: AppColors.lightBorder),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: fleet
                          ? onDetails
                          : bike.id == null
                          ? null
                          : () => Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) => RentalReviewsScreen(
                                  id: bike.id!,
                                  name: bike.name,
                                ),
                              ),
                            ),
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: fleet
                            ? const Text('View Specs')
                            : const Row(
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
                  SizedBox(
                    width: 131,
                    child: FilledButton(
                      onPressed: fleet ? onReserve : onDetails,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(0, 36),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(fleet ? 'Reserve Now' : 'View Details'),
                      ),
                    ),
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

class _BikeCardImage extends StatelessWidget {
  const _BikeCardImage({required this.bike});

  final RentalBike bike;

  @override
  Widget build(BuildContext context) {
    if (bike.imageUrls.isNotEmpty) {
      return Image.network(
        bike.imageUrls.first,
        width: double.infinity,
        height: 185,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            RentalArtwork(label: bike.type, height: 185),
      );
    }
    if (bike.imageAsset.isEmpty) {
      return RentalArtwork(label: bike.type, height: 185);
    }

    return SizedBox(
      width: double.infinity,
      height: 185,
      child: Image.asset(
        bike.imageAsset,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) =>
            RentalArtwork(label: bike.type, height: 185),
      ),
    );
  }
}
