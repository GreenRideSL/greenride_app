import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../navigation/app_routes.dart';

void handleAppBottomNavTap(
  BuildContext context, {
  required int tappedIndex,
  required int currentIndex,
  VoidCallback? onHome,
  VoidCallback? onMore,
}) {
  if (tappedIndex == currentIndex) {
    if (tappedIndex == 0) onHome?.call();
    if (tappedIndex == 4) onMore?.call();
    return;
  }
  switch (tappedIndex) {
    case 0:
      if (onHome != null) {
        onHome();
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      return;
    case 1:
      Navigator.of(context).pushNamed(AppRoutes.rideHistory);
      return;
    case 2:
      Navigator.of(context).pushNamed(AppRoutes.startRide);
      return;
    case 3:
      Navigator.of(context).pushNamed(AppRoutes.goals);
      return;
    case 4:
      onMore?.call();
      return;
  }
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const _items = <(IconData, String)>[
    (Icons.home_outlined, 'Home'),
    (Icons.pedal_bike_rounded, 'Rides'),
    (Icons.route_rounded, 'Start'),
    (Icons.favorite_border_rounded, 'Goals'),
    (Icons.more_horiz_rounded, 'More'),
  ];

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: AppColors.white,
      border: Border(top: BorderSide(color: Color(0xFFF0F2F1))),
      boxShadow: [
        BoxShadow(
          color: Color(0x0D101828),
          blurRadius: 14,
          offset: Offset(0, -4),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height:
            56 +
            (MediaQuery.textScalerOf(context).scale(11.5) - 11.5).clamp(
                  0.0,
                  double.infinity,
                ) *
                1.5,
        child: Row(
          children: [
            for (var index = 0; index < _items.length; index++)
              Expanded(
                child: _NavItem(
                  index: index,
                  selected: currentIndex == index,
                  onTap: onTap,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.index,
    required this.selected,
    required this.onTap,
  });

  final int index;
  final bool selected;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final item = AppBottomNav._items[index];
    if (index == 2) {
      return Semantics(
        selected: selected,
        button: true,
        label: 'Start a ride',
        child: InkResponse(
          onTap: () => onTap(index),
          radius: 38,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: -19,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 4),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x2E006B2E),
                        blurRadius: 16,
                        offset: Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Center(child: _StartGlyph()),
                ),
              ),
              const Positioned(
                top: 38,
                child: Text(
                  'Start',
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Semantics(
      selected: selected,
      button: true,
      child: InkResponse(
        onTap: () => onTap(index),
        radius: 32,
        child: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                item.$1,
                color: selected
                    ? AppColors.primaryGreen
                    : const Color(0xFF98A2B3),
                size: 22,
              ),
              const SizedBox(height: 3),
              Text(
                item.$2,
                maxLines: 1,
                style: TextStyle(
                  color: selected
                      ? AppColors.primaryGreen
                      : const Color(0xFF98A2B3),
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartGlyph extends StatelessWidget {
  const _StartGlyph();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 25,
    height: 25,
    child: CustomPaint(painter: _StartGlyphPainter()),
  );
}

class _StartGlyphPainter extends CustomPainter {
  const _StartGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final center = Offset(size.width / 2, size.height * .52);
    final points = [
      Offset(size.width / 2, size.height * .13),
      Offset(size.width * .18, size.height * .79),
      Offset(size.width * .82, size.height * .79),
    ];
    for (final point in points) {
      canvas.drawLine(center, point, paint);
      canvas.drawCircle(point, 3.1, paint);
    }
    canvas.drawCircle(center, 2.2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
