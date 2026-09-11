import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/settings_list_tile.dart';
import '../goals/goals_placeholder_screen.dart';
import '../more/more_options_sheet.dart';
import '../rides/start_ride_screen.dart';
import 'personalization_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.onLogout});

  final Future<void> Function()? onLogout;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      case 1:
      case 2:
        _open(context, const StartRideScreen());
        return;
      case 3:
        _open(context, GoalsPlaceholderScreen(onLogout: onLogout));
        return;
      case 4:
        MoreOptionsSheet.show(context);
        return;
    }
  }

  void _comingSoon(BuildContext context, String title) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$title is coming soon.')));
  }

  Future<void> _logout(BuildContext context) async {
    final logout = onLogout;
    if (logout == null) {
      _comingSoon(context, 'Logout');
      return;
    }
    await logout();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 0,
        onTap: (index) => _onNavTap(context, index),
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                8,
                AppSpacing.screenHorizontal,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 56,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            tooltip: 'Back',
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 23,
                            ),
                          ),
                        ),
                        const Text(
                          'Settings',
                          style: AppTextStyles.screenTitle,
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            onPressed: () =>
                                _comingSoon(context, 'More settings'),
                            tooltip: 'More settings',
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: AppColors.primaryGreen,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),
                  Center(
                    child: ProfileAvatar(
                      size: 146,
                      editable: true,
                      onTap: () => _open(
                        context,
                        PersonalizationScreen(onLogout: onLogout),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Alex Green',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 31,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Cyclist Extraordinaire',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.greyText, fontSize: 18),
                  ),
                  const SizedBox(height: 22),
                  Center(
                    child: OutlinedButton(
                      onPressed: () => _open(
                        context,
                        PersonalizationScreen(onLogout: onLogout),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(
                          color: AppColors.primaryGreen,
                          width: 2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      child: const Text(
                        'Edit Profile',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 46),
                  GreenCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    child: Column(
                      children: [
                        SettingsListTile(
                          icon: Icons.person_outline_rounded,
                          title: 'Personal Info',
                          subtitle: 'alex.green@example.com',
                          onTap: () => _open(
                            context,
                            PersonalizationScreen(onLogout: onLogout),
                          ),
                        ),
                        SettingsListTile(
                          icon: Icons.notifications_none_rounded,
                          title: 'Notifications',
                          subtitle: 'Push, Email',
                          onTap: () => _comingSoon(context, 'Notifications'),
                        ),
                        SettingsListTile(
                          icon: Icons.lock_outline_rounded,
                          title: 'Security',
                          subtitle: 'Password, Biometrics',
                          onTap: () => _comingSoon(context, 'Security'),
                        ),
                        SettingsListTile(
                          icon: Icons.eco_outlined,
                          title: 'Sustainability Goals',
                          subtitle: 'Manage targets',
                          onTap: () => _open(
                            context,
                            GoalsPlaceholderScreen(onLogout: onLogout),
                          ),
                        ),
                        SettingsListTile(
                          icon: Icons.help_outline_rounded,
                          title: 'Help & Support',
                          showDivider: false,
                          onTap: () => _comingSoon(context, 'Help & Support'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  FilledButton.icon(
                    onPressed: () => _logout(context),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFFFDAD8),
                      foregroundColor: const Color(0xFF9E0712),
                      minimumSize: const Size.fromHeight(58),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text(
                      'Logout',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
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
