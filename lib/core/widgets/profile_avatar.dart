import 'package:flutter/material.dart';

import 'package:flutter/services.dart' show Uint8List;

import '../../services/app_data_store.dart';
import '../constants/app_colors.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.size = 64,
    this.editable = false,
    this.showOnline = false,
    this.onTap,
    this.name,
    this.imageUrl,
    this.bytes,
  });

  final double size;
  final bool editable;
  final bool showOnline;
  final VoidCallback? onTap;
  final String? name;
  final String? imageUrl;
  final Uint8List? bytes;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: AppDataStore.instance.profileListenable,
        builder: (context, profile, _) => _buildAvatar(context, profile),
      );

  Widget _buildAvatar(BuildContext context, Map<String, dynamic>? profile) {
    final userName = (name ?? profile?['name'] as String? ?? '').trim();
    final url = (imageUrl ?? profile?['avatar_url'] as String?)?.trim();
    const colors = [
      AppColors.primaryGreen,
      Color(0xFF2F6690),
      Color(0xFF725AC1),
      Color(0xFFA85B1B),
      Color(0xFF007E78),
      Color(0xFF9E425C),
    ];
    final seed = userName.runes.fold(
      0,
      (hash, rune) => (hash * 31 + rune) & 0x7fffffff,
    );
    final fallback = ColoredBox(
      color: colors[seed % colors.length],
      child: Center(
        child: Text(
          userName.isEmpty ? '?' : userName.characters.first.toUpperCase(),
          style: TextStyle(
            color: AppColors.white,
            fontSize: size * .38,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
    final Widget photo;
    if (bytes != null) {
      photo = Image.memory(
        bytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, error, stackTrace) => fallback,
      );
    } else if (url != null && url.isNotEmpty) {
      photo = Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, progress) =>
            progress == null ? child : fallback,
        errorBuilder: (_, error, stackTrace) => fallback,
      );
    } else {
      photo = fallback;
    }
    final avatar = Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: editable || showOnline
                  ? AppColors.secondaryGreen
                  : AppColors.white,
              width: 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A101828),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(child: photo),
        ),
        if (editable)
          Positioned(
            right: -2,
            bottom: 2,
            child: Container(
              width: size * .3,
              height: size * .3,
              decoration: BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 3),
                boxShadow: const [
                  BoxShadow(color: Color(0x24101828), blurRadius: 6),
                ],
              ),
              child: Icon(
                Icons.edit_rounded,
                color: AppColors.white,
                size: size * .15,
              ),
            ),
          ),
        if (showOnline)
          Positioned(
            right: 0,
            bottom: 2,
            child: Container(
              width: size * .22,
              height: size * .22,
              decoration: BoxDecoration(
                color: AppColors.secondaryGreen,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.white, width: 2),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      button: onTap != null,
      label: editable ? 'Edit profile photo' : 'Open profile',
      child: onTap == null
          ? avatar
          : InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: avatar,
            ),
    );
  }
}
