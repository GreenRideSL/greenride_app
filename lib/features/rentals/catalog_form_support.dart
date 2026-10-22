import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../services/app_data_store.dart';
import '../user/photo_crop_screen.dart';

void invalidateRentalCatalog() {
  AppDataStore.instance.rentalBikesData = null;
  AppDataStore.instance.rentalShopsData = null;
  AppDataStore.instance.myShopData = null;
}

Map<String, dynamic> dailyShopHours(String open, String close) => {
  for (final day in const [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ])
    day: [
      {'open': open.trim(), 'close': close.trim()},
    ],
};

TimeOfDay parseCatalogTime(String value, TimeOfDay fallback) {
  final parts = value.split(':');
  if (parts.length != 2) return fallback;
  final hour = int.tryParse(parts[0]), minute = int.tryParse(parts[1]);
  return hour == null ||
          minute == null ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59
      ? fallback
      : TimeOfDay(hour: hour, minute: minute);
}

String catalogTime(TimeOfDay value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

Future<Uint8List?> pickCatalogPhoto(BuildContext context) async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1600,
    maxHeight: 1600,
    imageQuality: 85,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  if (await file.length() > 5 * 1024 * 1024) {
    throw const FormatException('Choose a smaller photo.');
  }
  final bytes = await file.readAsBytes();
  if (!context.mounted) return null;
  return Navigator.of(context).push<Uint8List>(
    MaterialPageRoute<Uint8List>(
      builder: (_) => PhotoCropScreen(bytes: bytes, landscape: true),
    ),
  );
}

Future<String?> customCatalogValue(BuildContext context, String title) async {
  final input = TextEditingController();
  final value = await showDialog<String>(
    context: context,
    builder: (context) => AppPopup(
      child: AlertDialog(
        title: Text(title),
        content: TextField(controller: input, autofocus: true, maxLength: 100),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, input.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    ),
  );
  // The dialog's field can remain mounted during its closing animation.
  Future<void>.delayed(const Duration(milliseconds: 300), input.dispose);
  return value == null || value.isEmpty ? null : value;
}

Future<bool> confirmCatalogRemoval(
  BuildContext context,
  String name, {
  bool wholeShop = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: Text(wholeShop ? 'Delete Shop?' : 'Delete bicycle?'),
          content: Text(
            wholeShop
                ? 'Delete $name from rentals? Existing reservations will be kept.'
                : 'Delete $name from rentals?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        ),
      ),
    ) ??
    false;

Widget catalogImage({
  String? url,
  Uint8List? bytes,
  BoxFit fit = BoxFit.cover,
}) {
  final placeholder = Container(
    color: AppColors.lightGreen,
    alignment: Alignment.center,
    child: const Icon(
      Icons.image_outlined,
      color: AppColors.primaryGreen,
      size: 32,
    ),
  );
  if (bytes != null) return Image.memory(bytes, fit: fit);
  if (url == null || url.isEmpty) return placeholder;
  return Image.network(
    url,
    fit: fit,
    loadingBuilder: (context, child, loading) => loading == null
        ? child
        : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
    errorBuilder: (context, error, stackTrace) => placeholder,
  );
}

class CatalogPhotos extends StatelessWidget {
  const CatalogPhotos({
    super.key,
    required this.urls,
    required this.photos,
    required this.onAdd,
    required this.onRemove,
    this.maximum = 5,
  });
  final List<String> urls;
  final List<Uint8List> photos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    final count = urls.length + photos.length;
    Widget photo(int index) => Stack(
      fit: StackFit.expand,
      children: [
        catalogImage(
          url: index < urls.length ? urls[index] : null,
          bytes: index >= urls.length ? photos[index - urls.length] : null,
        ),
        Positioned(
          top: 4,
          right: 4,
          child: InkWell(
            onTap: () => onRemove(index),
            child: const CircleAvatar(
              radius: 13,
              backgroundColor: Colors.white,
              child: Icon(Icons.close, size: 16, color: AppColors.greyText),
            ),
          ),
        ),
      ],
    );
    return Column(
      children: [
        Container(
          height: 180,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.lightBorder),
          ),
          child: count == 0
              ? InkWell(
                  onTap: onAdd,
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_photo_alternate_outlined,
                        color: AppColors.primaryGreen,
                        size: 32,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Add photo',
                        style: TextStyle(color: AppColors.primaryGreen),
                      ),
                    ],
                  ),
                )
              : photo(0),
        ),
        if (maximum > 1) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 1; i < count; i++) ...[
                SizedBox(
                  height: 55,
                  width: 55,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: photo(i),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (count < maximum)
                InkWell(
                  onTap: onAdd,
                  child: Container(
                    height: 55,
                    width: 55,
                    decoration: BoxDecoration(
                      color: AppColors.lightGreen,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.add, color: AppColors.primaryGreen),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
