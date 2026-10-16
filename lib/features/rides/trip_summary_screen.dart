import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/metric_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/route_preview_card.dart';
import '../profile/profile_screen.dart';
import 'ride_details_screen.dart';

class TripSummaryScreen extends StatelessWidget {
  const TripSummaryScreen({super.key, this.ride});

  final Map<String, dynamic>? ride;

  void _share(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Journey sharing is coming soon.')),
      );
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                12,
                AppSpacing.screenHorizontal,
                26,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Image.asset(
                            AppAssets.greenrideWordmark,
                            width: 132,
                            height: 48,
                            fit: BoxFit.contain,
                            alignment: Alignment.centerLeft,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      ProfileAvatar(
                        size: 48,
                        showOnline: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ProfileScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    'Trip Completed!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Great job! Here's a summary of your ride.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.greyText,
                      fontSize: 17,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const RoutePreviewCard(
                    height: 204,
                    routeName: 'Downtown Loop',
                    showLabels: false,
                    style: RoutePreviewStyle.tripSummary,
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.25,
                      children: [
                            MetricCard(
                              icon: Icons.route_rounded,
                              label: 'Distance',
                              value: ride?['distance_m'] is num
                                  ? ((ride!['distance_m'] as num) / 1000).toStringAsFixed(1)
                                  : '4.2',
                              unit: 'km',
                              compact: true,
                            ),
                            MetricCard(
                              icon: Icons.timer_outlined,
                              label: 'Duration',
                              value: ride?['duration_seconds'] is num
                                  ? '${(ride!['duration_seconds'] as num) ~/ 60}'
                                  : '12',
                              unit: 'min',
                              compact: true,
                            ),
                            MetricCard(
                              icon: Icons.speed_rounded,
                              label: 'Avg Speed',
                              value: ride?['average_speed_kmh']?.toString() ?? '—',
                              unit: 'km/h',
                              compact: true,
                            ),
                            MetricCard(
                              icon: Icons.eco_rounded,
                              label: 'CO₂ Saved',
                              value: ride?['estimated_co2_g'] is num
                                  ? ((ride!['estimated_co2_g'] as num) / 1000).toStringAsFixed(1)
                                  : '—',
                              unit: 'kg',
                              highlight: true,
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  PrimaryGreenButton(
                    label: 'Finish & Save',
                    leadingIcon: Icons.check_circle_outline_rounded,
                    trailingIcon: null,
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => RideDetailsScreen(
                          rideId: (ride?['id'] as num?)?.toInt(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: () => _share(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                      side: const BorderSide(
                        color: AppColors.primaryGreen,
                        width: 1.5,
                      ),
                      minimumSize: const Size.fromHeight(52),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.share_outlined),
                    label: const Text(
                      'Share Journey',
                      style: TextStyle(
                        fontSize: 16,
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
