import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:greenride_app/features/rides/ride_recorder.dart';

void main() {
  final start = DateTime.utc(2026, 10, 16, 9);
  late Duration elapsed;
  late RideRecorder recorder;

  Position fix(
    double northM,
    int second, {
    double accuracy = 5,
    double speed = 1.4,
    double speedAccuracy = .2,
  }) => Position(
    latitude: 6.9271 + northM / 111195,
    longitude: 79.8612,
    timestamp: start.add(Duration(seconds: second)),
    accuracy: accuracy,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: speed,
    speedAccuracy: speedAccuracy,
  );

  bool add(
    double metres,
    int second, {
    double accuracy = 5,
    double speed = 1.4,
    double speedAccuracy = .2,
  }) {
    elapsed = Duration(seconds: second);
    final position = fix(
      metres,
      second,
      accuracy: accuracy,
      speed: speed,
      speedAccuracy: speedAccuracy,
    );
    return recorder.add(position, now: position.timestamp);
  }

  setUp(() {
    elapsed = Duration.zero;
    recorder = RideRecorder(elapsed: () => elapsed);
  });

  test(
    'one-second walking fixes measure distance and walking average speed',
    () {
      add(0, 0);
      for (var second = 1; second <= 60; second++) {
        add(second * 1.4, second);
      }
      expect(recorder.distanceM, closeTo(84, .5));
      expect(recorder.averageSpeedKmh, closeTo(5.04, .05));
      expect(recorder.activeDuration, const Duration(minutes: 1));
      expect(recorder.apiSegments.single.first, [79.8612, 6.9271]);
    },
  );

  test('small walking steps accumulate without a ten-metre update filter', () {
    add(0, 0, speed: .5);
    for (var second = 1; second <= 20; second++) {
      add(second * .5, second, speed: .5);
    }
    expect(recorder.distanceM, closeTo(10, 1));
  });

  test('browser walking works with no speed measurement', () {
    add(0, 0, speed: 0, speedAccuracy: 0);
    for (var second = 1; second <= 30; second++) {
      add(second * 1.4, second, speed: 0, speedAccuracy: 0);
    }
    expect(recorder.distanceM, closeTo(42, 4));
  });

  test('stationary jitter does not inflate distance', () {
    add(0, 0, speed: 0);
    for (var second = 1; second <= 60; second++) {
      add(second.isEven ? 1 : -1, second, speed: 0);
    }
    expect(recorder.distanceM, 0);
    expect(recorder.averageSpeedKmh, 0);
    expect(recorder.apiSegments, isEmpty);
  });

  test('current speed stops while the session average remains above zero', () {
    add(0, 0);
    add(7, 5);
    expect(recorder.currentSpeedKmh, closeTo(5.04, .01));
    final distance = recorder.distanceM;
    add(7.5, 6, speed: 0);
    expect(recorder.currentSpeedKmh, 0);
    expect(recorder.distanceM, distance);
    expect(recorder.averageSpeedKmh, greaterThan(0));
  });

  test('native current speed preserves slow walking below two km/h', () {
    add(0, 0, speed: .5);
    add(1.5, 3, speed: .5);
    expect(recorder.currentSpeedKmh, closeTo(1.8, .01));
  });

  test('fallback current speed settles to zero on fresh stationary fixes', () {
    add(0, 0, speed: 0, speedAccuracy: 0);
    add(4.2, 3, speed: 0, speedAccuracy: 0);
    expect(recorder.currentSpeedKmh, closeTo(5.04, .05));
    final distance = recorder.distanceM;
    for (var second = 4; second <= 7; second++) {
      add(4.2, second, speed: 0, speedAccuracy: 0);
    }
    expect(recorder.currentSpeedKmh, 0);
    expect(recorder.distanceM, distance);
    expect(recorder.averageSpeedKmh, greaterThan(0));
  });

  test('missing GPS displays unknown speed instead of a false stop', () {
    expect(recorder.currentSpeedKmh, isNull);
    add(0, 0);
    add(7, 5);
    elapsed = const Duration(seconds: 10);
    expect(recorder.currentSpeedKmh, isNull);
    expect(recorder.averageSpeedKmh, greaterThan(0));
  });

  test('current speed resets on pause, resume and finish', () {
    add(0, 0);
    add(7, 5);
    recorder.pause();
    expect(recorder.currentSpeedKmh, 0);
    recorder.resume();
    expect(recorder.currentSpeedKmh, isNull);
    add(8, 6);
    expect(recorder.currentSpeedKmh, greaterThan(0));
    recorder.finish();
    expect(recorder.currentSpeedKmh, 0);
    expect(recorder.averageSpeedKmh, greaterThan(0));
  });

  test('bad fixes cannot replace a valid current speed estimate', () {
    add(0, 0);
    add(7, 5);
    expect(add(2000, 6, speed: 20), isFalse);
    expect(add(2000, 7, accuracy: 200, speed: 20), isFalse);
    expect(recorder.currentSpeedKmh, closeTo(5.04, .01));
  });

  test('stationary jitter without speed stays within the accuracy gate', () {
    add(0, 0, speed: 0, speedAccuracy: 0);
    for (var second = 1; second <= 60; second++) {
      add(second.isEven ? 1 : -1, second, speed: 0, speedAccuracy: 0);
    }
    expect(recorder.distanceM, 0);
  });

  test('rejects poor, stale, out-of-order and implausible fixes', () {
    add(0, 0);
    expect(add(2000, 1), isFalse);
    expect(add(100, 2, accuracy: 200), isFalse);
    final stale = fix(20, 1);
    expect(
      recorder.add(stale, now: start.add(const Duration(seconds: 30))),
      isFalse,
    );
    expect(add(5, 4), isTrue);
    expect(add(20, 3), isFalse);
    expect(recorder.distanceM, closeTo(5, .1));
  });

  test('pauses freeze metrics, exclude movement and split the route', () {
    add(0, 0);
    add(10, 10);
    recorder.pause();
    elapsed = const Duration(seconds: 50);
    expect(add(500, 50), isFalse);
    expect(recorder.activeDuration, const Duration(seconds: 10));
    recorder.resume();
    add(500, 51);
    add(510, 61);
    expect(recorder.distanceM, closeTo(20, .1));
    expect(recorder.pausedDuration, const Duration(seconds: 40));
    expect(recorder.apiSegments, hasLength(2));
    expect(recorder.activeDuration, const Duration(seconds: 21));
  });

  test('a GPS outage never adds a straight-line distance across the gap', () {
    add(0, 0);
    add(5, 5);
    add(1000, 40);
    add(1005, 45);
    expect(recorder.distanceM, closeTo(10, .1));
    expect(recorder.apiSegments, hasLength(2));
  });

  test('finishing freezes time, distance and exported route for retries', () {
    add(0, 0);
    add(10, 10);
    recorder.pause();
    elapsed = const Duration(seconds: 15);
    recorder.finish();
    final savedRoute = recorder.apiSegments;
    elapsed = const Duration(minutes: 5);
    recorder.finish();
    recorder.resume();
    expect(add(100, 301), isFalse);
    expect(recorder.totalDuration, const Duration(seconds: 15));
    expect(recorder.activeDuration, const Duration(seconds: 10));
    expect(recorder.pausedDuration, const Duration(seconds: 5));
    expect(recorder.apiSegments, savedRoute);
  });

  test('long routes split at the API point limit without losing endpoints', () {
    for (var second = 0; second <= 10001; second++) {
      add(second * 1.4, second);
    }
    final segments = recorder.apiSegments;
    expect(segments, hasLength(2));
    expect(segments.first, hasLength(10000));
    expect(segments.first.last, segments.last.first);
    expect(segments.last.last[1], closeTo(6.9271 + 10001 * 1.4 / 111195, 1e-8));
  });
}
