import 'dart:math';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/live_route_map.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import '../profile/profile_screen.dart';
import 'trip_summary_screen.dart';
import 'ride_recorder.dart';

class ActiveRideTrackingScreen extends StatefulWidget {
  const ActiveRideTrackingScreen({
    super.key,
    this.purpose = 'Replaced Trip',
    this.replacedTransport,
    this.ridePolicy,
  });

  final String purpose;
  final String? replacedTransport;
  final Map<String, dynamic>? ridePolicy;

  @override
  State<ActiveRideTrackingScreen> createState() =>
      _ActiveRideTrackingScreenState();
}

class _ActiveRideTrackingScreenState extends State<ActiveRideTrackingScreen> {
  bool _paused = false;
  final _api = GreenRideApi();
  late final DateTime _startedAt;
  late final String _clientRideId = _uuid();
  StreamSubscription<Position>? _locationSubscription;
  Future<void>? _gpsCancellation;
  late final RideRecorder _recorder;
  final _metricsRevision = ValueNotifier<int>(0);
  final _mapRevision = ValueNotifier<int>(0);
  final _gpsStatus = ValueNotifier<String>('Finding GPS...');
  Timer? _ticker;
  DateTime? _lastUsableFix;
  Position? _mapPosition;
  bool _saving = false;
  bool _startingGps = false;
  bool _disposed = false;
  Map<String, dynamic>? _saveBody;
  List<List<LatLng>> _mapSegments = const [];
  Map<String, dynamic>? _ridePolicy;

  int? get _estimatedPoints {
    if (widget.purpose != 'Replaced Trip' || widget.replacedTransport == null) {
      return 0;
    }
    final rate = _ridePolicy?['points_per_kg_co2'];
    final co2 = _estimatedCo2G;
    // The server adds any qualifying daily bonus when the ride is saved.
    return rate is num && co2 != null ? (co2 * rate / 1000).floor() : null;
  }

  int? get _estimatedCo2G {
    if (widget.purpose != 'Replaced Trip' || widget.replacedTransport == null) {
      return 0;
    }
    final factors = _ridePolicy?['co2_g_per_km'];
    final factor = factors is Map ? factors[widget.replacedTransport] : null;
    return factor is num ? (_recorder.distanceM * factor / 1000).round() : null;
  }

  Future<void> _loadPolicy() async {
    try {
      final response = await _api.ridePolicy();
      final data = response['data'];
      if (mounted && data is Map<String, dynamic>) {
        setState(() => _ridePolicy = data);
      }
    } on ApiException {
      // Final rewards always come from the saved API response.
    }
  }

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now().toUtc();
    _recorder = RideRecorder(maxAccuracyM: kIsWeb ? 100 : 25);
    _ridePolicy = widget.ridePolicy;
    if (_ridePolicy == null) _loadPolicy();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _metricsRevision.value++;
      if (_lastUsableFix != null &&
          DateTime.now().difference(_lastUsableFix!).inSeconds > 15 &&
          _locationSubscription != null &&
          !_paused &&
          _saveBody == null) {
        _gpsStatus.value = 'Waiting for GPS...';
      }
    });
    _startLocationTracking();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    _locationSubscription?.cancel();
    _metricsRevision.dispose();
    _mapRevision.dispose();
    _gpsStatus.dispose();
    super.dispose();
  }

  LocationSettings get _locationSettings {
    if (kIsWeb) {
      return WebSettings(
        accuracy: LocationAccuracy.best,
        distanceFilter: 0,
        maximumAge: Duration.zero,
      );
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        intervalDuration: const Duration(seconds: 1),
        foregroundNotificationConfig: const ForegroundNotificationConfig(
          notificationTitle: 'GreenRide ride tracking',
          notificationText:
              'Recording your ride. Open GreenRide to pause or stop.',
          notificationChannelName: 'Ride tracking',
          enableWakeLock: true,
          setOngoing: true,
        ),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS) {
      return AppleSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 0,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: false,
        allowBackgroundLocationUpdates: false,
      );
    }
    return const LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 0,
    );
  }

  Future<void> _startLocationTracking() async {
    if (_startingGps ||
        _locationSubscription != null ||
        _saveBody != null ||
        _paused) {
      return;
    }
    _startingGps = true;
    try {
      await _gpsCancellation;
      if (_disposed || _saveBody != null || _paused) return;
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (!_disposed) _gpsStatus.value = 'Turn on location';
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (_disposed || _saveBody != null || _paused) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _gpsStatus.value = 'Location permission needed';
        return;
      }
      _gpsStatus.value = 'Finding GPS...';
      _locationSubscription =
          Geolocator.getPositionStream(locationSettings: _locationSettings)
              .listen(
                _onPosition,
                onError: (Object error) {
                  if (_disposed) return;
                  _locationSubscription = null;
                  _recorder.breakSegment();
                  _gpsStatus.value = 'GPS unavailable. Tap to retry';
                },
                onDone: () {
                  _locationSubscription = null;
                },
                cancelOnError: true,
              );
      unawaited(_requestInitialPosition());
    } on Exception {
      if (!_disposed) _gpsStatus.value = 'GPS unavailable. Tap to retry';
    } finally {
      _startingGps = false;
    }
  }

  Future<void> _requestInitialPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      _onPosition(position);
    } on Exception {
      // The live stream continues looking for a fix.
    }
  }

  void _onPosition(Position position) {
    if (_disposed || _saveBody != null || _paused) return;
    final now = DateTime.now();
    // Show fresh location fixes even while GPS is too coarse to record a ride.
    // Keep the recorded route and distance subject to the recorder's filters.
    if (position.latitude.isFinite &&
        position.longitude.isFinite &&
        position.latitude.abs() <= 90 &&
        position.longitude.abs() <= 180 &&
        position.accuracy.isFinite &&
        position.accuracy > 0 &&
        position.accuracy <= 1000 &&
        now.difference(position.timestamp).inSeconds <= 10 &&
        position.timestamp.difference(now).inSeconds <= 5 &&
        (_mapPosition == null ||
            position.timestamp.isAfter(_mapPosition!.timestamp))) {
      _mapPosition = position;
      _mapRevision.value++;
    }
    if (!_recorder.isUsable(position, now)) {
      _gpsStatus.value = 'Weak GPS signal';
      return;
    }
    _lastUsableFix = now;
    _gpsStatus.value = 'Recording | GPS +/-${position.accuracy.round()} m';
    if (_recorder.add(position, now: now)) {
      _mapSegments = _recorder.segments;
      _mapRevision.value++;
      _metricsRevision.value++;
    }
  }

  void _togglePause() {
    if (_saving || _saveBody != null) return;
    setState(() {
      _paused = !_paused;
      if (_paused) {
        _recorder.pause();
        _gpsCancellation = _locationSubscription?.cancel();
        _locationSubscription = null;
        _gpsStatus.value = 'Paused';
      } else {
        _recorder.resume();
        _lastUsableFix = null;
        _gpsStatus.value = 'Finding GPS...';
        _startLocationTracking();
      }
    });
    _metricsRevision.value++;
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _stopRide() async {
    if (_saving) return;
    setState(() => _saving = true);
    if (_saveBody == null) {
      _recorder.finish();
      _ticker?.cancel();
      final purpose = widget.purpose.toLowerCase().replaceAll(' ', '_');
      final route = _recorder.apiSegments;
      _saveBody = {
        'client_ride_id': _clientRideId,
        'purpose': purpose,
        'replaced_transport': purpose == 'replaced_trip'
            ? widget.replacedTransport
            : null,
        'started_at': _startedAt.toIso8601String(),
        'ended_at': _startedAt.add(_recorder.totalDuration).toIso8601String(),
        'distance_m': _recorder.distanceM.round(),
        'moving_seconds': _recorder.activeDuration.inSeconds,
        'paused_seconds': _recorder.pausedDuration.inSeconds,
        if (route.isNotEmpty) 'route': route,
      };
      _gpsStatus.value = 'Ride stopped';
      await _locationSubscription?.cancel();
      _locationSubscription = null;
      if (!mounted) return;
    }
    Map<String, dynamic>? ride;
    try {
      final response = await _api.createRide(_saveBody!);
      final data = response['data'];
      if (data is Map<String, dynamic>) {
        ride = data['ride'] as Map<String, dynamic>?;
      }
      if (ride == null || ride['id'] is! num) {
        throw const ApiException(
          0,
          {},
          message: 'Ride save was not confirmed. Tap Retry Save.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error.message ?? 'Ride could not be saved. Tap Stop to retry.',
            ),
          ),
        );
        setState(() => _saving = false);
      }
      return;
    }
    AppDataStore.instance
      ..ridesData = null
      ..dashboardData = null
      ..goalsData = null
      ..achievementsData = null;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) =>
            TripSummaryScreen(ride: ride, routeSegments: _mapSegments),
      ),
    );
  }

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
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: ValueListenableBuilder<int>(
                              valueListenable: _mapRevision,
                              builder: (context, _, child) => LiveRouteMap(
                                routeSegments: _mapSegments,
                                currentPoint: _mapPosition == null
                                    ? _recorder.currentPoint
                                    : LatLng(
                                        _mapPosition!.latitude,
                                        _mapPosition!.longitude,
                                      ),
                                initialZoom: 17,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 12,
                          left: 12,
                          child: ValueListenableBuilder<String>(
                            valueListenable: _gpsStatus,
                            builder: (context, status, child) => ActionChip(
                              avatar: Icon(
                                _paused ? Icons.pause_rounded : Icons.gps_fixed,
                                color: AppColors.white,
                                size: 16,
                              ),
                              label: Text(status),
                              labelStyle: const TextStyle(
                                color: AppColors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                              backgroundColor: AppColors.primaryGreen,
                              onPressed: _startLocationTracking,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ValueListenableBuilder<int>(
                    valueListenable: _metricsRevision,
                    builder: (context, _, child) => _TrackingPanel(
                      paused: _paused,
                      saving: _saving,
                      stopped: _saveBody != null,
                      distanceM: _recorder.distanceM,
                      duration: _recorder.activeDuration,
                      currentSpeedKmh: _recorder.currentSpeedKmh,
                      averageSpeedKmh: _recorder.averageSpeedKmh,
                      estimatedPoints: _estimatedPoints,
                      estimatedCo2G: _estimatedCo2G,
                      onPause: _togglePause,
                      onStop: _stopRide,
                    ),
                  ),
                ],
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
    required this.saving,
    required this.stopped,
    required this.distanceM,
    required this.duration,
    required this.currentSpeedKmh,
    required this.averageSpeedKmh,
    required this.estimatedPoints,
    required this.estimatedCo2G,
    required this.onPause,
    required this.onStop,
  });

  final bool paused;
  final bool saving;
  final bool stopped;
  final double distanceM;
  final Duration duration;
  final double? currentSpeedKmh;
  final double averageSpeedKmh;
  final int? estimatedPoints;
  final int? estimatedCo2G;

  String get _impactLabel {
    if (estimatedPoints == null) return 'Impact calculated when saved';
    final carbon = estimatedCo2G;
    final co2Label = carbon == null
        ? 'CO2 estimate unavailable'
        : carbon < 1000
        ? '$carbon g CO2'
        : '${(carbon / 1000).toStringAsFixed(2)} kg CO2';
    return '~$estimatedPoints points | $co2Label (est.)';
  }

  String get _durationLabel {
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    return duration.inHours > 0
        ? '${duration.inHours}:$minutes:$seconds'
        : '$minutes:$seconds';
  }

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
        Row(
          children: [
            Expanded(
              child: _TrackingMetric(
                label: 'DISTANCE',
                value: distanceM < 1000
                    ? distanceM.round().toString()
                    : (distanceM / 1000).toStringAsFixed(2),
                unit: distanceM < 1000 ? 'm' : 'km',
                highlight: true,
              ),
            ),
            const _MetricDivider(),
            Expanded(
              child: _TrackingMetric(label: 'DURATION', value: _durationLabel),
            ),
            const _MetricDivider(),
            Expanded(
              child: Column(
                children: [
                  _TrackingMetric(
                    label: 'CURRENT SPEED',
                    value: currentSpeedKmh?.toStringAsFixed(1) ?? '--',
                    unit: 'km/h',
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Avg ${averageSpeedKmh.toStringAsFixed(1)} km/h',
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: saving || stopped ? null : onPause,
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
                onPressed: saving ? null : onStop,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC8171D),
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.stop_rounded),
                label: Text(
                  saving
                      ? 'Saving...'
                      : stopped
                      ? 'Retry Save'
                      : 'Stop',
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 18),
              SizedBox(width: 7),
              Flexible(
                child: Text(
                  _impactLabel,
                  style: TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 13,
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
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(
            color: AppColors.greyText,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: .5,
          ),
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
