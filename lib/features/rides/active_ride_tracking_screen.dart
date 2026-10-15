import 'dart:math';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/route_preview_card.dart';
import '../../services/greenride_api.dart';
import '../profile/profile_screen.dart';
import 'trip_summary_screen.dart';

class ActiveRideTrackingScreen extends StatefulWidget {
  const ActiveRideTrackingScreen({super.key, this.purpose = 'Replaced Trip'});

  final String purpose;

  @override
  State<ActiveRideTrackingScreen> createState() =>
      _ActiveRideTrackingScreenState();
}

class _ActiveRideTrackingScreenState extends State<ActiveRideTrackingScreen> {
  bool _paused = false;
  final _api = GreenRideApi();
  late final DateTime _startedAt = DateTime.now().toUtc();
  late final String _clientRideId = _uuid();
  StreamSubscription<Position>? _locationSubscription;
  final List<List<double>> _route = [];
  double _distanceM = 0;
  DateTime? _pausedAt;
  int _pausedSeconds = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _startLocationTracking() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      _locationSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((position) {
        final point = <double>[position.longitude, position.latitude];
        final previous = _route.isEmpty ? null : _route.last;
        if (previous != null) {
          _distanceM += Geolocator.distanceBetween(
            previous[1],
            previous[0],
            position.latitude,
            position.longitude,
          );
        }
        _route.add(point);
        if (mounted) setState(() {});
      });
    } on Exception {
      // The ride can still be saved with metrics collected before GPS failed.
    }
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _stopRide() async {
    if (_saving) return;
    setState(() => _saving = true);
    final endedAt = DateTime.now().toUtc();
    await _locationSubscription?.cancel();
    final purpose = widget.purpose.toLowerCase().replaceAll(' ', '_');
    final elapsedSeconds = endedAt.difference(_startedAt).inSeconds;
    final pausedSeconds = _pausedSeconds +
        (_pausedAt == null ? 0 : endedAt.difference(_pausedAt!).inSeconds);
    final route = _route.length < 2 ? null : <List<List<double>>>[_route];
    final routeBody = route == null ? const <String, dynamic>{} : {'route': route};
    final body = {
      'client_ride_id': _clientRideId,
      'purpose': purpose == 'replaced_trip' ? 'replaced_trip' : purpose,
      'replaced_transport': purpose == 'replaced_trip' ? 'car' : null,
      'started_at': _startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
      'distance_m': _distanceM.round(),
      'moving_seconds': max(0, elapsedSeconds - pausedSeconds),
      'paused_seconds': pausedSeconds,
      'elevation_gain_m': 0,
      ...routeBody,
    };
    Map<String, dynamic>? ride;
    try {
      final response = await _api.createRide(body);
      final data = response['data'];
      if (data is Map<String, dynamic>) ride = data['ride'] as Map<String, dynamic>?;
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message ?? 'Ride could not be saved. Tap Stop to retry.')),
        );
        setState(() => _saving = false);
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => TripSummaryScreen(ride: ride)),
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
                    showOnline: true,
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
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned.fill(
                      child: RoutePreviewCard(
                        height: constraints.maxHeight,
                        showLabels: true,
                        borderRadius: 0,
                      ),
                    ),
                    Positioned(
                      top: constraints.maxHeight * .28,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 17,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGreen,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x26101828),
                                    blurRadius: 9,
                                  ),
                                ],
                              ),
                              child: Text(
                                _paused ? 'Paused' : 'Recording',
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: _paused
                                    ? AppColors.orange
                                    : AppColors.secondaryGreen,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.white,
                                  width: 3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: _TrackingPanel(
                        paused: _paused,
                        onPause: () {
                          final now = DateTime.now();
                          setState(() {
                            if (_paused) {
                              if (_pausedAt != null) {
                                _pausedSeconds += now.difference(_pausedAt!).inSeconds;
                              }
                              _pausedAt = null;
                            } else {
                              _pausedAt = now;
                            }
                            _paused = !_paused;
                          });
                        },
                        onStop: _stopRide,
                      ),
                    ),
                  ],
                ),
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
    required this.onPause,
    required this.onStop,
  });

  final bool paused;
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
        const Row(
          children: [
            Expanded(
              child: _TrackingMetric(
                label: 'DISTANCE',
                value: '4.2',
                unit: 'km',
                highlight: true,
              ),
            ),
            _MetricDivider(),
            Expanded(
              child: _TrackingMetric(label: 'DURATION', value: '12:46'),
            ),
            _MetricDivider(),
            Expanded(
              child: _TrackingMetric(
                label: 'AVG SPEED',
                value: '18.5',
                unit: 'km/h',
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: onPause,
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
                onPressed: onStop,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFC8171D),
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(58),
                  shape: const StadiumBorder(),
                ),
                icon: const Icon(Icons.stop_rounded),
                label: const Text(
                  'Stop',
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
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primaryGreen, size: 18),
              SizedBox(width: 7),
              Text(
                '0.8 kg CO₂ saved',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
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
      Text(
        label,
        maxLines: 1,
        style: const TextStyle(
          color: AppColors.greyText,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: .5,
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
