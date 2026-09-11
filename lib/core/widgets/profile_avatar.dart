import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    this.size = 64,
    this.editable = false,
    this.showOnline = false,
    this.onTap,
  });

  final double size;
  final bool editable;
  final bool showOnline;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
          child: ClipOval(
            child: Image.asset(
              AppAssets.profileAlex,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.15),
            ),
          ),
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
