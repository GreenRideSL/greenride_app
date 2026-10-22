import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../services/greenride_api.dart';
import '../rentals/catalog_form_support.dart';
import '../user/user_form_support.dart';

class EditShopScreen extends StatefulWidget {
  const EditShopScreen({super.key, this.shop});

  final Map<String, dynamic>? shop;

  @override
  State<EditShopScreen> createState() => _EditShopScreenState();
}

class _EditShopScreenState extends State<EditShopScreen> {
  final _api = GreenRideApi();
  final _shopNameController = TextEditingController();
  final _shopIdController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _openingTimeController = TextEditingController();
  final _closingTimeController = TextEditingController();
  final Set<String> _selectedAmenities = {};
  final List<Uint8List> _photos = [];
  List<String> _imageUrls = [];
  Map<String, dynamic>? _shop;
  bool _isOpen = true;
  bool _saving = false;
  bool _loading = true;
  bool _hoursChanged = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadShop();
  }

  Future<void> _loadShop() async {
    try {
      final response = widget.shop == null ? await _api.myShop() : null;
      final data =
          widget.shop ?? (response?['data'] as Map<String, dynamic>?)?['shop'];
      if (data is! Map<String, dynamic> || data['can_edit'] != true) {
        throw const ApiException(
          0,
          {},
          message: 'Shop unavailable for editing.',
        );
      }
      if (!mounted) return;
      _shop = data;
      _shopNameController.text = data['name'] as String? ?? '';
      _shopIdController.text = data['public_id'] as String? ?? '';
      _addressController.text = data['address'] as String? ?? '';
      _phoneController.text = data['phone'] as String? ?? '';
      final hours = data['hours'];
      final slots = hours is Map
          ? hours.values.whereType<List>().where((slots) => slots.isNotEmpty)
          : null;
      final slot = slots == null || slots.isEmpty
          ? null
          : slots.first.first as Map;
      _openingTimeController.text = slot?['open'] as String? ?? '';
      _closingTimeController.text = slot?['close'] as String? ?? '';
      _selectedAmenities.addAll(
        (data['facilities'] as List?)?.whereType<String>() ?? [],
      );
      _imageUrls =
          (data['image_urls'] as List?)?.whereType<String>().toList() ?? [];
      _isOpen = data['accepting_rentals'] == true;
    } on ApiException catch (error) {
      _loadError = userErrorMessage(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_saving) return;
    try {
      final photo = await pickCatalogPhoto(context);
      if (photo != null && mounted) {
        setState(() {
          _photos
            ..clear()
            ..add(photo);
          _imageUrls = [];
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to select photo.')),
        );
      }
    }
  }

  Future<void> _addAmenity() async {
    final value = await customCatalogValue(context, 'Add amenity');
    if (value != null && mounted) setState(() => _selectedAmenities.add(value));
  }

  Future<void> _removeShop() async {
    if (_saving ||
        _shop == null ||
        !await confirmCatalogRemoval(
          context,
          _shopNameController.text,
          wholeShop: true,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _api.deleteShop((_shop!['id'] as num).toInt());
      invalidateRentalCatalog();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopIdController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _openingTimeController.dispose();
    _closingTimeController.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving || _loading) return;
    setState(() => _saving = true);
    try {
      await _api.saveShop(
        {
          'name': _shopNameController.text.trim(),
          if (_shopIdController.text.trim().isNotEmpty)
            'public_id': _shopIdController.text.trim().replaceFirst('#', ''),
          'address': _addressController.text.trim(),
          'phone': _phoneController.text.trim(),
          'hours': _shop != null && !_hoursChanged
              ? _shop!['hours']
              : dailyShopHours(
                  _openingTimeController.text,
                  _closingTimeController.text,
                ),
          'facilities': _selectedAmenities.toList(),
          'accepting_rentals': _isOpen,
          'image_urls': _imageUrls,
        },
        id: (_shop!['id'] as num).toInt(),
        images: _photos,
      );
      invalidateRentalCatalog();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(userErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTime({required bool opening}) async {
    final initialTime = opening
        ? parseCatalogTime(
            _openingTimeController.text,
            const TimeOfDay(hour: 8, minute: 0),
          )
        : parseCatalogTime(
            _closingTimeController.text,
            const TimeOfDay(hour: 21, minute: 0),
          );
    final selected = await showTimePicker(
      context: context,
      builder: AppPopup.builder,
      initialTime: initialTime,
    );
    if (selected == null || !mounted) return;

    setState(() {
      final value = catalogTime(selected);
      _hoursChanged = true;
      if (opening) {
        _openingTimeController.text = value;
      } else {
        _closingTimeController.text = value;
      }
    });
  }

  void _toggleAmenity(String amenity) {
    setState(() {
      if (!_selectedAmenities.remove(amenity)) {
        _selectedAmenities.add(amenity);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _loading
      ? const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: CircularProgressIndicator()),
        )
      : _loadError != null
      ? Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(),
          body: Center(child: Text(_loadError!)),
        )
      : AbsorbPointer(
          absorbing: _saving,
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.dark.copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: AppColors.white,
              systemNavigationBarIconBrightness: Brightness.dark,
            ),
            child: Scaffold(
              bottomSheet: _saving ? const LinearProgressIndicator() : null,
              backgroundColor: _pageBackground,
              body: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      children: [
                        _EditShopHeader(
                          onBack: () => Navigator.of(context).maybePop(),
                          onSave: _finish,
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CatalogPhotos(
                                  urls: _imageUrls,
                                  photos: _photos,
                                  maximum: 1,
                                  onAdd: _pickPhoto,
                                  onRemove: (_) => setState(() {
                                    _imageUrls = [];
                                    _photos.clear();
                                  }),
                                ),
                                const SizedBox(height: 16),
                                _EditSectionCard(
                                  title: 'Basic Information',
                                  child: Column(
                                    children: [
                                      _EditShopFieldRow(
                                        icon: Icons.storefront_outlined,
                                        label: 'Shop Name',
                                        controller: _shopNameController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 12),
                                      _EditShopFieldRow(
                                        icon: Icons.sell_outlined,
                                        label: 'Shop ID',
                                        controller: _shopIdController,
                                        readOnly: true,
                                        trailing: const Icon(
                                          Icons.lock_rounded,
                                          color: Color(0xFF99A8BA),
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _EditSectionCard(
                                  title: 'Contact & Location',
                                  child: Column(
                                    children: [
                                      _EditShopFieldRow(
                                        icon: Icons.location_on_outlined,
                                        label: 'Address',
                                        controller: _addressController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 12),
                                      _EditShopFieldRow(
                                        icon: Icons.phone_outlined,
                                        label: 'Phone',
                                        controller: _phoneController,
                                        keyboardType: TextInputType.phone,
                                        textInputAction: TextInputAction.done,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _EditSectionCard(
                                  title: 'Operating Hours',
                                  child: Column(
                                    children: [
                                      _EditShopFieldRow(
                                        icon: Icons.schedule_rounded,
                                        label: 'Opening Time',
                                        controller: _openingTimeController,
                                        readOnly: true,
                                        onTap: () => _pickTime(opening: true),
                                      ),
                                      const SizedBox(height: 12),
                                      _EditShopFieldRow(
                                        icon: Icons.schedule_rounded,
                                        label: 'Closing Time',
                                        controller: _closingTimeController,
                                        readOnly: true,
                                        onTap: () => _pickTime(opening: false),
                                      ),
                                      const SizedBox(height: 11),
                                      _OpenStatusRow(
                                        value: _isOpen,
                                        onChanged: (value) =>
                                            setState(() => _isOpen = value),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _EditSectionCard(
                                  title: 'Amenities',
                                  subtitle: 'Select all that apply',
                                  child: _AmenitiesGrid(
                                    selected: _selectedAmenities,
                                    onChanged: _toggleAmenity,
                                    onAddCustom: _addAmenity,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _EditShopActions(
                                  onRemove: _removeShop,
                                  onSave: _finish,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
}

class _EditShopHeader extends StatelessWidget {
  const _EditShopHeader({required this.onBack, required this.onSave});

  final VoidCallback onBack;
  final VoidCallback onSave;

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
            padding: const EdgeInsets.only(left: 12),
            child: IconButton(
              onPressed: onBack,
              tooltip: 'Back',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: _headingColor,
                size: 29,
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 70),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Edit Shop',
                maxLines: 1,
                style: TextStyle(
                  color: _headingColor,
                  fontSize: 21,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Update your shop details',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _mutedText, fontSize: 13.5, height: 1),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: onSave,
              style: TextButton.styleFrom(
                foregroundColor: _headingColor,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                minimumSize: const Size(52, 44),
              ),
              child: const Text(
                'Save',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _EditSectionCard extends StatelessWidget {
  const _EditSectionCard({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE2E6E9)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _headingColor,
            fontSize: 18,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 13),
          ),
        ],
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _EditShopFieldRow extends StatelessWidget {
  const _EditShopFieldRow({
    required this.icon,
    required this.label,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.readOnly = false,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 126,
        child: Row(
          children: [
            Icon(icon, color: _editGreen, size: 20),
            const SizedBox(width: 11),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF344054),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: SizedBox(
          height: 42,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            readOnly: readOnly,
            onTap: onTap,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(color: _headingColor, fontSize: 13.5),
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints.tightFor(height: 42),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 11,
              ),
              suffixIcon: trailing,
              suffixIconConstraints: trailing == null
                  ? null
                  : const BoxConstraints.tightFor(width: 38, height: 42),
              border: _fieldBorder(),
              enabledBorder: _fieldBorder(),
              focusedBorder: _fieldBorder(color: _editGreen, width: 1.4),
            ),
          ),
        ),
      ),
    ],
  );
}

class _OpenStatusRow extends StatelessWidget {
  const _OpenStatusRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(
        width: 126,
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, color: _editGreen, size: 20),
            SizedBox(width: 11),
            Flexible(
              child: Text(
                'Open Now',
                maxLines: 1,
                style: TextStyle(
                  color: Color(0xFF344054),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      const Spacer(),
      Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: AppColors.white,
        activeTrackColor: _editGreen,
        inactiveThumbColor: AppColors.white,
        inactiveTrackColor: const Color(0xFFD7DEE5),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ],
  );
}

class _AmenitiesGrid extends StatelessWidget {
  const _AmenitiesGrid({
    required this.selected,
    required this.onChanged,
    required this.onAddCustom,
  });

  final Set<String> selected;
  final ValueChanged<String> onChanged;
  final VoidCallback onAddCustom;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _amenities.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            mainAxisExtent: constraints.maxWidth < 300 ? 39 : 36,
          ),
          itemBuilder: (context, index) {
            final amenity = _amenities[index];
            return _AmenityOption(
              amenity: amenity,
              selected: selected.contains(amenity.label),
              onTap: () => onChanged(amenity.label),
            );
          },
        ),
      ),
      if (selected.any(
        (value) => !_amenities.any((option) => option.label == value),
      ))
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final value in selected.where(
              (value) => !_amenities.any((option) => option.label == value),
            ))
              InputChip(label: Text(value), onDeleted: () => onChanged(value)),
          ],
        ),
      const SizedBox(height: 14),
      SizedBox(
        height: 36,
        child: OutlinedButton.icon(
          onPressed: onAddCustom,
          style: OutlinedButton.styleFrom(
            foregroundColor: _editGreen,
            side: const BorderSide(color: _editGreen),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 19),
          label: const Text(
            'Add Custom',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    ],
  );
}

class _AmenityOption extends StatelessWidget {
  const _AmenityOption({
    required this.amenity,
    required this.selected,
    required this.onTap,
  });

  final _Amenity amenity;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFFF1FBF6) : const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? const Color(0xFFC7EFDB) : const Color(0xFFE1E6EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              amenity.icon,
              color: selected ? _editGreen : const Color(0xFF718096),
              size: 18,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                amenity.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF344054),
                  fontSize: 12.5,
                ),
              ),
            ),
            const SizedBox(width: 5),
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: selected ? _editGreen : Colors.transparent,
                shape: BoxShape.circle,
                border: selected
                    ? null
                    : Border.all(color: const Color(0xFFCBD5DF)),
              ),
              alignment: Alignment.center,
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      color: AppColors.white,
                      size: 13,
                    )
                  : null,
            ),
          ],
        ),
      ),
    ),
  );
}

class _EditShopActions extends StatelessWidget {
  const _EditShopActions({required this.onRemove, required this.onSave});

  final VoidCallback onRemove;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          onPressed: onRemove,
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFEF4664),
            side: const BorderSide(color: Color(0xFFF28AA0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: const Icon(Icons.delete_outline_rounded, size: 21),
          label: const Text(
            'Remove Shop',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        height: 53,
        child: FilledButton.icon(
          onPressed: onSave,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF096C35),
            foregroundColor: AppColors.white,
            elevation: 2,
            shadowColor: const Color(0x33006B3A),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: const Icon(Icons.check_rounded, size: 21),
          label: const Text(
            'Save Changes',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ],
  );
}

class _Amenity {
  const _Amenity(this.icon, this.label);

  final IconData icon;
  final String label;
}

OutlineInputBorder _fieldBorder({
  Color color = const Color(0xFFDDE3E8),
  double width = 1,
}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: BorderSide(color: color, width: width),
);

const _pageBackground = Color(0xFFF8FAFB);
const _headingColor = Color(0xFF111827);
const _mutedText = Color(0xFF667085);
const _editGreen = Color(0xFF07845D);

const _amenities = <_Amenity>[
  _Amenity(Icons.health_and_safety_outlined, 'Free Helmets'),
  _Amenity(Icons.lock_outline_rounded, 'Locks Included'),
  _Amenity(Icons.headset_mic_outlined, '24/7 Support'),
  _Amenity(Icons.bolt_rounded, 'Charging Point'),
  _Amenity(Icons.build_outlined, 'Repair Tools'),
  _Amenity(Icons.local_parking_rounded, 'Parking'),
  _Amenity(Icons.water_drop_outlined, 'Wash Station'),
  _Amenity(Icons.photo_camera_outlined, 'CCTV Security'),
];
