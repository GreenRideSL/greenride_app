import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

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
  const TripSummaryScreen({
    super.key, this.ride, this.routePoints, this.routeSegments,
  });

  final Map<String, dynamic>? ride;
  final List<LatLng>? routePoints;
  final List<List<LatLng>>? routeSegments;

  String get _durationLabel {
    final seconds = (ride?['moving_seconds'] as num?)?.toInt();
    if (seconds == null) return '--';
    final duration = Duration(seconds: seconds);
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return duration.inHours > 0
        ? '${duration.inHours}:$minutes:$remainder'
        : '$minutes:$remainder';
  }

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
                  RoutePreviewCard(
                    height: 204,
                    routeName: ride?['purpose']?.toString().replaceAll('_', ' '),
                    showLabels: false,
                    style: RoutePreviewStyle.tripSummary,
                    routePoints: routePoints ?? const [],
                    routeSegments: routeSegments,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    ride?['green_points'] is num
                        ? '+${ride!['green_points']} Green Points'
                        : 'Green Points unavailable',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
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
                          mainAxisExtent: 128,
                      children: [
                            MetricCard(
                              icon: Icons.route_rounded,
                              label: 'Distance',
                              value: ride?['distance_m'] is num
                                  ? ((ride!['distance_m'] as num) / 1000).toStringAsFixed(2)
                                  : '--',
                              unit: 'km',
                              compact: true,
                            ),
                            MetricCard(
                              icon: Icons.timer_outlined,
                              label: 'Duration',
                              value: _durationLabel,
                              unit: '',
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
                                  ? (ride!['estimated_co2_g'] as num) < 1000
                                      ? '${(ride!['estimated_co2_g'] as num).round()}'
                                      : ((ride!['estimated_co2_g'] as num) / 1000).toStringAsFixed(2)
                                  : '--',
                              unit: ride?['estimated_co2_g'] is num &&
                                      (ride!['estimated_co2_g'] as num) < 1000
                                  ? 'g' : 'kg',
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
