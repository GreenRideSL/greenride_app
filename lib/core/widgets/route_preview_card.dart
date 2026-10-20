import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../constants/app_colors.dart';
import 'live_route_map.dart';

enum RoutePreviewStyle { standard, tripSummary, rideDetails }

class RoutePreviewCard extends StatelessWidget {
  const RoutePreviewCard({
    super.key,
    this.height = 190,
    this.routeName,
    this.badge,
    this.showLabels = true,
    this.borderRadius = 20,
    this.style = RoutePreviewStyle.standard,
    this.routeVariant = 0,
    this.routePoints,
    this.routeSegments,
  });

  final double height;
  final String? routeName;
  final String? badge;
  final bool showLabels;
  final double borderRadius;
  final RoutePreviewStyle style;
  final int routeVariant;
  final List<LatLng>? routePoints;
  final List<List<LatLng>>? routeSegments;

  bool get _hasRealRoute => routeSegments != null || routePoints != null;
  LatLng? get _lastPoint {
    final points = (routeSegments ?? [routePoints ?? const <LatLng>[]])
        .expand((segment) => segment);
    return points.isEmpty ? null : points.last;
  }

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE6F1E9),
      borderRadius: BorderRadius.circular(borderRadius),
      border: Border.all(color: AppColors.lightBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A101828),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        Positioned.fill(
          child: _hasRealRoute
              ? LiveRouteMap(
                  routePoints: routePoints ?? const [],
                  routeSegments: routeSegments,
                  currentPoint: _lastPoint,
                  followCurrentLocation: false,
                  borderRadius: borderRadius,
                  markerSize: 24,
                  markerIconSize: 12,
                )
              : CustomPaint(
                  painter: switch (style) {
                    RoutePreviewStyle.standard => _RouteMapPainter(routeVariant),
                    RoutePreviewStyle.tripSummary => const _TripSummaryMapPainter(),
                    RoutePreviewStyle.rideDetails => const _RideDetailsMapPainter(),
                  },
                ),
        ),
        if (!_hasRealRoute && showLabels && style == RoutePreviewStyle.standard) ...[
          const Positioned(
            left: 20,
            bottom: 33,
            child: Text(
              'Colombo 03',
              style: TextStyle(color: AppColors.greyText, fontSize: 10),
            ),
          ),
          const Positioned(
            right: 24,
            top: 22,
            child: Text(
              'Colombo 02',
              style: TextStyle(color: AppColors.greyText, fontSize: 10),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 76,
            child: Text(
              'Beira Lake',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF39749B), fontSize: 10),
            ),
          ),
        ],
        if (!_hasRealRoute && showLabels && style == RoutePreviewStyle.rideDetails) ...[
          const Positioned(
            left: 14,
            top: 63,
            child: Text(
              'Galle Face\nGreen',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.primaryGreen,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Positioned(
            left: 102,
            bottom: 20,
            child: Text(
              'Colombo 03',
              style: TextStyle(
                color: Color(0xFF344054),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Positioned(
            right: 57,
            top: 29,
            child: Text(
              'Colombo 02',
              style: TextStyle(
                color: Color(0xFF344054),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            top: 74,
            child: Text(
              'Beira Lake',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF1670A5),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
        if (routeName != null)
          Positioned(
            left: 14,
            bottom: 14,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 230),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: .94),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Route',
                    style: TextStyle(color: AppColors.greyText, fontSize: 11),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    routeName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (badge != null)
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x14101828), blurRadius: 8),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pedal_bike_rounded,
                    color: AppColors.primaryGreen,
                    size: 17,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    badge!,
                    style: const TextStyle(
                      color: AppColors.primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (style == RoutePreviewStyle.tripSummary)
          Positioned(
            right: 14,
            bottom: 13,
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.primaryGreen,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x2B101828), blurRadius: 10),
                ],
              ),
              child: const Icon(
                Icons.map_outlined,
                color: AppColors.white,
                size: 25,
              ),
            ),
          ),
      ],
    ),
  );
}

class _TripSummaryMapPainter extends CustomPainter {
  const _TripSummaryMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF2F3F0),
    );

    final water = Path()
      ..moveTo(size.width * .7, size.height)
      ..cubicTo(
        size.width * .77,
        size.height * .84,
        size.width * .87,
        size.height * .8,
        size.width,
        size.height * .64,
      )
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(water, Paint()..color = const Color(0xFFB6DDED));

    final park = Paint()..color = const Color(0xFFB9DFAE);
    for (final rect in <Rect>[
      Rect.fromLTWH(size.width * .06, 12, size.width * .18, size.height * .2),
      Rect.fromLTWH(size.width * .36, 48, size.width * .2, size.height * .3),
      Rect.fromLTWH(size.width * .73, 5, size.width * .18, size.height * .2),
      Rect.fromLTWH(
        size.width * .61,
        size.height * .65,
        size.width * .2,
        size.height * .23,
      ),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        park,
      );
    }

    final minorRoad = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var index = 1; index < 11; index++) {
      final x = size.width * index / 11;
      canvas.drawLine(Offset(x, 0), Offset(x - 22, size.height), minorRoad);
    }
    for (var index = 1; index < 7; index++) {
      final y = size.height * index / 7;
      canvas.drawLine(Offset(0, y), Offset(size.width, y + 8), minorRoad);
    }

    final blockPaint = Paint()..color = const Color(0xFFD7D9D6);
    for (var row = 0; row < 5; row++) {
      for (var column = 0; column < 10; column++) {
        if ((row + column) % 4 == 0) continue;
        final rect = Rect.fromLTWH(
          column * size.width / 10 + 7,
          row * size.height / 6 + 9,
          size.width / 18,
          size.height / 18,
        );
        canvas.drawRect(rect, blockPaint);
      }
    }

    final route = Path()
      ..moveTo(size.width * .09, size.height * .76)
      ..lineTo(size.width * .15, size.height * .45)
      ..lineTo(size.width * .28, size.height * .48)
      ..lineTo(size.width * .39, size.height * .7)
      ..lineTo(size.width * .55, size.height * .39)
      ..lineTo(size.width * .67, size.height * .57)
      ..lineTo(size.width * .77, size.height * .31)
      ..lineTo(size.width * .91, size.height * .28);
    final routeOutline = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final routePaint = Paint()
      ..color = const Color(0xFF17815A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(route, routeOutline);
    canvas.drawPath(route, routePaint);

    _drawMapPoint(canvas, Offset(size.width * .09, size.height * .76), false);
    _drawMapPoint(canvas, Offset(size.width * .91, size.height * .28), true);
    _drawPill(canvas, const Offset(12, 14), 'START  9:00 AM');
    _drawPill(canvas, Offset(size.width - 106, 14), 'FINISH  10:45 AM');
  }

  void _drawMapPoint(Canvas canvas, Offset point, bool finish) {
    canvas.drawCircle(point, 7, Paint()..color = AppColors.white);
    canvas.drawCircle(point, 4.5, Paint()..color = AppColors.secondaryGreen);
    final flag = Paint()
      ..color = AppColors.primaryGreen
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawLine(point.translate(0, -7), point.translate(0, -22), flag);
    final flagPath = Path()
      ..moveTo(point.dx, point.dy - 22)
      ..lineTo(point.dx + (finish ? 11 : 9), point.dy - 18)
      ..lineTo(point.dx, point.dy - 14)
      ..close();
    canvas.drawPath(flagPath, Paint()..color = AppColors.primaryGreen);
  }

  void _drawPill(Canvas canvas, Offset offset, String label) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(offset.dx, offset.dy, 94, 19),
      const Radius.circular(10),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xDF006B2E));
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: AppColors.white,
          fontSize: 7,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 86);
    text.paint(
      canvas,
      Offset(offset.dx + (94 - text.width) / 2, offset.dy + 5),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RideDetailsMapPainter extends CustomPainter {
  const _RideDetailsMapPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFECEFED),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width * .18, size.height),
      Paint()..color = const Color(0xFF7EC8ED),
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * .18, 0, size.width * .11, size.height),
      Paint()..color = const Color(0xFFB6E8B1),
    );
    final lake = Path()
      ..moveTo(size.width * .43, size.height * .31)
      ..cubicTo(
        size.width * .52,
        size.height * .17,
        size.width * .63,
        size.height * .29,
        size.width * .62,
        size.height * .5,
      )
      ..cubicTo(
        size.width * .7,
        size.height * .7,
        size.width * .58,
        size.height * .86,
        size.width * .48,
        size.height * .7,
      )
      ..cubicTo(
        size.width * .4,
        size.height * .62,
        size.width * .37,
        size.height * .44,
        size.width * .43,
        size.height * .31,
      )
      ..close();
    canvas.drawPath(lake, Paint()..color = const Color(0xFF6CC1EC));

    final parks = Paint()..color = const Color(0xFFAEE4A9);
    canvas.drawRect(
      Rect.fromLTWH(size.width * .38, 0, size.width * .18, size.height * .2),
      parks,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * .72,
        size.height * .66,
        size.width * .2,
        size.height * .26,
      ),
      parks,
    );
    canvas.drawCircle(
      Offset(size.width * .53, size.height * .62),
      size.height * .14,
      parks,
    );

    final road = Paint()
      ..color = AppColors.white.withValues(alpha: .94)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    for (var index = 1; index < 10; index++) {
      final x = size.width * index / 10;
      canvas.drawLine(Offset(x, 0), Offset(x - 25, size.height), road);
    }
    for (var index = 1; index < 7; index++) {
      final y = size.height * index / 7;
      canvas.drawLine(
        Offset(size.width * .18, y),
        Offset(size.width, y - 16),
        road,
      );
    }

    final route = Path()
      ..moveTo(size.width * .18, size.height * .77)
      ..lineTo(size.width * .29, size.height * .59)
      ..lineTo(size.width * .39, size.height * .53)
      ..lineTo(size.width * .46, size.height * .59)
      ..lineTo(size.width * .58, size.height * .45)
      ..lineTo(size.width * .64, size.height * .55)
      ..lineTo(size.width * .73, size.height * .47)
      ..lineTo(size.width * .77, size.height * .28)
      ..lineTo(size.width * .89, size.height * .25);
    final outline = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final routePaint = Paint()
      ..color = const Color(0xFF006B20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(route, outline);
    canvas.drawPath(route, routePaint);
    for (final point in [
      Offset(size.width * .18, size.height * .77),
      Offset(size.width * .89, size.height * .25),
    ]) {
      canvas.drawCircle(point, 9, Paint()..color = AppColors.white);
      canvas.drawCircle(point, 5.5, Paint()..color = AppColors.primaryGreen);
    }
    final pin = Offset(size.width * .89, size.height * .18);
    canvas.drawCircle(pin, 15, Paint()..color = AppColors.white);
    canvas.drawCircle(pin, 10, Paint()..color = AppColors.primaryGreen);
    canvas.drawCircle(pin, 4, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RouteMapPainter extends CustomPainter {
  const _RouteMapPainter(this.variant);

  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFE8F2EA),
    );
    final water = variant % 3 == 1
        ? (Path()..addOval(
            Rect.fromCenter(
              center: Offset(size.width * .52, size.height * .52),
              width: size.width * .5,
              height: size.height * .58,
            ),
          ))
        : (Path()
            ..moveTo(size.width * .38, 0)
            ..cubicTo(
              size.width * .46,
              size.height * .25,
              size.width * .36,
              size.height * .52,
              size.width * .49,
              size.height,
            )
            ..lineTo(size.width * .7, size.height)
            ..cubicTo(
              size.width * .52,
              size.height * .55,
              size.width * .64,
              size.height * .24,
              size.width * .55,
              0,
            )
            ..close());
    canvas.drawPath(water, Paint()..color = const Color(0xFFA9DDF1));

    final roadPaint = Paint()
      ..color = AppColors.white.withValues(alpha: .88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (final points in <List<Offset>>[
      [Offset(0, size.height * .25), Offset(size.width, size.height * .55)],
      [Offset(0, size.height * .72), Offset(size.width, size.height * .18)],
      [Offset(size.width * .18, 0), Offset(size.width * .28, size.height)],
      [Offset(size.width * .82, 0), Offset(size.width * .7, size.height)],
    ]) {
      canvas.drawLine(points.first, points.last, roadPaint);
    }

    final parkPaint = Paint()..color = const Color(0xFFBDE8C3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * .05,
          size.height * .08,
          size.width * .23,
          size.height * .25,
        ),
        const Radius.circular(14),
      ),
      parkPaint,
    );
    canvas.drawCircle(
      Offset(size.width * .75, size.height * .7),
      size.shortestSide * .13,
      parkPaint,
    );

    late final Path route;
    late final Offset start;
    late final Offset end;
    switch (variant % 3) {
      case 1:
        start = Offset(size.width * .2, size.height * .72);
        end = Offset(size.width * .72, size.height * .2);
        route = Path()
          ..moveTo(start.dx, start.dy)
          ..cubicTo(
            size.width * .05,
            size.height * .42,
            size.width * .2,
            size.height * .13,
            size.width * .48,
            size.height * .15,
          )
          ..cubicTo(
            size.width * .82,
            size.height * .13,
            size.width * .91,
            size.height * .55,
            size.width * .72,
            size.height * .77,
          )
          ..cubicTo(
            size.width * .54,
            size.height * .96,
            size.width * .3,
            size.height * .89,
            start.dx,
            start.dy,
          )
          ..lineTo(end.dx, end.dy);
      case 2:
        start = Offset(size.width * .14, size.height * .82);
        end = Offset(size.width * .72, size.height * .16);
        route = Path()
          ..moveTo(start.dx, start.dy)
          ..cubicTo(
            size.width * .22,
            size.height * .69,
            size.width * .34,
            size.height * .78,
            size.width * .39,
            size.height * .58,
          )
          ..cubicTo(
            size.width * .43,
            size.height * .39,
            size.width * .61,
            size.height * .5,
            size.width * .58,
            size.height * .31,
          )
          ..cubicTo(
            size.width * .56,
            size.height * .19,
            size.width * .67,
            size.height * .23,
            end.dx,
            end.dy,
          );
      default:
        start = Offset(size.width * .12, size.height * .78);
        end = Offset(size.width * .86, size.height * .18);
        route = Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(size.width * .25, size.height * .63)
          ..lineTo(size.width * .39, size.height * .58)
          ..lineTo(size.width * .5, size.height * .42)
          ..lineTo(size.width * .61, size.height * .5)
          ..lineTo(size.width * .72, size.height * .27)
          ..lineTo(end.dx, end.dy);
    }
    final routePaint = Paint()
      ..color = AppColors.primaryGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(route, routePaint);
    final markerFill = Paint()..color = AppColors.secondaryGreen;
    final markerBorder = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawCircle(start, 7, markerFill);
    canvas.drawCircle(start, 7, markerBorder);
    canvas.drawCircle(end, 8, Paint()..color = AppColors.primaryGreen);
    canvas.drawCircle(end, 3, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) =>
      oldDelegate.variant != variant;
}
