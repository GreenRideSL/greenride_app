import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import 'active_ride_tracking_screen.dart';
import '../../services/greenride_api.dart';

class ReadyToRideScreen extends StatefulWidget {
  const ReadyToRideScreen({super.key, this.purpose = 'Replaced Trip'});

  final String purpose;

  @override
  State<ReadyToRideScreen> createState() => _ReadyToRideScreenState();
}

class _ReadyToRideScreenState extends State<ReadyToRideScreen> {
  bool _confirmedCarReplacement = false;
  Map<String, dynamic>? _ridePolicy;
  String get purpose => widget.purpose;

  @override
  void initState() {
    super.initState();
    _loadPolicy();
  }

  Future<void> _loadPolicy() async {
    try {
      final response = await GreenRideApi().ridePolicy();
      final data = response['data'];
      if (mounted && data is Map<String, dynamic>) {
        setState(() => _ridePolicy = data);
      }
    } on ApiException {
      // The server still calculates the final award when the ride is saved.
    }
  }

  void _changePurpose(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacementNamed(AppRoutes.startRide);
    }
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
                4,
                AppSpacing.screenHorizontal,
                24,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ReadyHeader(onBack: () => Navigator.of(context).maybePop()),
                  const SizedBox(height: 18),
                  const _ReadyHero(),
                  const SizedBox(height: 16),
                  GreenCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _InfoRow(
                          icon: Icons.track_changes_rounded,
                          label: 'Ride Purpose',
                          value: purpose,
                        ),
                        const Divider(
                          height: 1,
                          indent: 74,
                          color: AppColors.lightBorder,
                        ),
                        const _InfoRow(
                          icon: Icons.location_on_rounded,
                          label: 'GPS Status',
                          value: 'Checked when tracking starts',
                          valueColor: AppColors.secondaryGreen,
                        ),
                        const Divider(
                          height: 1,
                          indent: 74,
                          color: AppColors.lightBorder,
                        ),
                        _InfoRow(
                          icon: Icons.eco_outlined,
                          label: 'Estimated Impact',
                          value: _confirmedCarReplacement
                              ? 'Car-trip CO2 estimate after saving'
                              : 'Green Points calculated after saving',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Quick Ride Info',
                          style: AppTextStyles.sectionTitle,
                        ),
                      ),
                      Text(
                        'Updates as you ride',
                        style: TextStyle(
                          color: AppColors.primaryGreen,
                          fontSize: 11,
                        ),
                      ),
                      SizedBox(width: 5),
                      Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primaryGreen,
                        size: 16,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Expanded(
                        child: _QuickMetric(
                          icon: Icons.route_rounded,
                          label: 'Distance',
                          value: '0.0 km',
                        ),
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: _QuickMetric(
                          icon: Icons.schedule_rounded,
                          label: 'Time',
                          value: '00:00',
                        ),
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: _QuickMetric(
                          icon: Icons.speed_rounded,
                          label: 'Avg Speed',
                          value: '0.0 km/h',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F8F3),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.mutedGreen),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _SafetyIcon(),
                        SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Stay safe and enjoy your ride.',
                                style: TextStyle(
                                  color: AppColors.darkText,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Follow local traffic rules and be mindful of others on the road.',
                                style: TextStyle(
                                  color: AppColors.greyText,
                                  fontSize: 12,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton(
                    onPressed: () => _changePurpose(context),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primaryGreen,
                    ),
                    child: const Text(
                      'Change Purpose',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (purpose == 'Replaced Trip')
                    CheckboxListTile(
                      value: _confirmedCarReplacement,
                      onChanged: (value) => setState(
                        () => _confirmedCarReplacement = value ?? false,
                      ),
                      title: const Text('This ride replaces a car trip'),
                      subtitle: const Text('Use a car-based CO2 estimate'),
                      contentPadding: EdgeInsets.zero,
                      activeColor: AppColors.primaryGreen,
                    ),
                  PrimaryGreenButton(
                    label: 'Start Tracking',
                    leadingIcon: Icons.play_arrow_rounded,
                    trailingIcon: null,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ActiveRideTrackingScreen(
                          purpose: purpose,
                          replacedTransport: _confirmedCarReplacement
                              ? 'car'
                              : null,
                          ridePolicy: _ridePolicy,
                        ),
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

class _ReadyHeader extends StatelessWidget {
  const _ReadyHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 64,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.darkText,
              size: 23,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 46),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Ready to Ride',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.screenTitle,
              ),
              SizedBox(height: 4),
              Text(
                'Everything is set for your next green journey.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReadyHero extends StatelessWidget {
  const _ReadyHero();

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 2022 / 778,
    child: Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        AppAssets.readyToRideTop,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        semanticLabel:
            'A cleaner tomorrow. Every ride makes a difference. GreenRide.',
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor = AppColors.darkText,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
    child: Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.secondaryGreen, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: 14,
                  height: 1.25,
                  fontWeight: value == 'Ready'
                      ? FontWeight.w700
                      : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF98A2B3),
          size: 21,
        ),
      ],
    ),
  );
}

class _QuickMetric extends StatelessWidget {
  const _QuickMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
    decoration: BoxDecoration(
      color: AppColors.softGrey,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.secondaryGreen, size: 18),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.darkText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SafetyIcon extends StatelessWidget {
  const _SafetyIcon();

  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      color: AppColors.secondaryGreen.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Icon(
      Icons.verified_user_rounded,
      color: AppColors.secondaryGreen,
      size: 28,
    ),
  );
}
