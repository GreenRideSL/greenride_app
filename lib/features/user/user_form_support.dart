import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../services/greenride_api.dart';
import 'photo_crop_screen.dart';

String userErrorMessage(ApiException error) {
  final errors = error.body['errors'];
  if (errors is Map) {
    final messages = errors.values
        .whereType<List>()
        .expand((items) => items)
        .whereType<String>();
    if (messages.isNotEmpty) return messages.join('\n');
  }
  return error.message ?? 'Unable to save changes. Please try again.';
}

Future<Uint8List?> pickUserPhoto(BuildContext context) async {
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 90,
      requestFullMetadata: false,
    );
    if (file == null) return null;
    if (await file.length() > 10 * 1024 * 1024) {
      throw const FormatException('Please select a photo smaller than 10 MB.');
    }
    final bytes = await file.readAsBytes();
    if (!context.mounted) return null;
    return await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute<Uint8List>(
        builder: (_) => PhotoCropScreen(bytes: bytes),
      ),
    );
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is FormatException
                ? error.message
                : 'Unable to open this photo. Please try another image.',
          ),
        ),
      );
    }
    return null;
  }
}

Future<bool> confirmUserRemoval(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: const Text('Remove account?'),
          content: Text('Permanently remove $name and their account data?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      ),
    ) ??
    false;

class UserPhoto extends StatelessWidget {
  const UserPhoto({super.key, this.url, this.bytes, required this.size});

  final String? url;
  final Uint8List? bytes;
  final double size;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: size,
      height: size,
      color: AppColors.lightGreen,
      child: Icon(
        Icons.person_outline_rounded,
        size: size * .55,
        color: AppColors.primaryGreen,
      ),
    );
    if (bytes != null) {
      return Image.memory(bytes!, width: size, height: size, fit: BoxFit.cover);
    }
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (_, error, stackTrace) => placeholder,
    );
  }
}
