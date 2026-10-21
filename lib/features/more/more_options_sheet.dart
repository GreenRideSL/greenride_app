import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/app_data_store.dart';
import '../achievements/achievements_screen.dart';
import '../emergency/emergency_contacts_screen.dart';
import '../rides/ride_test_screen.dart';
import '../rentals/my_reservations_screen.dart';
import '../rentals/rental_marketplace_bikes_screen.dart';
import '../rentals/reservation_management_screen.dart';
import '../shops/my_shop_screen.dart';
import '../user/user_management_screen.dart';

class MoreOptionsSheet extends StatelessWidget {
  const MoreOptionsSheet({super.key, this.onClose});

  final VoidCallback? onClose;

  void _open(BuildContext context, Widget screen) {
    final navigator = Navigator.of(context);
    onClose?.call();
    navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  static Future<void> show(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x7A101828),
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.paddingOf(context).bottom + 82,
      ),
      child: Align(
        alignment: Alignment.bottomRight,
        child: MoreOptionsSheet(onClose: () => Navigator.of(context).pop()),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final role = AppDataStore.instance.currentRole;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 232),
      child: Material(
        color: AppColors.white,
        elevation: 16,
        shadowColor: const Color(0x40101828),
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(15, 10, 8, 7),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'More Options',
                      style: TextStyle(
                        color: AppColors.darkText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onClose ?? () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 30,
                      height: 30,
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.softGrey,
                    ),
                    icon: const Icon(Icons.close_rounded, size: 16),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.lightBorder),
            _MoreItem(
              icon: Icons.pedal_bike_rounded,
              label: 'Bike Rentals',
              onTap: () => _open(context, const RentalMarketplaceBikesScreen()),
              iconColor: AppColors.secondaryGreen,
              iconBackground: AppColors.lightGreen,
              badge: _Badge(label: '32', color: Color(0xFFD9F5E5)),
            ),
            _MoreItem(
              icon: Icons.calendar_month_outlined,
              label: 'My Reservations',
              onTap: () => _open(context, const MyReservationsScreen()),
              iconColor: Color(0xFF3974D8),
              iconBackground: Color(0xFFEDF4FF),
              badge: AppDataStore.instance.reservationCounts?['upcoming'] is num
                  ? _Badge(
                      label:
                          '${AppDataStore.instance.reservationCounts!['upcoming']}',
                      color: const Color(0xFFE7F0FF),
                    )
                  : null,
            ),
            if (role.canManageUsers)
              _MoreItem(
                icon: Icons.manage_accounts_outlined,
                label: 'User Management',
                onTap: () => _open(context, const UserManagementScreen()),
                iconColor: Color(0xFF7A5AF8),
                iconBackground: Color(0xFFF1EEFF),
              ),
            if (role.canManageShop)
              _MoreItem(
                icon: Icons.storefront_outlined,
                label: 'My Shop',
                onTap: () => _open(context, const MyShopScreen()),
                iconColor: Color(0xFF008A73),
                iconBackground: Color(0xFFE8F7F3),
              ),
            _MoreItem(
              icon: Icons.emoji_events_rounded,
              label: 'Achievements',
              onTap: () => _open(context, const AchievementsScreen()),
              iconColor: AppColors.orange,
              iconBackground: Color(0xFFFFF7E8),
              badge: _Badge(label: 'New', color: Color(0xFFFFEAB8)),
            ),
            if (role.canManageReservations)
              _MoreItem(
                icon: Icons.assignment_turned_in_outlined,
                label: 'Reservation Management',
                onTap: () =>
                    _open(context, const ReservationManagementScreen()),
                iconColor: AppColors.secondaryGreen,
                iconBackground: AppColors.lightGreen,
                badge:
                    AppDataStore.instance.managedReservationCounts?['pending']
                        is num
                    ? _Badge(
                        label:
                            '${AppDataStore.instance.managedReservationCounts!['pending']}',
                        color: Color.fromARGB(255, 196, 238, 210),
                      )
                    : null,
              ),
            if (role.canManageUsers)
              _MoreItem(
                icon: Icons.bug_report_outlined,
                label: 'Test',
                onTap: () => _open(context, const RideTestScreen()),
                iconColor: AppColors.greyText,
                iconBackground: AppColors.softGrey,
              ),
            _MoreItem(
              icon: Icons.phone_in_talk_outlined,
              label: 'Emergency Contacts',
              onTap: () => _open(context, const EmergencyContactsScreen()),
              iconColor: AppColors.red,
              iconBackground: Color(0xFFFFEEEE),
              labelColor: AppColors.red,
              showDivider: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreItem extends StatelessWidget {
  const _MoreItem({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBackground,
    this.onTap,
    this.labelColor = AppColors.darkText,
    this.badge,
    //this.showDot = false,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBackground;
  final VoidCallback? onTap;
  final Color labelColor;
  final Widget? badge;
  //final bool showDot;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InkWell(
        onTap:
            onTap ??
            () => ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('$label is coming soon.'))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: labelColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ?badge,
              /*  if (showDot)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.secondaryGreen,
                    shape: BoxShape.circle,
                  ),
                ),*/
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF98A2B3),
                size: 18,
              ),
            ],
          ),
        ),
      ),
      if (showDivider)
        const Divider(
          height: 1,
          indent: 54,
          endIndent: 12,
          color: AppColors.lightBorder,
        ),
    ],
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.primaryGreen,
        fontSize: 9,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
