import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Accumulates measured GPS displacement, with explicit gaps for pauses/lost GPS.
/// Time comes from a monotonic clock, independently of location update frequency.
class RideRecorder {
  RideRecorder({this.maxAccuracyM = 25, Duration Function()? elapsed}) {
    final stopwatch = Stopwatch()..start();
    _elapsed = elapsed ?? (() => stopwatch.elapsed);
  }

  final double maxAccuracyM;
  late final Duration Function() _elapsed;
  final List<List<LatLng>> _segments = [];
  Position? _anchor;
  DateTime? _lastTimestamp;
  DateTime? _lastFixTimestamp;
  Duration _pauseTotal = Duration.zero;
  Duration? _pauseStarted;
  Duration? _finishedElapsed;
  bool _newSegment = true;
  bool _finished = false;
  double _speedMps = 0;
  Duration? _speedUpdatedAt;
  Duration? _lastMovementAt;
  bool _usingNativeSpeed = false;
  double distanceM = 0;

  bool get paused => _pauseStarted != null;
  Duration get totalDuration => _finishedElapsed ?? _elapsed();
  Duration get pausedDuration =>
      _pauseTotal +
      (_pauseStarted == null ? Duration.zero : totalDuration - _pauseStarted!);
  Duration get activeDuration => (_pauseStarted ?? totalDuration) - _pauseTotal;
  double get averageSpeedKmh {
    final milliseconds = activeDuration.inMilliseconds;
    return milliseconds == 0 ? 0 : distanceM / milliseconds * 3600;
  }

  /// Null means there is no fresh speed estimate, rather than a measured stop.
  double? get currentSpeedKmh {
    if (paused || _finished) return 0;
    final elapsed = _elapsed();
    if (_speedUpdatedAt == null ||
        elapsed - _speedUpdatedAt! >= const Duration(seconds: 5)) {
      return null;
    }
    if (!_usingNativeSpeed &&
        (_lastMovementAt == null ||
            elapsed - _lastMovementAt! >= const Duration(seconds: 3))) {
      return 0;
    }
    return _speedMps * 3.6;
  }

  LatLng? get currentPoint => _segments.isEmpty ? null : _segments.last.last;

  /// Copy only when GPS changes, never on the one-second display timer.
  List<List<LatLng>> get segments => [
    for (final segment in _segments) List<LatLng>.unmodifiable(segment),
  ];

  bool isUsable(Position position, DateTime now) =>
      position.latitude.isFinite &&
      position.longitude.isFinite &&
      position.latitude.abs() <= 90 &&
      position.longitude.abs() <= 180 &&
      position.accuracy.isFinite &&
      position.accuracy > 0 &&
      position.accuracy <= maxAccuracyM &&
      now.difference(position.timestamp).inSeconds <= 10 &&
      position.timestamp.difference(now).inSeconds <= 5;

  bool add(Position position, {required DateTime now}) {
    if (_finished || paused || !isUsable(position, now)) return false;
    if (_lastTimestamp != null &&
        !position.timestamp.isAfter(_lastTimestamp!)) {
      return false;
    }
    _lastTimestamp = position.timestamp;
    if (_lastFixTimestamp != null &&
        position.timestamp.difference(_lastFixTimestamp!).inSeconds > 20) {
      breakSegment();
    }
    _lastFixTimestamp = position.timestamp;

    final previous = _anchor;
    if (previous == null) {
      _updateSpeed(position, now: now);
      _append(position);
      return true;
    }
    final seconds =
        position.timestamp.difference(previous.timestamp).inMilliseconds / 1000;
    if (seconds <= 0) return false;
    final distance = Geolocator.distanceBetween(
      previous.latitude,
      previous.longitude,
      position.latitude,
      position.longitude,
    );

    // Reject teleportation. Rejected fixes never become distance anchors.
    final uncertainty = previous.accuracy + position.accuracy;
    if (distance > 30 * seconds + uncertainty) return false;

    // Native Doppler speed can distinguish walking from stationary GPS jitter.
    // Browsers often supply no speed accuracy (zero); don't trust it there.
    final reliableSpeed = _hasReliableSpeed(position);
    if (reliableSpeed && position.speed + position.speedAccuracy < .45) {
      _updateSpeed(position, now: now);
      _anchor = position;
      return false;
    }
    final threshold = reliableSpeed && position.speed >= .45
        ? 1.0
        : (math.max(previous.accuracy, position.accuracy) * .65).clamp(
            2.0,
            8.0,
          );
    // Retain the anchor below the threshold so slow walking can accumulate.
    if (distance < threshold) {
      _updateSpeed(position, now: now);
      return false;
    }

    distanceM += distance;
    _updateSpeed(position, now: now, derivedSpeedMps: distance / seconds);
    _append(position);
    return true;
  }

  bool _hasReliableSpeed(Position position) =>
      position.speed.isFinite &&
      position.speed >= 0 &&
      position.speed <= 30 &&
      position.speedAccuracy.isFinite &&
      position.speedAccuracy > 0 &&
      position.speedAccuracy <= .8;

  void _updateSpeed(
    Position position, {
    required DateTime now,
    double? derivedSpeedMps,
  }) {
    final elapsed = _elapsed();
    final age = now.difference(position.timestamp);
    _speedUpdatedAt = elapsed - (age.isNegative ? Duration.zero : age);
    _usingNativeSpeed = _hasReliableSpeed(position);
    if (_usingNativeSpeed) {
      _speedMps = position.speed + position.speedAccuracy < .45
          ? 0
          : position.speed;
      _lastMovementAt = _speedMps > 0 ? elapsed : null;
    } else if (derivedSpeedMps != null) {
      _speedMps = derivedSpeedMps.clamp(0, 30);
      _lastMovementAt = elapsed;
    }
  }

  void _append(Position position) {
    final point = LatLng(position.latitude, position.longitude);
    if (_newSegment) {
      _segments.add([point]);
      _newSegment = false;
    } else {
      _segments.last.add(point);
    }
    _anchor = position;
  }

  void breakSegment() {
    _anchor = null;
    _newSegment = true;
    _speedMps = 0;
    _speedUpdatedAt = null;
    _lastMovementAt = null;
    _usingNativeSpeed = false;
  }

  void pause() {
    if (_finished || paused) return;
    _pauseStarted = _elapsed();
    breakSegment();
  }

  void resume() {
    if (_finished || !paused) return;
    _pauseTotal += _elapsed() - _pauseStarted!;
    _pauseStarted = null;
    _lastTimestamp = null;
    _lastFixTimestamp = null;
    breakSegment();
  }

  void finish() {
    if (_finished) return;
    _finishedElapsed = _elapsed();
    _finished = true;
  }

  /// GeoJSON coordinate order; preserve segment boundaries through pause/resume.
  List<List<List<double>>> get apiSegments => [
    for (final segment in _segments)
      if (segment.length >= 2)
        // The API accepts at most 10,000 points per segment. Overlap endpoints
        // when splitting long rides to preserve the complete path.
        for (var start = 0; start < segment.length - 1; start += 9999)
          [
            for (
              var i = start;
              i < math.min(start + 10000, segment.length);
              i++
            )
              [segment[i].longitude, segment[i].latitude],
          ],
  ];
}
