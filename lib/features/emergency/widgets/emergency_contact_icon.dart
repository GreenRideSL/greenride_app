import 'package:flutter/material.dart';

/// The emergency-service glyph displayed inside an [EmergencyContactIcon].
enum EmergencyContactIconType {
  ambulance,
  police,
  fireAndRescue,
  hospital,
  pediatricHospital,
  teachingHospital,
}

/// A consistently sized, circular icon used by emergency contact cards.
///
/// The built-in glyphs are custom vectors so that they retain the same visual
/// weight and outline style. [icon] can be supplied when another contact needs
/// to use an icon-font glyph while preserving the same container treatment.
class EmergencyContactIcon extends StatelessWidget {
  const EmergencyContactIcon({
    super.key,
    required this.type,
    required this.backgroundColor,
    this.icon,
    this.semanticLabel,
    this.size = 58,
  });

  final EmergencyContactIconType type;
  final Color backgroundColor;
  final IconData? icon;
  final String? semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final glyphSize = size * 0.52;

    return Semantics(
      image: true,
      label: semanticLabel ?? _defaultSemanticLabel,
      child: SizedBox.square(
        dimension: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: backgroundColor,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: SizedBox.square(
              dimension: glyphSize,
              child: icon == null
                  ? CustomPaint(
                      painter: _EmergencyGlyphPainter(
                        type: type,
                        backgroundColor: backgroundColor,
                      ),
                    )
                  : Icon(icon, color: Colors.white, size: glyphSize),
            ),
          ),
        ),
      ),
    );
  }

  String get _defaultSemanticLabel => switch (type) {
    EmergencyContactIconType.ambulance => 'Ambulance',
    EmergencyContactIconType.police => 'Police emergency',
    EmergencyContactIconType.fireAndRescue => 'Fire and rescue',
    EmergencyContactIconType.hospital => 'Hospital',
    EmergencyContactIconType.pediatricHospital => 'Children\'s hospital',
    EmergencyContactIconType.teachingHospital => 'Teaching hospital',
  };
}

class _EmergencyGlyphPainter extends CustomPainter {
  const _EmergencyGlyphPainter({
    required this.type,
    required this.backgroundColor,
  });

  final EmergencyContactIconType type;
  final Color backgroundColor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);

    switch (type) {
      case EmergencyContactIconType.ambulance:
        _paintAmbulance(canvas);
      case EmergencyContactIconType.police:
        _paintPolice(canvas);
      case EmergencyContactIconType.fireAndRescue:
        _paintFire(canvas);
      case EmergencyContactIconType.hospital:
        _paintHospital(canvas);
      case EmergencyContactIconType.pediatricHospital:
        _paintPediatricHospital(canvas);
      case EmergencyContactIconType.teachingHospital:
        _paintTeachingHospital(canvas);
    }

    canvas.restore();
  }

  Paint get _fill => Paint()
    ..color = Colors.white
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  Paint get _stroke => Paint()
    ..color = Colors.white
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.55
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void _paintAmbulance(Canvas canvas) {
    final body = Path()
      ..moveTo(5.5, 9.5)
      ..lineTo(18.5, 9.5)
      ..quadraticBezierTo(20.7, 9.5, 20.7, 11.7)
      ..lineTo(20.7, 13.1)
      ..lineTo(24.5, 13.1)
      ..quadraticBezierTo(26.1, 13.1, 27.1, 14.4)
      ..lineTo(29.5, 18.2)
      ..quadraticBezierTo(30, 18.9, 30, 20)
      ..lineTo(30, 23.4)
      ..lineTo(27.2, 23.4)
      ..quadraticBezierTo(26.5, 20.2, 23.2, 20.2)
      ..quadraticBezierTo(19.9, 20.2, 19.2, 23.4)
      ..lineTo(13.1, 23.4)
      ..quadraticBezierTo(12.4, 20.2, 9.1, 20.2)
      ..quadraticBezierTo(5.8, 20.2, 5.1, 23.4)
      ..lineTo(4.8, 23.4)
      ..quadraticBezierTo(2, 23.4, 2, 20.6)
      ..lineTo(2, 13)
      ..quadraticBezierTo(2, 9.5, 5.5, 9.5)
      ..close();
    canvas.drawPath(body, _fill);

    final cutout = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(22, 15.2, 26.2, 18.8),
        const Radius.circular(0.7),
      ),
      cutout,
    );

    canvas.drawRect(const Rect.fromLTRB(9, 12.2, 12.2, 19.4), cutout);
    canvas.drawRect(const Rect.fromLTRB(7, 14.2, 14.2, 17.4), cutout);

    for (final center in const [Offset(9.1, 23.4), Offset(23.2, 23.4)]) {
      canvas.drawCircle(center, 3.2, _fill);
      canvas.drawCircle(center, 1.45, cutout);
    }

    final lightPaint = _stroke..strokeWidth = 1.7;
    canvas.drawLine(const Offset(9.4, 6.8), const Offset(8.4, 5.2), lightPaint);
    canvas.drawLine(const Offset(15.8, 6), const Offset(15.8, 4), lightPaint);
    canvas.drawLine(const Offset(22.1, 6.8), const Offset(23.1, 5.2), lightPaint);
  }

  void _paintPolice(Canvas canvas) {
    final cap = Path()
      ..moveTo(7.3, 10.3)
      ..quadraticBezierTo(9.7, 5.9, 16, 5.9)
      ..quadraticBezierTo(22.3, 5.9, 24.7, 10.3)
      ..quadraticBezierTo(20.3, 9.4, 16, 9.4)
      ..quadraticBezierTo(11.7, 9.4, 7.3, 10.3)
      ..close();
    canvas.drawPath(cap, _fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(6.2, 10.7, 25.8, 13.1),
        const Radius.circular(1.2),
      ),
      _fill,
    );

    final head = Path()
      ..moveTo(11.5, 14.1)
      ..quadraticBezierTo(16, 15.1, 20.5, 14.1)
      ..lineTo(20.2, 17.9)
      ..quadraticBezierTo(19.8, 22, 16, 22.5)
      ..quadraticBezierTo(12.2, 22, 11.8, 17.9)
      ..close();
    canvas.drawPath(head, _fill);

    final uniform = Path()
      ..moveTo(11.3, 22)
      ..quadraticBezierTo(13.4, 24, 16, 24)
      ..quadraticBezierTo(18.6, 24, 20.7, 22)
      ..quadraticBezierTo(24.8, 23.8, 27, 28.8)
      ..lineTo(5, 28.8)
      ..quadraticBezierTo(7.2, 23.8, 11.3, 22)
      ..close();
    canvas.drawPath(uniform, _fill);
  }

  void _paintFire(Canvas canvas) {
    final flame = Path()
      ..moveTo(16, 3)
      ..quadraticBezierTo(14.7, 7.5, 17.2, 11.1)
      ..quadraticBezierTo(19.3, 14.1, 18.6, 17.2)
      ..quadraticBezierTo(18.2, 19.1, 16.6, 20.2)
      ..quadraticBezierTo(12.2, 18.5, 11.1, 14.2)
      ..quadraticBezierTo(7, 17.4, 7, 21.1)
      ..quadraticBezierTo(7, 28.7, 16, 29)
      ..quadraticBezierTo(25, 28.7, 25, 20.4)
      ..quadraticBezierTo(25, 14.1, 20.7, 10.7)
      ..quadraticBezierTo(17.4, 8, 16, 3)
      ..close();
    canvas.drawPath(flame, _stroke);
  }

  void _paintHospital(Canvas canvas) {
    final building = Path()
      ..moveTo(8.5, 27.2)
      ..lineTo(8.5, 7.4)
      ..quadraticBezierTo(8.5, 5.1, 10.8, 5.1)
      ..lineTo(21.2, 5.1)
      ..quadraticBezierTo(23.5, 5.1, 23.5, 7.4)
      ..lineTo(23.5, 27.2);
    canvas.drawPath(building, _stroke);
    canvas.drawLine(const Offset(4.1, 27.4), const Offset(27.9, 27.4), _stroke);

    final detailPaint = _stroke..strokeWidth = 2.7;
    canvas.drawLine(const Offset(16, 9.1), const Offset(16, 16.6), detailPaint);
    canvas.drawLine(const Offset(12.3, 12.9), const Offset(19.7, 12.9), detailPaint);
    canvas.drawPath(
      Path()
        ..moveTo(12.2, 27)
        ..lineTo(12.2, 21.2)
        ..lineTo(19.8, 21.2)
        ..lineTo(19.8, 27),
      _stroke,
    );
    canvas.drawLine(const Offset(16, 21.4), const Offset(16, 26.7), _stroke);
  }

  void _paintPediatricHospital(Canvas canvas) {
    final heart = Path()
      ..moveTo(16, 28.3)
      ..lineTo(5.4, 18.1)
      ..quadraticBezierTo(0.5, 13.2, 3.5, 8.4)
      ..quadraticBezierTo(6.7, 3.3, 12.1, 6.4)
      ..lineTo(16, 9.2)
      ..lineTo(19.9, 6.4)
      ..quadraticBezierTo(25.3, 3.3, 28.5, 8.4)
      ..quadraticBezierTo(31.5, 13.2, 26.6, 18.1)
      ..close();
    canvas.drawPath(heart, _stroke);

    final detailPaint = _stroke..strokeWidth = 2.7;
    canvas.drawLine(const Offset(16, 12.2), const Offset(16, 20.8), detailPaint);
    canvas.drawLine(const Offset(11.7, 16.5), const Offset(20.3, 16.5), detailPaint);
  }

  void _paintTeachingHospital(Canvas canvas) {
    final detailPaint = _stroke..strokeWidth = 2.6;

    final hospital = Path()
      ..moveTo(9.2, 13)
      ..lineTo(9.2, 20.3)
      ..quadraticBezierTo(9.2, 27.8, 16, 28.4)
      ..quadraticBezierTo(22.8, 27.8, 22.8, 20.3)
      ..lineTo(22.8, 13);
    canvas.drawPath(hospital, detailPaint);

    final cap = Path()
      ..moveTo(3.7, 10.2)
      ..lineTo(16, 4.1)
      ..lineTo(28.3, 10.2)
      ..lineTo(16, 16.3)
      ..close();
    canvas.drawPath(cap, detailPaint);

    canvas.drawLine(const Offset(16, 17.7), const Offset(16, 24.6), detailPaint);
    canvas.drawLine(const Offset(12.5, 21.2), const Offset(19.5, 21.2), detailPaint);
  }

  @override
  bool shouldRepaint(covariant _EmergencyGlyphPainter oldDelegate) =>
      type != oldDelegate.type || backgroundColor != oldDelegate.backgroundColor;
}
