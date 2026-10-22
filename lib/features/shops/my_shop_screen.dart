import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import '../rentals/rental_data.dart';
import '../rentals/catalog_form_support.dart';
import '../user/user_form_support.dart';
import 'add_shop_screen.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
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
  final _api = GreenRideApi();
  List<_ShopBike> _bikes = [];
  RentalShop? _shop;
  bool _loading = true;
  bool _publishing = false;
  bool _deleting = false;
  int _shopRevision = 0;
  String? _error;
  String _fleetFilter = 'All Bikes';

  @override
  void initState() {
    super.initState();
    final cached = AppDataStore.instance.myShopData;
    if (cached != null) _applyShop(cached);
    _load();
  }

  Future<void> _load() async {
    final revision = _shopRevision;
    setState(() {
      _loading = _shop == null;
      _error = null;
    });
    try {
      final response = await _api.myShop();
      final data = (response['data'] as Map<String, dynamic>?)?['shop'];
      if (!mounted || revision != _shopRevision) return;
      AppDataStore.instance.myShopData = data is Map<String, dynamic>
          ? data
          : null;
      setState(() {
        _applyShop(data);
      });
    } on ApiException catch (error) {
      if (mounted && revision == _shopRevision && _shop == null) {
        setState(() => _error = userErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyShop(dynamic data) {
    _shop = data is Map<String, dynamic> ? RentalShop.fromApi(data) : null;
    _bikes = data is Map<String, dynamic>
        ? (data['bikes'] as List? ?? [])
              .whereType<Map<String, dynamic>>()
              .map(
                (bike) => _ShopBike(
                  name: bike['name'] as String? ?? '',
                  id: bike['public_id'] as String? ?? '#B-${bike['id']}',
                  hub: _shop!.name,
                  imageAsset: '',
                  raw: bike,
                ),
              )
              .toList()
        : [];
  }

  List<_ShopBike> get _visibleBikes {
    final query = _searchController.text.trim().toLowerCase();

    return _bikes.where((bike) {
      final matchesSearch =
          query.isEmpty ||
          bike.name.toLowerCase().contains(query) ||
          bike.id.toLowerCase().contains(query) ||
          bike.hub.toLowerCase().contains(query);
      final matchesFilter =
          _fleetFilter == 'All Bikes' ||
          (_fleetFilter == 'Available'
              ? bike.raw['is_available'] == true
              : bike.raw['is_available'] == false);
      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  void dispose() {
    _api.close();
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _deleteBike(_ShopBike bike) async {
    if (_deleting ||
        _publishing ||
        !await confirmCatalogRemoval(context, bike.name) ||
        !mounted) {
      return;
    }
    setState(() => _deleting = true);
    try {
      await _api.deleteRentalBike((bike.raw['id'] as num).toInt());
      _shopRevision++;
      invalidateRentalCatalog();
      if (mounted) {
        setState(
          () => _bikes.removeWhere((item) => item.raw['id'] == bike.raw['id']),
        );
        await _load();
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _deleteShop() async {
    final shop = _shop;
    if (_deleting ||
        _publishing ||
        shop == null ||
        shop.id == null ||
        !await confirmCatalogRemoval(context, shop.name, wholeShop: true) ||
        !mounted) {
      return;
    }
    setState(() => _deleting = true);
    try {
      await _api.deleteShop(shop.id!);
      _shopRevision++;
      invalidateRentalCatalog();
      if (!mounted) return;
      setState(() => _applyShop(null));
      _showMessage('Shop deleted.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  Future<void> _openEditShop() async {
    if (_deleting || _publishing) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditShopScreen(shop: _shop!.raw)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _publishShop({bool published = true}) async {
    if (_publishing || _deleting || _shop?.id == null) return;
    setState(() => _publishing = true);
    try {
      final response = await _api.publishShop(_shop!.id!, published: published);
      final data = (response['data'] as Map<String, dynamic>?)?['shop'];
      if (!mounted) return;
      if (data is! Map<String, dynamic>) throw const ApiException(0, {});
      _shopRevision++;
      invalidateRentalCatalog();
      AppDataStore.instance.myShopData = data;
      setState(() => _applyShop(data));
      _showMessage(
        published
            ? 'Your shop is now published.'
            : 'Your shop is hidden from listings.',
      );
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _openAddShop() async {
    final changed = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const AddShopScreen()));
    if (changed == true && mounted) await _load();
  }

  Future<void> _openAddBicycle() async {
    if (_deleting || _publishing) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddBicycleScreen(shop: _shop!.raw)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _openEditBicycle(_ShopBike bike) async {
    if (_deleting || _publishing) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EditBicycleScreen(bike: bike.raw)),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _chooseFleetFilter() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => AppPopup(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final value in ['All Bikes', 'Available', 'Unavailable'])
                ListTile(
                  title: Text(value),
                  selected: _fleetFilter == value,
                  onTap: () => Navigator.pop(context, value),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) setState(() => _fleetFilter = selected);
  }

  void _onNavigationTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 4,
    onMore: () => MoreOptionsSheet.show(context),
  );

  @override
  Widget build(BuildContext context) => _loading
      ? const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: CircularProgressIndicator()),
        )
      : _error != null
      ? Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(title: const Text('My Shop')),
          body: Center(
            child: TextButton(
              onPressed: _load,
              child: const Text('Unable to load shop'),
            ),
          ),
        )
      : _shop == null
      ? Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(title: const Text('My Shop')),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('No shop created yet'),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _openAddShop,
                  child: const Text('Add Shop'),
                ),
              ],
            ),
          ),
        )
      : AnnotatedRegion<SystemUiOverlayStyle>(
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
                      _ShopHeader(
                        published: _shop!.raw['is_published'] != false,
                        busy: _publishing || _deleting,
                        onDelete: _deleteShop,
                        onTogglePublication: () => _publishShop(
                          published: _shop!.raw['is_published'] == false,
                        ),
                      ),
                      if (_deleting) const LinearProgressIndicator(),
                      Expanded(
                        child: ListView(
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
                          children: [
                            _ShopOverviewCard(
                              onEdit: _openEditShop,
                              shop: _shop!,
                            ),
                            if (_shop!.raw['is_published'] == false) ...[
                              const SizedBox(height: 12),
                              const Text(
                                'Draft shop — finish your details and bikes, then publish to appear in listings.',
                                style: TextStyle(color: AppColors.greyText),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: _publishing || _deleting
                                    ? null
                                    : _publishShop,
                                icon: const Icon(Icons.publish_rounded),
                                label: Text(
                                  _publishing ? 'Publishing…' : 'Publish Shop',
                                ),
                              ),
                            ],
                            const SizedBox(height: 22),
                            _FleetHeading(
                              onAdd: _openAddBicycle,
                              count: _bikes.fold(
                                0,
                                (sum, bike) =>
                                    sum +
                                    ((bike.raw['stock_quantity'] as num?)
                                            ?.toInt() ??
                                        0),
                              ),
                            ),
                            const SizedBox(height: 14),
                            _FleetSearchField(
                              controller: _searchController,
                              onChanged: (_) => setState(() {}),
                              onFilter: _chooseFleetFilter,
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
                                  onDelete: () =>
                                      _deleteBike(_visibleBikes[index]),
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
  const _ShopHeader({
    required this.published,
    required this.busy,
    required this.onDelete,
    required this.onTogglePublication,
  });

  final bool published;
  final bool busy;
  final VoidCallback onDelete;
  final VoidCallback onTogglePublication;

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
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: PopupMenuButton<String>(
              tooltip: 'Manage shop',
              enabled: !busy,
              color: AppColors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 16,
              shadowColor: const Color(0x40101828),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              constraints: const BoxConstraints(minWidth: 232, maxWidth: 232),
              menuPadding: EdgeInsets.zero,
              position: PopupMenuPosition.under,
              icon: const Icon(Icons.more_horiz_rounded, color: _headingColor),
              onSelected: (action) =>
                  action == 'delete' ? onDelete() : onTogglePublication(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  enabled: false,
                  padding: const EdgeInsets.fromLTRB(15, 4, 8, 4),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Manage Shop',
                          style: TextStyle(
                            color: AppColors.darkText,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: 30,
                          height: 30,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.softGrey,
                          foregroundColor: AppColors.greyText,
                        ),
                        icon: const Icon(Icons.close_rounded, size: 16),
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(height: 1, color: AppColors.lightBorder),
                _menuItem(
                  'visibility',
                  published ? 'Unpublish Shop' : 'Publish Shop',
                  published
                      ? Icons.visibility_off_outlined
                      : Icons.publish_rounded,
                ),
                const PopupMenuDivider(height: 1, color: AppColors.lightBorder),
                _menuItem(
                  'delete',
                  'Delete Shop',
                  Icons.delete_outline_rounded,
                  destructive: true,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  PopupMenuItem<String> _menuItem(
    String value,
    String label,
    IconData icon, {
    bool destructive = false,
  }) {
    final color = destructive ? AppColors.red : AppColors.secondaryGreen;
    return PopupMenuItem(
      value: value,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: destructive
                  ? const Color(0xFFFFEEEE)
                  : AppColors.lightGreen,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: destructive ? AppColors.red : AppColors.darkText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: AppColors.greyText,
          ),
        ],
      ),
    );
  }
}

class _ShopOverviewCard extends StatelessWidget {
  const _ShopOverviewCard({required this.onEdit, required this.shop});

  final RentalShop shop;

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
        _ShopPhoto(onEdit: onEdit, shop: shop),
        const SizedBox(height: 14),
        _ShopTitleAndRating(shop: shop),
        const SizedBox(height: 7),
        _ShopHours(shop: shop),
        const SizedBox(height: 10),
        const Divider(height: 1, color: Color(0xFFE9ECEB)),
        const SizedBox(height: 10),
        _ShopAddress(shop: shop),
        const SizedBox(height: 11),
        _ShopFeatures(shop: shop),
      ],
    ),
  );
}

class _ShopPhoto extends StatelessWidget {
  const _ShopPhoto({required this.onEdit, required this.shop});

  final RentalShop shop;

  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 156,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(17),
      child: Stack(
        fit: StackFit.expand,
        children: [
          catalogImage(url: shop.imageUrls.firstOrNull),
          if (shop.badge.isNotEmpty)
            Positioned(
              left: 12,
              top: 12,
              child: _PhotoPill(
                backgroundColor: Color(0xFF178D5E),
                foregroundColor: AppColors.white,
                icon: Icons.verified_rounded,
                label: shop.badge,
              ),
            ),
          if (shop.distance.isNotEmpty)
            Positioned(
              right: 12,
              top: 12,
              child: _PhotoPill(
                backgroundColor: Color(0xF7FFFFFF),
                foregroundColor: _headingColor,
                icon: Icons.near_me_outlined,
                label: shop.distance,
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
  const _ShopTitleAndRating({required this.shop});

  final RentalShop shop;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          shop.name,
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
      _RatingPill(shop: shop),
    ],
  );
}

class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.shop});

  final RentalShop shop;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF0),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: const Color(0xFFFFF2B8)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: Color(0xFFFFB000), size: 17),
        SizedBox(width: 3),
        Text(
          shop.rating,
          style: TextStyle(
            color: _headingColor,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(width: 3),
        Text(
          '(${shop.reviews})',
          style: TextStyle(color: _mutedText, fontSize: 11.5),
        ),
      ],
    ),
  );
}

class _ShopHours extends StatelessWidget {
  const _ShopHours({required this.shop});

  final RentalShop shop;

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
        child: Text(
          shop.status,
          style: TextStyle(
            color: Color(0xFF087A48),
            fontSize: 12.5,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      Row(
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
            shop.hours.isEmpty ? '' : 'Closes ${shop.hours}',
            style: TextStyle(color: _mutedText, fontSize: 12.5),
          ),
        ],
      ),
    ],
  );
}

class _ShopAddress extends StatelessWidget {
  const _ShopAddress({required this.shop});

  final RentalShop shop;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(Icons.location_on_outlined, color: _shopGreen, size: 17),
      SizedBox(width: 6),
      Expanded(
        child: Text(
          shop.address,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: Color(0xFF475467), fontSize: 12.5),
        ),
      ),
    ],
  );
}

class _ShopFeatures extends StatelessWidget {
  const _ShopFeatures({required this.shop});
  final RentalShop shop;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final feature in shop.facilities)
        _FeatureChip(icon: Icons.check_circle_outline, label: feature),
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
  const _FleetHeading({required this.onAdd, required this.count});

  final int count;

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
      child: Row(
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
            '${this.count} Bikes',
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
          child: catalogImage(
            url: (bike.raw['image_urls'] as List?)
                ?.whereType<String>()
                .firstOrNull,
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
          'No bikes to display',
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
    required this.raw,
  });

  final String name;
  final String id;
  final String hub;
  final String imageAsset;
  final Map<String, dynamic> raw;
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
