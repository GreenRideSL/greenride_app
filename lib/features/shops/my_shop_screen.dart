import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../bicycle/add_bicycle_screen.dart';
import '../bicycle/edit_bicycle_screen.dart';
import '../more/more_options_sheet.dart';
import 'edit_shop_screen.dart';

class MyShopScreen extends StatefulWidget {
  const MyShopScreen({super.key});

  @override
  State<MyShopScreen> createState() => _MyShopScreenState();
}

class _MyShopScreenState extends State<MyShopScreen> {
  final _searchController = TextEditingController();
  late final List<_ShopBike> _bikes = List<_ShopBike>.of(_shopBikes);

  List<_ShopBike> get _visibleBikes {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _bikes;

    return _bikes.where((bike) {
      return bike.name.toLowerCase().contains(query) ||
          bike.id.toLowerCase().contains(query) ||
          bike.hub.toLowerCase().contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _deleteBike(_ShopBike bike) {
    final index = _bikes.indexOf(bike);
    setState(() => _bikes.remove(bike));

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${bike.name} removed from the fleet.'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => setState(() => _bikes.insert(index, bike)),
          ),
        ),
      );
  }

  void _openEditShop() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const EditShopScreen()));

  void _openAddBicycle() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const AddBicycleScreen()));

  void _openEditBicycle(_ShopBike bike) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EditBicycleScreen(
        name: bike.name,
        bicycleId: bike.id,
        pickupLocation: bike.hub,
        imageAsset: bike.imageAsset,
      ),
    ),
  );

  void _onNavigationTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 4,
    onMore: () => MoreOptionsSheet.show(context),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: _pageBackground,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: _onNavigationTap,
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                const _ShopHeader(),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
                    children: [
                      _ShopOverviewCard(onEdit: _openEditShop),
                      const SizedBox(height: 22),
                      _FleetHeading(onAdd: _openAddBicycle),
                      const SizedBox(height: 14),
                      _FleetSearchField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        onFilter: () => _showMessage(
                          'Fleet filters will be available soon.',
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_visibleBikes.isEmpty)
                        const _EmptyFleetState()
                      else
                        for (
                          var index = 0;
                          index < _visibleBikes.length;
                          index++
                        ) ...[
                          _FleetBikeCard(
                            bike: _visibleBikes[index],
                            onEdit: () =>
                                _openEditBicycle(_visibleBikes[index]),
                            onDelete: () => _deleteBike(_visibleBikes[index]),
                          ),
                          if (index != _visibleBikes.length - 1)
                            const SizedBox(height: 10),
                        ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ShopHeader extends StatelessWidget {
  const _ShopHeader();

  @override
  Widget build(BuildContext context) => Container(
    height: 80,
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(bottom: BorderSide(color: Color(0xFFF0F2F1))),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              tooltip: 'Back',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: _headingColor,
                size: 24,
              ),
            ),
          ),
        ),
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'My Shop',
              style: TextStyle(
                color: _headingColor,
                fontSize: 21,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Manage your shop',
              style: TextStyle(color: _mutedText, fontSize: 13.5, height: 1),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ShopOverviewCard extends StatelessWidget {
  const _ShopOverviewCard({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: const Color(0xFFEDF0EF)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D101828),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ShopPhoto(onEdit: onEdit),
        const SizedBox(height: 14),
        const _ShopTitleAndRating(),
        const SizedBox(height: 7),
        const _ShopHours(),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0xFFE9ECEB)),
        const SizedBox(height: 10),
        const _ShopAddress(),
        const SizedBox(height: 11),
        const _ShopFeatures(),
      ],
    ),
  );
}

class _ShopPhoto extends StatelessWidget {
  const _ShopPhoto({required this.onEdit});

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 156,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppAssets.greenRideCityHubShop,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          const Positioned(
            left: 12,
            top: 12,
            child: _PhotoPill(
              backgroundColor: Color(0xFF178D5E),
              foregroundColor: AppColors.white,
              icon: Icons.verified_rounded,
              label: 'Featured Partner',
            ),
          ),
          const Positioned(
            right: 12,
            top: 12,
            child: _PhotoPill(
              backgroundColor: Color(0xF7FFFFFF),
              foregroundColor: _headingColor,
              icon: Icons.near_me_outlined,
              label: '0.8 km away',
            ),
          ),
          Positioned(
            right: 12,
            bottom: 10,
            child: Tooltip(
              message: 'Edit shop',
              child: Material(
                color: const Color(0xF7FFFFFF),
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  onTap: onEdit,
                  borderRadius: BorderRadius.circular(8),
                  child: const SizedBox(
                    width: 37,
                    height: 37,
                    child: Icon(
                      Icons.edit_outlined,
                      color: Color(0xFF52606D),
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PhotoPill extends StatelessWidget {
  const _PhotoPill({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: foregroundColor, size: 15),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: foregroundColor,
            fontSize: 12.5,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

class _ShopTitleAndRating extends StatelessWidget {
  const _ShopTitleAndRating();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(
        child: Text(
          'GreenRide City Hub',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _headingColor,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      SizedBox(width: 8),
      _RatingPill(),
    ],
  );
}

class _RatingPill extends StatelessWidget {
  const _RatingPill();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF0),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFFF2B8)),
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: Color(0xFFFFB000), size: 17),
        SizedBox(width: 3),
        Text(
          '4.9',
          style: TextStyle(
            color: _headingColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(width: 3),
        Text('(184)', style: TextStyle(color: _mutedText, fontSize: 11.5)),
      ],
    ),
  );
}

class _ShopHours extends StatelessWidget {
  const _ShopHours();

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 7,
    runSpacing: 5,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFECFBF3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Open Now',
          style: TextStyle(
            color: Color(0xFF087A48),
            fontSize: 12.5,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 4,
            height: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF98A2B3),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 6),
          Text(
            'Closes 9:00 PM',
            style: TextStyle(color: _mutedText, fontSize: 12.5),
          ),
        ],
      ),
    ],
  );
}

class _ShopAddress extends StatelessWidget {
  const _ShopAddress();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Icon(Icons.location_on_outlined, color: _shopGreen, size: 17),
      SizedBox(width: 6),
      Expanded(
        child: Text(
          '123 Galle Road, Colombo 03',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Color(0xFF475467), fontSize: 12.5),
        ),
      ),
    ],
  );
}

class _ShopFeatures extends StatelessWidget {
  const _ShopFeatures();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(
        flex: 11,
        child: _FeatureChip(
          icon: Icons.verified_user_outlined,
          label: 'Free Helmets',
        ),
      ),
      SizedBox(width: 6),
      Expanded(
        flex: 12,
        child: _FeatureChip(
          icon: Icons.shopping_bag_outlined,
          label: 'Locks Included',
        ),
      ),
      SizedBox(width: 6),
      Expanded(
        flex: 11,
        child: _FeatureChip(
          icon: Icons.headset_mic_outlined,
          label: '24/7 Support',
        ),
      ),
    ],
  );
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 30,
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: BoxDecoration(
      color: const Color(0xFFFAFBFC),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: const Color(0xFFE3E7EA)),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: _shopGreen, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(color: _mutedText, fontSize: 11.5),
          ),
        ],
      ),
    ),
  );
}

class _FleetHeading extends StatelessWidget {
  const _FleetHeading({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    const title = Text(
      'MANAGE FLEET',
      style: TextStyle(
        color: Color(0xFF66758A),
        fontSize: 12.5,
        fontWeight: FontWeight.w800,
      ),
    );
    final count = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFECFBF3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 6,
            height: 6,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF16B86A),
                shape: BoxShape.circle,
              ),
            ),
          ),
          SizedBox(width: 6),
          Text(
            '50 Bikes',
            style: TextStyle(
              color: Color(0xFF14834E),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    final addButton = SizedBox(
      height: 36,
      child: FilledButton.icon(
        onPressed: onAdd,
        style: FilledButton.styleFrom(
          backgroundColor: _shopGreen,
          foregroundColor: AppColors.white,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: const StadiumBorder(),
          elevation: 0,
        ),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text(
          'Add Bicycle',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [title, const SizedBox(width: 9), count]),
              const SizedBox(height: 9),
              Align(alignment: Alignment.centerRight, child: addButton),
            ],
          );
        }

        return Row(
          children: [
            title,
            const SizedBox(width: 9),
            count,
            const Spacer(),
            addButton,
          ],
        );
      },
    );
  }
}

class _FleetSearchField extends StatelessWidget {
  const _FleetSearchField({
    required this.controller,
    required this.onChanged,
    required this.onFilter,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      textAlignVertical: TextAlignVertical.center,
      style: const TextStyle(color: _headingColor, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: 'Search by bike ID, model, or hub...',
        hintStyle: const TextStyle(color: Color(0xFF98A2B3), fontSize: 13),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: Color(0xFF98A2B3),
          size: 20,
        ),
        prefixIconConstraints: const BoxConstraints.tightFor(
          width: 44,
          height: 44,
        ),
        suffixIcon: IconButton(
          onPressed: onFilter,
          tooltip: 'Filter fleet',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: const Icon(
            Icons.filter_alt_outlined,
            color: Color(0xFF8291A3),
            size: 20,
          ),
        ),
        suffixIconConstraints: const BoxConstraints.tightFor(
          width: 44,
          height: 44,
        ),
        filled: true,
        fillColor: AppColors.white,
        contentPadding: EdgeInsets.zero,
        border: _searchBorder(),
        enabledBorder: _searchBorder(),
        focusedBorder: _searchBorder(color: _shopGreen, width: 1.4),
      ),
    ),
  );
}

class _FleetBikeCard extends StatelessWidget {
  const _FleetBikeCard({
    required this.bike,
    required this.onEdit,
    required this.onDelete,
  });

  final _ShopBike bike;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    height: 68,
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFF0F2F2)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A101828),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 52,
          height: 52,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFF3F6FA),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E9EF)),
          ),
          child: Image.asset(
            bike.imageAsset,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bike.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _headingColor,
                  fontSize: 14.5,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'ID: ${bike.id} • ${bike.hub}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 11.5,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _FleetActionButton(
          icon: Icons.edit_outlined,
          tooltip: 'Edit ${bike.name}',
          onTap: onEdit,
        ),
        const SizedBox(width: 7),
        _FleetActionButton(
          icon: Icons.delete_outline_rounded,
          tooltip: 'Delete ${bike.name}',
          destructive: true,
          onTap: onDelete,
        ),
      ],
    ),
  );
}

class _FleetActionButton extends StatelessWidget {
  const _FleetActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: destructive ? const Color(0xFFFFF4F5) : const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: destructive
                  ? const Color(0xFFFFDDE2)
                  : const Color(0xFFDCE3EA),
            ),
          ),
          child: Icon(
            icon,
            size: 19,
            color: destructive
                ? const Color(0xFFED4163)
                : const Color(0xFF52606D),
          ),
        ),
      ),
    ),
  );
}

class _EmptyFleetState extends StatelessWidget {
  const _EmptyFleetState();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 36),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFF0F2F2)),
    ),
    child: const Column(
      children: [
        Icon(Icons.pedal_bike_outlined, color: Color(0xFF98A2B3), size: 34),
        SizedBox(height: 9),
        Text(
          'No bikes match your search',
          style: TextStyle(color: _mutedText, fontSize: 13.5),
        ),
      ],
    ),
  );
}

class _ShopBike {
  const _ShopBike({
    required this.name,
    required this.id,
    required this.hub,
    required this.imageAsset,
  });

  final String name;
  final String id;
  final String hub;
  final String imageAsset;
}

OutlineInputBorder _searchBorder({
  Color color = const Color(0xFFDDE3E8),
  double width = 1,
}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(15),
  borderSide: BorderSide(color: color, width: width),
);

const _pageBackground = Color(0xFFF8FAFB);
const _headingColor = Color(0xFF111827);
const _mutedText = Color(0xFF667085);
const _shopGreen = Color(0xFF126F3A);

const _shopBikes = <_ShopBike>[
  _ShopBike(
    name: 'EcoCruiser V2',
    id: '#B-1042',
    hub: 'City Central Hub',
    imageAsset: AppAssets.ecoCruiserBike,
  ),
  _ShopBike(
    name: 'AeroSprint Pro',
    id: '#B-2089',
    hub: 'Marina East Hub',
    imageAsset: AppAssets.aeroSprintBike,
  ),
  _ShopBike(
    name: 'TrailBlazer X',
    id: '#B-3310',
    hub: 'Green Park Station',
    imageAsset: AppAssets.trailBlazerBike,
  ),
  _ShopBike(
    name: 'UrbanGlide Plus',
    id: '#B-4501',
    hub: 'University Point',
    imageAsset: AppAssets.ecoCruiserBike,
  ),
  _ShopBike(
    name: 'VoltRider 500',
    id: '#B-5120',
    hub: 'South Metro Hub',
    imageAsset: AppAssets.aeroSprintBike,
  ),
  _ShopBike(
    name: 'CityCommuter E1',
    id: '#B-6240',
    hub: 'Financial Plaza Hub',
    imageAsset: AppAssets.trailBlazerBike,
  ),
  _ShopBike(
    name: 'EcoStep Mini',
    id: '#B-7188',
    hub: 'Old Town Wharf',
    imageAsset: AppAssets.ecoCruiserBike,
  ),
  _ShopBike(
    name: 'Apex Gravel G3',
    id: '#B-8902',
    hub: 'Eastside Terminal',
    imageAsset: AppAssets.aeroSprintBike,
  ),
];
