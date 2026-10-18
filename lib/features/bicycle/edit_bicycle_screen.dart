import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';

class EditBicycleScreen extends StatefulWidget {
  const EditBicycleScreen({
    super.key,
    this.name = 'EcoCruiser V3',
    this.bicycleId = '#B-1043',
    this.pickupLocation = 'GreenRide City Hub',
    this.imageAsset = AppAssets.ecoCruiserHero,
  });

  final String name;
  final String bicycleId;
  final String pickupLocation;
  final String imageAsset;

  @override
  State<EditBicycleScreen> createState() => _EditBicycleScreenState();
}

class _EditBicycleScreenState extends State<EditBicycleScreen> {
  late final TextEditingController _nameController;
  final _typeController = TextEditingController(text: 'Electric Hybrid');
  late final TextEditingController _idController;
  final _rangeController = TextEditingController(text: 'Up to 85 km');
  final _gearsController = TextEditingController(text: 'Shimano 7-speed');
  final _weightController = TextEditingController(text: '22 kg');
  final _heightController = TextEditingController(text: '160 - 190 cm');
  final _priceController = TextEditingController(text: r'$15 / hr');
  late final TextEditingController _pickupController;
  final _descriptionController = TextEditingController(
    text: 'Comfortable electric bike ideal for city rides, daily commuting, and gentle hills. Smooth handling and long battery life.',
  );

  final Set<String> _selectedFeatures = {
    'Long Battery Life',
    'Pedal Assist',
    'Shimano Gears',
    'Rear Rack',
  };

  bool _available = true;
  bool _showPhotos = true;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.name);
    _idController = TextEditingController(text: widget.bicycleId);
    _pickupController = TextEditingController(text: widget.pickupLocation);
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
    super.dispose();
  }

  void _finish() => Navigator.of(context).maybePop();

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
      showDragHandle: true,
      builder: (context) => SafeArea(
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
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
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
                        _BicyclePhotoGallery(
                          imageAsset: widget.imageAsset,
                          showPhotos: _showPhotos,
                          onRemove: () => setState(() => _showPhotos = false),
                          onRestore: () => setState(() => _showPhotos = true),
                          onAdd: () => _showMessage(
                            'Additional bicycle photos will be connected later.',
                          ),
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
                                label: 'Price per hour',
                                controller: _priceController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                textInputAction: TextInputAction.next,
                              ),
                              const SizedBox(height: 11),
                              _BicycleFieldRow(
                                icon: Icons.location_on_outlined,
                                label: 'Pickup Location',
                                controller: _pickupController,
                                readOnly: true,
                                onTap: () => _chooseValue(
                                  title: 'Pickup Location',
                                  values: const [
                                    'GreenRide City Hub',
                                    'Marina East Hub',
                                    'Green Park Station',
                                  ],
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
                        _DescriptionCard(controller: _descriptionController),
                        const SizedBox(height: 16),
                        _BicycleSectionCard(
                          title: 'Features',
                          subtitle: 'Select all that apply',
                          child: _FeaturesGrid(
                            selected: _selectedFeatures,
                            onChanged: _toggleFeature,
                            onAddCustom: () => _showMessage(
                              'Custom bicycle features will be available later.',
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _EditBicycleActions(onRemove: _finish, onSave: _finish),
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

class _BicyclePhotoGallery extends StatelessWidget {
  const _BicyclePhotoGallery({
    required this.imageAsset,
    required this.showPhotos,
    required this.onRemove,
    required this.onRestore,
    required this.onAdd,
  });

  final String imageAsset;
  final bool showPhotos;
  final VoidCallback onRemove;
  final VoidCallback onRestore;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _DashedRoundedBorderPainter(
      color: Color(0xFF63DDB0),
      radius: 17,
    ),
    child: Container(
      height: 184,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FAF5),
        borderRadius: BorderRadius.circular(17),
      ),
      child: showPhotos
          ? Row(
              children: [
                Expanded(
                  flex: 12,
                  child: _MainBicyclePhoto(
                    imageAsset: imageAsset,
                    onRemove: onRemove,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  flex: 13,
                  child: Column(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _GalleryPhoto(
                                alignment: Alignment.topLeft,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: _GalleryPhoto(
                                alignment: Alignment.topRight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 7),
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(
                              child: _GalleryPhoto(
                                alignment: Alignment.bottomLeft,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: _GalleryPhoto(
                                alignment: Alignment.bottomRight,
                              ),
                            ),
                            const SizedBox(width: 7),
                            SizedBox(
                              width: 44,
                              child: _AddPhotoTile(onTap: onAdd),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            )
          : Material(
              color: const Color(0xFFF8FCFA),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: onRestore,
                borderRadius: BorderRadius.circular(12),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_photo_alternate_outlined,
                      color: _bicycleGreen,
                      size: 36,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Restore Bicycle Photos',
                      style: TextStyle(
                        color: _bicycleGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
    ),
  );
}

class _MainBicyclePhoto extends StatelessWidget {
  const _MainBicyclePhoto({required this.imageAsset, required this.onRemove});

  final String imageAsset;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          imageAsset,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
        Positioned(
          left: 9,
          top: 9,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xF2F0FFF6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.bolt_rounded, color: _bicycleGreen, size: 13),
                SizedBox(width: 3),
                Text(
                  'Electric',
                  style: TextStyle(
                    color: _bicycleGreen,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 8,
          child: Material(
            color: const Color(0xFFFFF4F5),
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: onRemove,
              borderRadius: BorderRadius.circular(8),
              child: const SizedBox(
                width: 34,
                height: 34,
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFED4163),
                  size: 19,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _GalleryPhoto extends StatelessWidget {
  const _GalleryPhoto({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: LayoutBuilder(
      builder: (context, constraints) => ClipRect(
        child: OverflowBox(
          alignment: alignment,
          minWidth: constraints.maxWidth * 2,
          maxWidth: constraints.maxWidth * 2,
          minHeight: constraints.maxHeight * 2,
          maxHeight: constraints.maxHeight * 2,
          child: Image.asset(
            AppAssets.ecoCruiserDetailViews,
            width: constraints.maxWidth * 2,
            height: constraints.maxHeight * 2,
            fit: BoxFit.fill,
            filterQuality: FilterQuality.high,
          ),
        ),
      ),
    ),
  );
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFF8FFFB),
    borderRadius: BorderRadius.circular(9),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFF9BE7C8)),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_rounded, color: _bicycleGreen, size: 21),
            SizedBox(height: 3),
            Text(
              'Add\nPhoto',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _bicycleGreen,
                fontSize: 9.5,
                height: 1.05,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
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
          final compact = constraints.maxWidth < 290;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _features.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: compact ? 2 : 4,
              crossAxisSpacing: 7,
              mainAxisSpacing: 9,
              mainAxisExtent: compact ? 39 : 43,
            ),
            itemBuilder: (context, index) {
              final feature = _features[index];
              return _FeatureOption(
                feature: feature,
                selected: selected.contains(feature.label),
                onTap: () => onChanged(feature.label),
              );
            },
          );
        },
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
        padding: const EdgeInsets.symmetric(horizontal: 7),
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
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF344054),
                  fontSize: 11.5,
                  height: 1.05,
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

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 9;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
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
