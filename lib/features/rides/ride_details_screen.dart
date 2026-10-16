import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../core/widgets/route_preview_card.dart';
import '../../services/greenride_api.dart';
import '../more/more_options_sheet.dart';

class RideDetailsScreen extends StatefulWidget {
  const RideDetailsScreen({super.key, this.rideId});

  final int? rideId;

  @override
  State<RideDetailsScreen> createState() => _RideDetailsScreenState();
}

class _RideDetailsScreenState extends State<RideDetailsScreen> {
  final _api = GreenRideApi();
  Map<String, dynamic> _ride = const {};
  List<List<LatLng>> _routeSegments = const [];

  @override
  void initState() {
    super.initState();
    _loadRide();
  }

  Future<void> _loadRide() async {
    try {
      final response = widget.rideId == null
          ? await _api.rides()
          : await _api.ride(widget.rideId!);
      final data = response['data'];
      final ride = data is Map<String, dynamic> && data['ride'] is Map<String, dynamic>
          ? data['ride'] as Map<String, dynamic>
          : data is List && data.isNotEmpty
              ? data.first as Map<String, dynamic>
              : null;
      if (ride != null && mounted) setState(() => _ride = ride);
      final id = (ride?['id'] as num?)?.toInt() ?? widget.rideId;
      if (id != null) {
        try {
          final routeResponse = await _api.rideRoute(id);
          final segments = _parseRouteSegments(routeResponse);
          if (mounted) setState(() => _routeSegments = segments);
        } on ApiException {
          // Keep the map without a fabricated route if the request fails.
        }
      }
    } on ApiException {
      // Keep the design preview when the local API is unavailable.
    }
  }

  List<List<LatLng>> _parseRouteSegments(Map<String, dynamic> response) {
    final data = response['data'];
    final features = data is Map<String, dynamic> ? data['features'] : null;
    if (features is! List) return const [];
    final segments = <List<LatLng>>[];
    for (final feature in features) {
      if (feature is! Map<String, dynamic>) continue;
      final geometry = feature['geometry'];
      final coordinates = geometry is Map<String, dynamic>
          ? geometry['coordinates']
          : null;
      if (coordinates is! List) continue;
      final points = <LatLng>[];
      for (final coordinate in coordinates) {
        if (coordinate is! List || coordinate.length < 2) continue;
        final longitude = coordinate[0];
        final latitude = coordinate[1];
        if (longitude is num && latitude is num) {
          points.add(LatLng(latitude.toDouble(), longitude.toDouble()));
        }
      }
      if (points.isNotEmpty) segments.add(points);
    }
    return segments;
  }

  void _message(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _onNavTap(BuildContext context, int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 1,
    onMore: () => MoreOptionsSheet.show(context),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 1,
        onTap: (index) => _onNavTap(context, index),
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                6,
                AppSpacing.screenHorizontal,
                28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DetailsHeader(
                    onBack: () => Navigator.of(context).maybePop(),
                    onShare: () =>
                        _message(context, 'Journey sharing is coming soon.'),
                  ),
                  const SizedBox(height: 12),
                  RoutePreviewCard(
                    height: 205,
                    badge: _ride['purpose']?.toString().replaceAll('_', ' ') ?? 'Ride',
                    style: RoutePreviewStyle.rideDetails,
                    routeSegments: _routeSegments,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _ride['purpose'] == null
                        ? 'Ride'
                        : '${_ride['purpose']}'.replaceAll('_', ' '),
                    style: TextStyle(
                      color: AppColors.darkText,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _ride['started_at'] == null
                        ? '--'
                        : '${_ride['started_at']}'.replaceFirst('T', ' ').split('.').first,
                    style: TextStyle(color: AppColors.greyText, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  _DetailsMetrics(ride: _ride),
                  const SizedBox(height: 16),
                  const _TimelineCard(),
                  const SizedBox(height: 16),
                  _ImpactCard(ride: _ride),
                  const SizedBox(height: 16),
                  const _InsightsCard(),
                  const SizedBox(height: 20),
                  PrimaryGreenButton(
                    label: 'View Full Route',
                    leadingIcon: Icons.route_rounded,
                    onPressed: () =>
                        _message(context, 'Full route view is coming soon.'),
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

class _DetailsHeader extends StatelessWidget {
  const _DetailsHeader({required this.onBack, required this.onShare});

  final VoidCallback onBack;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 66,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 23),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 50),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ride Details', style: AppTextStyles.screenTitle),
              SizedBox(height: 4),
              Text(
                'Every ride makes a cleaner, greener city.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.greyText, fontSize: 10),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            onPressed: onShare,
            tooltip: 'Share ride',
            icon: const Icon(
              Icons.ios_share_rounded,
              color: AppColors.primaryGreen,
              size: 22,
            ),
          ),
        ),
      ],
    ),
  );
}

class _DetailsMetrics extends StatelessWidget {
  const _DetailsMetrics({required this.ride});

  final Map<String, dynamic> ride;

  String _distance() => ride['distance_m'] is num
      ? '${((ride['distance_m'] as num) / 1000).toStringAsFixed(2)} km'
      : '--';

  String _duration() => ride['moving_seconds'] is num
      ? '${(ride['moving_seconds'] as num) ~/ 60} min'
      : '--';

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: EdgeInsets.zero,
      child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _DetailMetric(
                icon: Icons.route_outlined,
                label: 'Distance',
                value: _distance(),
              ),
            ),
            SizedBox(height: 72, child: VerticalDivider(width: 1)),
            Expanded(
              child: _DetailMetric(
                icon: Icons.schedule_rounded,
                label: 'Duration',
                value: _duration(),
              ),
            ),
          ],
        ),
        Divider(height: 1, color: AppColors.lightBorder),
        Row(
          children: [
            Expanded(
              child: _DetailMetric(
                icon: Icons.speed_rounded,
                label: 'Avg Speed',
                value: ride['average_speed_kmh'] == null
                    ? '--'
                    : '${ride['average_speed_kmh']} km/h',
              ),
            ),
            SizedBox(height: 72, child: VerticalDivider(width: 1)),
            Expanded(
              child: _DetailMetric(
                icon: Icons.eco_rounded,
                label: 'CO₂ Saved',
                value: ride['estimated_co2_g'] is num
                    ? (ride['estimated_co2_g'] as num) < 1000
                        ? '${(ride['estimated_co2_g'] as num).round()} g'
                        : '${((ride['estimated_co2_g'] as num) / 1000).toStringAsFixed(2)} kg'
                    : '—',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 20),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.greyText, fontSize: 10),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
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

class _TimelineCard extends StatelessWidget {
  const _TimelineCard();

  @override
  Widget build(BuildContext context) => const GreenCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ride Timeline', style: AppTextStyles.label),
        SizedBox(height: 18),
        _TimelineEntry(
          color: AppColors.primaryGreen,
          title: 'Start • 8:12 AM',
          location: 'GreenRide City Hub, Colombo 03',
          drawLine: true,
        ),
        _TimelineEntry(
          color: Color(0xFF34D399),
          title: 'End • 8:40 AM',
          location: 'Office District, Colombo 02',
        ),
      ],
    ),
  );
}

class _TimelineEntry extends StatelessWidget {
  const _TimelineEntry({
    required this.color,
    required this.title,
    required this.location,
    this.drawLine = false,
  });

  final Color color;
  final String title;
  final String location;
  final bool drawLine;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 22,
          child: Column(
            children: [
              Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              if (drawLine)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: AppColors.secondaryGreen,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.darkText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  location,
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _ImpactCard extends StatelessWidget {
  const _ImpactCard({required this.ride});

  final Map<String, dynamic> ride;

  @override
  Widget build(BuildContext context) => GreenCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Impact Summary', style: AppTextStyles.label),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ImpactItem(
                icon: Icons.eco_rounded,
                value: ride['green_points'] == null ? '--' : '+${ride['green_points']}',
                label: 'Green Points',
              ),
            ),
            VerticalDivider(),
            Expanded(
              child: _ImpactItem(
                icon: Icons.bar_chart_rounded,
                value: '--',
                label: 'Green Index contribution',
              ),
            ),
            VerticalDivider(),
            Expanded(
              child: _ImpactItem(
                icon: Icons.directions_car_outlined,
                value: '',
                label: ride['replaced_transport'] == null
                    ? 'No motor trip replacement claimed.'
                    : 'Replaced a ${ride['replaced_transport']} trip.',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ImpactItem extends StatelessWidget {
  const _ImpactItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 35,
        height: 35,
        decoration: const BoxDecoration(
          color: AppColors.lightGreen,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.secondaryGreen, size: 18),
      ),
      if (value.isNotEmpty) ...[
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
      const SizedBox(height: 2),
      Text(
        label,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: AppColors.greyText,
          fontSize: 9,
          height: 1.15,
        ),
      ),
    ],
  );
}

class _InsightsCard extends StatelessWidget {
  const _InsightsCard();

  @override
  Widget build(BuildContext context) => const GreenCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Route Insights', style: AppTextStyles.label),
        SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Insight(
                icon: Icons.pedal_bike_rounded,
                label: 'Purpose',
                value: 'Commute',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _Insight(
                icon: Icons.wb_sunny_outlined,
                label: 'Weather',
                value: 'Clear',
              ),
            ),
          ],
        ),
        SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Insight(
                icon: Icons.landscape_outlined,
                label: 'Elevation',
                value: 'Low',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _Insight(
                icon: Icons.local_fire_department_rounded,
                label: 'Streak',
                value: 'Day 4 of 7',
                accent: AppColors.orange,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Insight extends StatelessWidget {
  const _Insight({
    required this.icon,
    required this.label,
    required this.value,
    this.accent = AppColors.secondaryGreen,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.softGrey,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Row(
      children: [
        Icon(icon, color: accent, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 11,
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
