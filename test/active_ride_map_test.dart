import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:greenride_app/core/widgets/live_route_map.dart';
import 'package:greenride_app/features/rides/active_ride_tracking_screen.dart';
import 'package:latlong2/latlong.dart';

class _MapGps extends GeolocatorPlatform {
  _MapGps(this.initialPosition);

  final Position initialPosition;
  final positions = StreamController<Position>();

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => initialPosition;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positions.stream;
}

void main() {
  testWidgets('Live map shows an initial fix and draws recorded movement', (
    tester,
  ) async {
    final now = DateTime.now();
    Position fix(double latitude, int secondsAgo, double accuracy) => Position(
      latitude: latitude,
      longitude: 79.8512,
      timestamp: now.subtract(Duration(seconds: secondsAgo)),
      accuracy: accuracy,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 2,
      speedAccuracy: .2,
    );

    final previousGps = GeolocatorPlatform.instance;
    final gps = _MapGps(fix(7.2055, 3, 150));
    GeolocatorPlatform.instance = gps;
    addTearDown(() async {
      GeolocatorPlatform.instance = previousGps;
      await gps.positions.close();
    });
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(home: ActiveRideTrackingScreen(ridePolicy: {})),
    );
    await tester.pump();
    await tester.pump();

    LiveRouteMap map() => tester.widget(find.byType(LiveRouteMap));
    expect(map().currentPoint, const LatLng(7.2055, 79.8512));
    expect(map().routeSegments, isEmpty);
    expect(find.byType(MarkerLayer), findsOneWidget);

    gps.positions.add(fix(7.2055, 2, 5));
    await tester.pump();
    gps.positions.add(fix(7.20568, 1, 5));
    await tester.pump();
    await tester.pump();

    expect(map().currentPoint, const LatLng(7.20568, 79.8512));
    expect(map().routeSegments!.single, hasLength(2));
    final line = tester.widget<PolylineLayer>(find.byType(PolylineLayer));
    expect(line.polylines.single.points, map().routeSegments!.single);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
