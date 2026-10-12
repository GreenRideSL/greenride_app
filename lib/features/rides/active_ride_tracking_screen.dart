import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/route_preview_card.dart';
import '../profile/profile_screen.dart';

class ActiveRideTrackingScreen extends StatefulWidget {
  const ActiveRideTrackingScreen({super.key});

  @override
  State<ActiveRideTrackingScreen> createState() =>
      _ActiveRideTrackingScreenState();
}

class _ActiveRideTrackingScreenState extends State<ActiveRideTrackingScreen> {
  bool _paused = false;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              color: AppColors.white,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Image.asset(
                        AppAssets.greenrideWordmark,
                        width: 142,
                        height: 48,
                        fit: BoxFit.contain,
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                  ),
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
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned.fill(
                      child: RoutePreviewCard(
                        height: constraints.maxHeight,
                        showLabels: true,
                        borderRadius: 0,
                      ),
                    ),
                    Positioned(
                      top: constraints.maxHeight * .28,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26101828),
                                    blurRadius: 9,
                                  ),
                                ],
                              ),
                              child: Text(
                                _paused ? 'Paused' : 'Recording',
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: _paused
                                    ? AppColors.orange
                                    : AppColors.secondaryGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.white,
                                  width: 3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: _TrackingPanel(
                        paused: _paused,
                        onPause: () => setState(() => _paused = !_paused),
                        onStop: () =>
                            Navigator.of(context)
                                .pushNamed(AppRoutes.tripSummary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TrackingPanel extends StatelessWidget {
  const _TrackingPanel({
    required this.paused,
    required this.onPause,
    required this.onStop,
  });

  final bool paused;
  final VoidCallback onPause;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 13, 20, 24),
    decoration: const BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [
        BoxShadow(
          color: Color(0x1A101828),
          blurRadius: 24,
          offset: Offset(0, -7),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(
            color: const Color(0xFFC7D0C8),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        const SizedBox(height: 24),
        const Row(
          children: [
            Expanded(
              child: _TrackingMetric(
                label: 'DISTANCE',
                value: '4.2',
                unit: 'km',
                highlight: true,
              ),
            ),
            _MetricDivider(),
            Expanded(
              child: _TrackingMetric(label: 'DURATION', value: '12:46'),
            ),
            _MetricDivider(),
            Expanded(
              child: _TrackingMetric(
                label: 'AVG SPEED',
                value: '18.5',
                unit: 'km/h',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onPause,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFE2EF68),
                  foregroundColor: const Color(0xFF4D5800),
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                ),
                icon: Icon(
                  paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                ),
                label: Text(
                  paused ? 'Resume' : 'Pause',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: FilledButton.icon(
                onPressed: onStop,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC8171D),
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.stop_rounded),
                label: const Text(
                  'Stop',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.lightGreen,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 18),
              SizedBox(width: 7),
              Text(
                '0.8 kg CO₂ saved',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _TrackingMetric extends StatelessWidget {
  const _TrackingMetric({
    required this.label,
    required this.value,
    this.unit,
    this.highlight = false,
  });

  final String label;
  final String value;
  final String? unit;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        maxLines: 1,
        style: const TextStyle(
          color: AppColors.greyText,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: .5,
        ),
      ),
      const SizedBox(height: 8),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: value,
                style: TextStyle(
                  color: highlight
                      ? AppColors.primaryGreen
                      : AppColors.darkText,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (unit != null)
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 62,
    child: VerticalDivider(color: AppColors.lightBorder),
  );
}
