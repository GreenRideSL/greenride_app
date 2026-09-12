import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';

class ReadyToRideScreen extends StatelessWidget {
  const ReadyToRideScreen({super.key, this.purpose = 'Replaced Trip'});

  final String purpose;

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
                          value: 'Ready',
                          valueColor: AppColors.secondaryGreen,
                        ),
                        const Divider(
                          height: 1,
                          indent: 74,
                          color: AppColors.lightBorder,
                        ),
                        const _InfoRow(
                          icon: Icons.eco_outlined,
                          label: 'Estimated Impact',
                          value: 'CO₂ savings will be calculated for this ride',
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
                  PrimaryGreenButton(
                    label: 'Start Tracking',
                    leadingIcon: Icons.play_arrow_rounded,
                    trailingIcon: null,
                    onPressed: () =>
                        Navigator.of(context)
                            .pushNamed(AppRoutes.activeRideTracking),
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
  Widget build(BuildContext context) => Container(
    height:
        ((MediaQuery.sizeOf(context).width -
                    (AppSpacing.screenHorizontal * 2)) /
                2.58)
            .clamp(108, 145)
            .toDouble(),
    decoration: BoxDecoration(
      color: const Color(0xFFEAF5EE),
      borderRadius: BorderRadius.circular(20),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _ReadyHeroPainter())),
        const Positioned(
          left: 18,
          top: 20,
          child: Text(
            'A cleaner\ntomorrow',
            style: TextStyle(
              color: Color(0xFF062B20),
              fontSize: 23,
              height: .98,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const Positioned(
          left: 18,
          top: 69,
          child: Text(
            'Every ride makes\na difference.',
            style: TextStyle(
              color: Color(0xFF536B73),
              fontSize: 11,
              height: 1.2,
            ),
          ),
        ),
        const Positioned(
          left: 17,
          bottom: 11,
          child: Row(
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 17),
              SizedBox(width: 5),
              Text(
                'GreenRide',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 8,
          bottom: 9,
          child: Container(
            width: 90,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(11),
              boxShadow: const [
                BoxShadow(color: Color(0x1A101828), blurRadius: 7),
              ],
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.eco_rounded,
                  color: AppColors.secondaryGreen,
                  size: 18,
                ),
                SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Greener Cities\nBrighter Tomorrows',
                    style: TextStyle(
                      color: Color(0xFF183B2B),
                      fontSize: 7.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: Image.asset(
            AppAssets.readyToRideTop,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ],
    ),
  );
}

class _ReadyHeroPainter extends CustomPainter {
  const _ReadyHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDDF3FC),
    );
    canvas.drawCircle(
      Offset(size.width * .14, size.height * .04),
      size.height * .35,
      Paint()..color = const Color(0x55FFF7BD),
    );

    final skyline = Paint()..color = const Color(0xFF91BFD0);
    for (final building in <Rect>[
      Rect.fromLTWH(size.width * .32, 48, 13, 53),
      Rect.fromLTWH(size.width * .37, 36, 17, 65),
      Rect.fromLTWH(size.width * .43, 57, 12, 44),
      Rect.fromLTWH(size.width * .48, 27, 18, 74),
      Rect.fromLTWH(size.width * .54, 49, 14, 52),
    ]) {
      canvas.drawRect(building, skyline);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .65, size.width * .6, size.height * .35),
      Paint()..color = const Color(0xFFB3DCC4),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .23,
        size.height * .65,
        size.width * .38,
        size.height * .16,
      ),
      Paint()..color = const Color(0xFF91D2E5),
    );
    final path = Path()
      ..moveTo(size.width * .13, size.height)
      ..quadraticBezierTo(
        size.width * .29,
        size.height * .78,
        size.width * .54,
        size.height * .89,
      )
      ..lineTo(size.width * .61, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFD8D7CB));

    final foliage = Paint()..color = const Color(0xFF4E9A4E);
    for (final circle in <(Offset, double)>[
      (Offset(size.width * .02, 12), 31),
      (Offset(size.width * .1, 2), 23),
      (Offset(size.width * .2, 8), 17),
      (Offset(size.width * .04, 90), 20),
      (Offset(size.width * .52, 91), 17),
    ]) {
      canvas.drawCircle(circle.$1, circle.$2, foliage);
    }

    canvas.drawRect(
      Rect.fromLTWH(size.width * .59, 0, size.width * .41, size.height),
      Paint()..color = const Color(0xEAF2F3EF),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .93, 0, size.width * .07, size.height),
      Paint()..color = const Color(0xFF83D1EC),
    );
    final mapRoad = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var index = 0; index < 5; index++) {
      final x = size.width * (.61 + index * .08);
      canvas.drawLine(Offset(x, 0), Offset(x - 15, size.height), mapRoad);
      final y = size.height * (.13 + index * .18);
      canvas.drawLine(
        Offset(size.width * .59, y),
        Offset(size.width, y + 9),
        mapRoad,
      );
    }

    final route = Paint()
      ..color = AppColors.secondaryGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final routePath = Path()
      ..moveTo(size.width * .63, size.height * .83)
      ..cubicTo(
        size.width * .68,
        size.height * .69,
        size.width * .71,
        size.height * .72,
        size.width * .74,
        size.height * .55,
      )
      ..cubicTo(
        size.width * .76,
        size.height * .4,
        size.width * .86,
        size.height * .43,
        size.width * .87,
        size.height * .18,
      );
    canvas.drawPath(
      routePath,
      Paint()
        ..color = AppColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(routePath, route);
    canvas.drawCircle(
      Offset(size.width * .63, size.height * .83),
      8,
      Paint()..color = AppColors.white,
    );
    canvas.drawCircle(
      Offset(size.width * .63, size.height * .83),
      5,
      Paint()..color = AppColors.secondaryGreen,
    );
    canvas.drawCircle(
      Offset(size.width * .87, size.height * .15),
      11,
      Paint()..color = AppColors.primaryGreen,
    );
    canvas.drawCircle(
      Offset(size.width * .87, size.height * .15),
      4,
      Paint()..color = AppColors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
