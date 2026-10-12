import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import 'rental_widgets.dart';

const _marketplaceSegmentGreen = Color(0xFF2EAF6B);

/// Complete shared header and filtering area for the rental marketplace.
class MarketplaceHeaderFilter extends StatelessWidget {
  const MarketplaceHeaderFilter({
    super.key,
    required this.selectedMarketplace,
    required this.onMarketplaceSelected,
    required this.secondaryOptions,
    required this.selectedSecondary,
    required this.onSecondarySelected,
    this.showSearch = false,
    this.onSearchChanged,
    this.onSearchFilterTap,
  });

  final int selectedMarketplace;
  final ValueChanged<int> onMarketplaceSelected;
  final List<String> secondaryOptions;
  final String selectedSecondary;
  final ValueChanged<String> onSecondarySelected;
  final bool showSearch;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onSearchFilterTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        height: 64,
        color: AppColors.white,
        alignment: Alignment.center,
        child: const RentalBrandHeader(logoHeight: 39),
      ),
      const Divider(height: 1, thickness: 1, color: AppColors.lightBorder),
      const SizedBox(height: 20),
      _MarketplaceSegmentControl(
        selected: selectedMarketplace,
        onSelected: onMarketplaceSelected,
      ),
      SizedBox(height: showSearch ? 16 : 18),
      if (showSearch) ...[
        _MarketplaceSearchField(
          onChanged: onSearchChanged,
          onFilterTap: onSearchFilterTap,
        ),
        const SizedBox(height: 12),
      ],
      _MarketplaceFilterRow(
        options: secondaryOptions,
        selected: selectedSecondary,
        onSelected: onSecondarySelected,
      ),
    ],
  );
}

class _MarketplaceSegmentControl extends StatelessWidget {
  const _MarketplaceSegmentControl({
    required this.selected,
    required this.onSelected,
  });

  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.softGrey,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Row(
      children: [
        for (var index = 0; index < 2; index++)
          Expanded(
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == index
                      ? _marketplaceSegmentGreen
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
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
                        maxLines: 1,
                        style: TextStyle(
                          color: selected == index
                              ? AppColors.white
                              : AppColors.greyText,
                          fontSize: 14,
                          fontWeight: selected == index
                              ? FontWeight.w700
                              : FontWeight.w500,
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
  );
}

class _MarketplaceSearchField extends StatelessWidget {
  const _MarketplaceSearchField({this.onChanged, this.onFilterTap});

  final ValueChanged<String>? onChanged;
  final VoidCallback? onFilterTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: TextField(
      onChanged: onChanged,
      textAlignVertical: TextAlignVertical.center,
      decoration: InputDecoration(
        hintText: 'Search by neighborhood, street, or hub...',
        hintStyle: AppTextStyles.caption,
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        prefixIconConstraints: const BoxConstraints(minWidth: 42),
        suffixIcon: IconButton(
          tooltip: 'Filters',
          onPressed: onFilterTap,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 42, minHeight: 40),
          icon: const Icon(Icons.tune_rounded, size: 20),
        ),
        suffixIconConstraints: const BoxConstraints(minWidth: 42),
        filled: true,
        fillColor: AppColors.softGrey,
        isDense: true,
        contentPadding: EdgeInsets.zero,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: const BorderSide(color: AppColors.mutedGreen),
        ),
      ),
    ),
  );
}

class _MarketplaceFilterRow extends StatelessWidget {
  const _MarketplaceFilterRow({
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: options.length,
      padding: EdgeInsets.zero,
      separatorBuilder: (_, _) => const SizedBox(width: 11),
      itemBuilder: (context, index) {
        final option = options[index];
        return _MarketplaceFilterChip(
          label: option,
          selected: option == selected,
          onTap: () => onSelected(option),
        );
      },
    ),
  );
}

class _MarketplaceFilterChip extends StatelessWidget {
  const _MarketplaceFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 40,
    child: Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? AppColors.lightGreen : AppColors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.mutedGreen : AppColors.lightBorder,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: selected ? AppColors.primaryGreen : AppColors.darkText,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
