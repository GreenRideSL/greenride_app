import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../services/greenride_api.dart';
import '../rentals/catalog_form_support.dart';
import '../user/user_form_support.dart';

class EditBicycleScreen extends StatefulWidget {
  const EditBicycleScreen({
    super.key,
    this.bike,
    this.name = '',
    this.bicycleId = '',
    this.pickupLocation = '',
    this.imageAsset = '',
  });

  final Map<String, dynamic>? bike;
  final String name;
  final String bicycleId;
  final String pickupLocation;
  final String imageAsset;

  @override
  State<EditBicycleScreen> createState() => _EditBicycleScreenState();
}

class _EditBicycleScreenState extends State<EditBicycleScreen> {
  final _api = GreenRideApi();
  final _nameController = TextEditingController();
  final _typeController = TextEditingController();
  final _idController = TextEditingController();
  final _rangeController = TextEditingController();
  final _gearsController = TextEditingController();
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '1');
  final _pickupController = TextEditingController();
  final _descriptionController = TextEditingController();
  final Set<String> _selectedFeatures = {};
  final List<Uint8List> _photos = [];
  List<String> _imageUrls = [];
  Map<String, dynamic>? _shop;
  Map<String, dynamic>? _bike;
  bool _available = true;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final response = await _api.myShop();
      _shop =
          (response['data'] as Map<String, dynamic>?)?['shop']
              as Map<String, dynamic>?;
      _bike = widget.bike;
      if (_bike == null ||
          _bike!['can_edit'] != true ||
          _shop?['id'] != _bike!['shop_id']) {
        throw const ApiException(
          0,
          {},
          message: 'Bicycle unavailable for editing.',
        );
      }
      if (_shop == null || _shop!['can_edit'] != true) {
        throw const ApiException(0, {}, message: 'Create your shop first.');
      }
      if (!mounted) return;
      _pickupController.text = _shop!['name'] as String? ?? '';
      if (_bike != null) {
        final data = _bike!;
        _nameController.text = data['name'] as String? ?? '';
        _typeController.text = data['type'] as String? ?? '';
        _idController.text = data['public_id'] as String? ?? '';
        _descriptionController.text = data['description'] as String? ?? '';
        _priceController.text =
            (((data['hourly_rate_minor'] as num?) ?? 0) / 100).toStringAsFixed(
              2,
            );
        _stockController.text = '${data['stock_quantity'] ?? 0}';
        _available = data['is_available'] == true;
        _imageUrls =
            (data['image_urls'] as List?)?.whereType<String>().toList() ?? [];
        _selectedFeatures.addAll(
          (data['features'] as List?)?.whereType<String>() ?? [],
        );
        for (final spec
            in (data['specs'] as List?)?.whereType<Map>() ?? <Map>[]) {
          final label = '${spec['label'] ?? spec['key'] ?? ''}'.toLowerCase();
          final value = '${spec['value'] ?? ''}';
          if (label.contains('range')) _rangeController.text = value;
          if (label.contains('gear')) _gearsController.text = value;
          if (label.contains('weight')) _weightController.text = value;
          if (label.contains('height')) _heightController.text = value;
        }
      }
    } on ApiException catch (error) {
      _error = userErrorMessage(error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_saving || _imageUrls.length + _photos.length >= 5) return;
    try {
      final photo = await pickCatalogPhoto(context);
      if (photo != null && mounted) setState(() => _photos.add(photo));
    } catch (_) {
      if (mounted) _showMessage('Unable to select photo.');
    }
  }

  void _removePhoto(int index) => setState(() {
    if (index < _imageUrls.length) {
      _imageUrls.removeAt(index);
    } else {
      _photos.removeAt(index - _imageUrls.length);
    }
  });

  Future<void> _addFeature() async {
    final value = await customCatalogValue(context, 'Add feature');
    if (value != null && mounted) setState(() => _selectedFeatures.add(value));
  }

  Future<void> _removeBike() async {
    if (_saving ||
        _bike == null ||
        !await confirmCatalogRemoval(context, _nameController.text) ||
        !mounted) {
      return;
    }
    setState(() => _saving = true);
    try {
      await _api.deleteRentalBike((_bike!['id'] as num).toInt());
      invalidateRentalCatalog();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    _idController.dispose();
    _rangeController.dispose();
    _gearsController.dispose();
    _weightController.dispose();
    _heightController.dispose();
    _priceController.dispose();
    _pickupController.dispose();
    _descriptionController.dispose();
    _stockController.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_saving || _loading) return;
    final price = double.tryParse(_priceController.text.trim());
    final stock = int.tryParse(_stockController.text.trim());
    if (price == null ||
        !price.isFinite ||
        price < 0 ||
        stock == null ||
        stock < 0) {
      _showMessage('Enter a valid price and stock quantity.');
      return;
    }
    setState(() => _saving = true);
    try {
      final specs = <Map<String, dynamic>>[
        for (final pair in [
          ('Battery Range', _rangeController.text),
          ('Gears', _gearsController.text),
          ('Weight', _weightController.text),
          ('Recommended Height', _heightController.text),
        ])
          if (pair.$2.trim().isNotEmpty)
            {'label': pair.$1, 'value': pair.$2.trim()},
        for (final item
            in (_bike?['specs'] as List?)?.whereType<Map<String, dynamic>>() ??
                <Map<String, dynamic>>[])
          if (![
            'battery range',
            'range',
            'gears',
            'weight',
            'recommended height',
            'height',
          ].contains('${item['label'] ?? item['key']}'.toLowerCase()))
            item,
      ];
      await _api.saveRentalBike(
        {
          'name': _nameController.text.trim(),
          if (_idController.text.trim().isNotEmpty)
            'public_id': _idController.text.trim().replaceFirst('#', ''),
          'type': switch (_typeController.text) {
            'Electric Hybrid' => 'Electric',
            'Road Bike' => 'Road',
            'Mountain Bike' => 'Mountain',
            'City Bike' => 'City',
            _ => _typeController.text.trim(),
          },
          'description': _descriptionController.text.trim(),
          'hourly_rate_minor': (price * 100).round(),
          'currency': AppConfig.currencyCode,
          'stock_quantity': stock,
          'specs': specs,
          'features': _selectedFeatures.toList(),
          'is_available': _available,
          'image_urls': _imageUrls,
        },
        id: (_bike!['id'] as num).toInt(),
        images: _photos,
      );
      invalidateRentalCatalog();
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _showMessage(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _chooseValue({
    required String title,
    required List<String> values,
    required TextEditingController controller,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => AppPopup(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: _headingColor,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              for (final value in values)
                ListTile(
                  title: Text(value),
                  trailing: value == controller.text
                      ? const Icon(Icons.check_rounded, color: _bicycleGreen)
                      : null,
                  onTap: () => Navigator.of(context).pop(value),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => controller.text = selected);
    }
  }

  void _toggleFeature(String feature) {
    setState(() {
      if (!_selectedFeatures.remove(feature)) {
        _selectedFeatures.add(feature);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _loading
      ? const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: CircularProgressIndicator()),
        )
      : _error != null
      ? Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(),
          body: Center(child: Text(_error!)),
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
              backgroundColor: AppColors.white,
              body: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      children: [
                        _EditBicycleHeader(
                          onBack: () => Navigator.of(context).maybePop(),
                          onSave: _finish,
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CatalogPhotos(
                                  urls: _imageUrls,
                                  photos: _photos,
                                  onAdd: _pickPhoto,
                                  onRemove: _removePhoto,
                                ),
                                const SizedBox(height: 16),
                                _BicycleSectionCard(
                                  title: 'Basic Information',
                                  child: Column(
                                    children: [
                                      _BicycleFieldRow(
                                        icon: Icons.pedal_bike_rounded,
                                        label: 'Bicycle Name',
                                        controller: _nameController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.list_rounded,
                                        label: 'Bicycle Type',
                                        controller: _typeController,
                                        readOnly: true,
                                        onTap: () => _chooseValue(
                                          title: 'Bicycle Type',
                                          values: const [
                                            'Electric Hybrid',
                                            'City Bike',
                                            'Mountain Bike',
                                            'Road Bike',
                                          ],
                                          controller: _typeController,
                                        ),
                                        trailing: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFF8291A3),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.sell_outlined,
                                        label: 'Bicycle ID',
                                        controller: _idController,
                                        readOnly: true,
                                        trailing: const Icon(
                                          Icons.lock_rounded,
                                          color: Color(0xFF94A3B8),
                                          size: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _BicycleSectionCard(
                                  title: 'Bike Details',
                                  child: Column(
                                    children: [
                                      _BicycleFieldRow(
                                        icon: Icons.battery_5_bar_outlined,
                                        label: 'Battery Range',
                                        controller: _rangeController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.settings_outlined,
                                        label: 'Gears',
                                        controller: _gearsController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.scale_outlined,
                                        label: 'Weight',
                                        controller: _weightController,
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.accessibility_new_rounded,
                                        label: 'Recommended\nHeight',
                                        controller: _heightController,
                                        textInputAction: TextInputAction.next,
                                        labelLines: 2,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _BicycleSectionCard(
                                  title: 'Rental Details',
                                  child: Column(
                                    children: [
                                      _BicycleFieldRow(
                                        icon: Icons.monetization_on_outlined,
                                        label:
                                            'Price / hour\n(${AppConfig.currencyCode})',
                                        controller: _priceController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.inventory_2_outlined,
                                        label: 'Stock Quantity',
                                        controller: _stockController,
                                        keyboardType: TextInputType.number,
                                      ),
                                      const SizedBox(height: 11),
                                      _BicycleFieldRow(
                                        icon: Icons.location_on_outlined,
                                        label: 'Pickup Location',
                                        controller: _pickupController,
                                        readOnly: true,
                                        onTap: () => _chooseValue(
                                          title: 'Pickup Location',
                                          values: [_pickupController.text],
                                          controller: _pickupController,
                                        ),
                                        trailing: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFF8291A3),
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      _AvailabilityRow(
                                        value: _available,
                                        onChanged: (value) =>
                                            setState(() => _available = value),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _DescriptionCard(
                                  controller: _descriptionController,
                                ),
                                const SizedBox(height: 16),
                                _BicycleSectionCard(
                                  title: 'Features',
                                  subtitle: 'Select all that apply',
                                  child: _FeaturesGrid(
                                    selected: _selectedFeatures,
                                    onChanged: _toggleFeature,
                                    onAddCustom: _addFeature,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                _EditBicycleActions(
                                  onRemove: _removeBike,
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

class _EditBicycleHeader extends StatelessWidget {
  const _EditBicycleHeader({required this.onBack, required this.onSave});

  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 80,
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
                size: 30,
              ),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 72),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Edit Bicycle',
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
                'Update your bike listing',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 13.5,
                  height: 1,
                ),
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

class _BicycleSectionCard extends StatelessWidget {
  const _BicycleSectionCard({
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
    decoration: _cardDecoration,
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
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
          ),
        ],
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _BicycleFieldRow extends StatelessWidget {
  const _BicycleFieldRow({
    required this.icon,
    required this.label,
    required this.controller,
    this.keyboardType,
    this.textInputAction,
    this.readOnly = false,
    this.trailing,
    this.onTap,
    this.labelLines = 1,
  });

  final IconData icon;
  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool readOnly;
  final Widget? trailing;
  final VoidCallback? onTap;
  final int labelLines;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 148,
        child: Row(
          children: [
            Icon(icon, color: _bicycleGreen, size: 19),
            const SizedBox(width: 11),
            Flexible(
              child: Text(
                label,
                maxLines: labelLines,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF475467),
                  fontSize: 13.5,
                  height: 1.2,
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
            style: const TextStyle(color: Color(0xFF344054), fontSize: 13.5),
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
              focusedBorder: _fieldBorder(color: _bicycleGreen, width: 1.4),
            ),
          ),
        ),
      ),
    ],
  );
}

class _AvailabilityRow extends StatelessWidget {
  const _AvailabilityRow({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const SizedBox(
        width: 148,
        child: Row(
          children: [
            Icon(Icons.calendar_today_outlined, color: _bicycleGreen, size: 19),
            SizedBox(width: 11),
            Text(
              'Availability',
              style: TextStyle(
                color: Color(0xFF475467),
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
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
        activeTrackColor: _bicycleGreen,
        inactiveThumbColor: AppColors.white,
        inactiveTrackColor: const Color(0xFFD7DEE5),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    ],
  );
}

class _DescriptionCard extends StatelessWidget {
  const _DescriptionCard({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          width: 116,
          child: Text(
            'Description',
            style: TextStyle(
              color: _headingColor,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Expanded(
          child: SizedBox(
            height: 92,
            child: TextField(
              controller: controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                color: Color(0xFF475467),
                fontSize: 13.5,
                height: 1.45,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.all(12),
                border: _fieldBorder(),
                enabledBorder: _fieldBorder(),
                focusedBorder: _fieldBorder(color: _bicycleGreen, width: 1.4),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _FeaturesGrid extends StatelessWidget {
  const _FeaturesGrid({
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
        builder: (context, constraints) {
          final largeText = MediaQuery.textScalerOf(context).scale(12.5) > 18;
          final columns = constraints.maxWidth < 280 || largeText ? 1 : 2;
          final width = (constraints.maxWidth - (columns - 1) * 8) / columns;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final feature in _features)
                SizedBox(
                  width: width,
                  child: _FeatureOption(
                    feature: feature,
                    selected: selected.contains(feature.label),
                    onTap: () => onChanged(feature.label),
                  ),
                ),
            ],
          );
        },
      ),
      if (selected.any(
        (value) => !_features.any((option) => option.label == value),
      ))
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final value in selected.where(
              (value) => !_features.any((option) => option.label == value),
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
            foregroundColor: _bicycleGreen,
            side: const BorderSide(color: _bicycleGreen),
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
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ],
  );
}

class _FeatureOption extends StatelessWidget {
  const _FeatureOption({
    required this.feature,
    required this.selected,
    required this.onTap,
  });

  final _BicycleFeature feature;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFFF1FBF6) : const Color(0xFFF8FAFC),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? const Color(0xFFC7EFDB) : const Color(0xFFE1E6EB),
          ),
        ),
        child: Row(
          children: [
            Icon(
              feature.icon,
              color: selected ? _bicycleGreen : const Color(0xFF718096),
              size: 16,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                feature.label,
                softWrap: true,
                textAlign: TextAlign.start,
                style: const TextStyle(
                  color: Color(0xFF344054),
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: selected ? _bicycleGreen : Colors.transparent,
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
                      size: 11,
                    )
                  : null,
            ),
          ],
        ),
      ),
    ),
  );
}

class _EditBicycleActions extends StatelessWidget {
  const _EditBicycleActions({required this.onRemove, required this.onSave});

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
            'Remove Bicycle',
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
            backgroundColor: const Color(0xFF096E37),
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

class _BicycleFeature {
  const _BicycleFeature(this.icon, this.label);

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

final _cardDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: const Color(0xFFE2E6E9)),
);

const _headingColor = Color(0xFF111827);
const _bicycleGreen = Color(0xFF07845D);

const _features = <_BicycleFeature>[
  _BicycleFeature(Icons.eco_rounded, 'Long Battery Life'),
  _BicycleFeature(Icons.bolt_rounded, 'Pedal Assist'),
  _BicycleFeature(Icons.settings_outlined, 'Shimano Gears'),
  _BicycleFeature(Icons.shopping_bag_outlined, 'Rear Rack'),
  _BicycleFeature(Icons.circle_outlined, 'Helmet Included'),
  _BicycleFeature(Icons.shopping_basket_outlined, 'Basket'),
  _BicycleFeature(Icons.close_fullscreen_rounded, 'Suspension'),
  _BicycleFeature(Icons.adjust_rounded, 'Disc Brakes'),
];
