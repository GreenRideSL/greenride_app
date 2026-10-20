import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../constants/app_colors.dart';

/// A reusable live map for ride tracking.
///
/// The map displays OpenStreetMap tiles and the GPS points collected by
/// geolocator. It deliberately owns no ride state, so it can be reused by
/// history and summary screens when persisted route points are available.
class LiveRouteMap extends StatefulWidget {
  const LiveRouteMap({
    super.key,
    this.routePoints = const <LatLng>[],
    this.routeSegments,
    this.followCurrentLocation = true,
    this.currentPoint,
    this.initialCenter = const LatLng(6.9271, 79.8612),
    this.initialZoom = 14,
    this.borderRadius = 0,
    this.markerSize = 46,
    this.markerIconSize = 22,
  });

  final List<LatLng> routePoints;
  final List<List<LatLng>>? routeSegments;
  final bool followCurrentLocation;
  final LatLng? currentPoint;
  final LatLng initialCenter;
  final double initialZoom;
  final double borderRadius;
  final double markerSize;
  final double markerIconSize;

  @override
  State<LiveRouteMap> createState() => _LiveRouteMapState();
}

class _LiveRouteMapState extends State<LiveRouteMap> {
  final MapController _mapController = MapController();
  late final _tileLayer = TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'com.example.greenride_app',
    maxNativeZoom: 19,
  );
  bool _mapReady = false;

  List<List<LatLng>> get _segments =>
      widget.routeSegments ?? [widget.routePoints];

  CameraFit? get _routeFit {
    if (widget.followCurrentLocation) return null;
    final points = _segments.expand((segment) => segment).toList();
    if (points.length < 2) return null;
    return CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(32),
      maxZoom: 17,
    );
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant LiveRouteMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentPoint != oldWidget.currentPoint &&
        widget.currentPoint != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_mapReady) return;
        final fit = _routeFit;
        if (fit != null) {
          _mapController.fitCamera(fit);
        } else {
          _followCurrentPoint();
        }
      });
    }
  }

  void _onMapReady() {
    _mapReady = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _followCurrentPoint());
  }

  void _followCurrentPoint() {
    final point = widget.currentPoint;
    if (!mounted ||
        !_mapReady ||
        point == null ||
        !widget.followCurrentLocation) {
      return;
    }
    _mapController.move(point, _mapController.camera.zoom);
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(widget.borderRadius),
    child: FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: widget.currentPoint ?? widget.initialCenter,
        initialZoom: widget.initialZoom,
        initialCameraFit: _routeFit,
        onMapReady: _onMapReady,
        maxZoom: 19,
        minZoom: 3,
      ),
      children: [
        _tileLayer,
        if (_segments.any((segment) => segment.length > 1))
          PolylineLayer(
            polylines: [
              for (final segment in _segments)
                if (segment.length > 1)
                  Polyline(
                    points: segment,
                    color: AppColors.primaryGreen,
                    strokeWidth: 5,
                    borderColor: Colors.white,
                    borderStrokeWidth: 2,
                  ),
            ],
          ),
        if (widget.currentPoint != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.currentPoint!,
                width: widget.markerSize,
                height: widget.markerSize,
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.primaryGreen,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: widget.markerSize <= 32 ? 2 : 4,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Color(0x40101828), blurRadius: 8),
                    ],
                  ),
                  child: Icon(
                    Icons.pedal_bike_rounded,
                    color: Colors.white,
                    size: widget.markerIconSize,
                  ),
                ),
              ),
            ],
          ),
        Align(
          alignment: Alignment.bottomRight,
          child: Material(
            color: Colors.white.withValues(alpha: .86),
            child: InkWell(
              onTap: _openOpenStreetMapCopyright,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '\u00a9 OpenStreetMap contributors',
                      maxLines: 1,
                      style: TextStyle(fontSize: 8, color: AppColors.darkText),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  static void _openOpenStreetMapCopyright() {
    launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'));
  }
}
