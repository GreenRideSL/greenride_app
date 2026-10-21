import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/filter_chip_button.dart';
import '../../core/widgets/ride_history_card.dart';
import '../../services/greenride_api.dart';
import '../../services/place_name_service.dart';
import 'ride_details_screen.dart';
import '../more/more_options_sheet.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  static const _pageSize = 8;

  String _filter = 'All';
  final _api = GreenRideApi();
  final _places = PlaceNameService();
  final _scrollController = ScrollController();
  List<RideHistoryData> _rides = const [];
  Map<String, dynamic>? _summary;
  String? _loadError;
  int _page = 0;
  int _loadGeneration = 0;
  bool _loadingInitial = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadPage(reset: true);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _api.close();
    _places.close();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _scrollController.position.extentAfter > 560) {
      return;
    }
    _loadPage(reset: false);
  }

  String? get _purposeFilter => switch (_filter) {
    'Replaced Trips' => 'replaced_trip',
    'Commute' => 'commute',
    'Leisure' => 'leisure',
    'Fitness' => 'fitness',
    'Tourism' => 'nature_tour',
    _ => null,
  };

  void _selectFilter(String filter) {
    if (_filter == filter) return;
    setState(() => _filter = filter);
    _loadPage(reset: true);
  }

  Future<void> _loadPage({required bool reset}) async {
    final generation = reset ? ++_loadGeneration : _loadGeneration;
    if (reset) {
      if (!mounted) return;
      setState(() {
        _loadingInitial = true;
        _loadingMore = false;
        _loadError = null;
        _rides = const [];
        _summary = null;
        _page = 0;
        _hasMore = true;
      });
    } else {
      if (_loadingInitial || _loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    final nextPage = reset ? 1 : _page + 1;
    try {
      final response = await _api.rides(
        purpose: _purposeFilter,
        page: nextPage,
        perPage: _pageSize,
      );
      final raw = response['data'];
      if (raw is! List) {
        throw const ApiException(0, {}, message: 'The ride history response was invalid.');
      }
      final rides = raw
          .whereType<Map<String, dynamic>>()
          .map(_fromApi)
          .toList();
      if (!mounted || generation != _loadGeneration) return;
      final existingIds = _rides.map((ride) => ride.id).whereType<int>().toSet();
      final appended = rides.where((ride) => ride.id == null || !existingIds.contains(ride.id));
      setState(() {
        _rides = reset ? rides : [..._rides, ...appended];
        _summary = _summaryFromResponse(response) ?? _summary;
        _page = nextPage;
        _hasMore = rides.length >= _pageSize;
        _loadingInitial = false;
        _loadingMore = false;
        _loadError = null;
      });
      unawaited(_hydrateRoutes(rides, generation));
    } on ApiException catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadingInitial = false;
        _loadingMore = false;
        _loadError = error.message ?? 'Unable to load your rides.';
      });
    }
  }

  Future<void> _hydrateRoutes(
    List<RideHistoryData> rides,
    int generation,
  ) async {
    final hydrated = await Future.wait(rides.map(_hydrateRoute));
    if (!mounted || generation != _loadGeneration) return;
    final byId = {for (final ride in hydrated) if (ride.id != null) ride.id: ride};
    setState(() {
      _rides = _rides.map((ride) => byId[ride.id] ?? ride).toList();
    });
  }

  Future<RideHistoryData> _hydrateRoute(RideHistoryData ride) async {
    final id = ride.id;
    if (id == null) return ride;
    try {
      final segments = ride.routeSegments ??
          _parseRouteSegments(await _api.rideRoute(id));
      final endpoints = segments.expand((segment) => segment).toList();
      final start = endpoints.isEmpty ? null : endpoints.first;
      final end = endpoints.isEmpty ? null : endpoints.last;
      final names = await Future.wait<String?>([
        if (start != null) _places.reverse(start),
        if (end != null && end != start) _places.reverse(end),
      ]);
      return ride.copyWith(
        routeSegments: segments,
        fromPlace: names.isNotEmpty ? names.first : null,
        toPlace: names.length > 1
            ? names[1]
            : names.isNotEmpty
            ? names.first
            : null,
      );
    } on Exception {
      return ride;
    }
  }

  static Map<String, dynamic>? _summaryFromResponse(
    Map<String, dynamic> response,
  ) {
    final meta = response['meta'];
    final summary = meta is Map ? meta['summary'] : null;
    return summary is Map<String, dynamic>
        ? Map<String, dynamic>.from(summary)
        : null;
  }

  static List<List<LatLng>> _parseRouteSegments(
    Map<String, dynamic> response,
  ) {
    final data = response['data'];
    final features = data is Map<String, dynamic> ? data['features'] : null;
    if (features is! List) return const [];
    return _parseSegments(
      features.map((feature) {
        if (feature is! Map<String, dynamic>) return null;
        final geometry = feature['geometry'];
        return geometry is Map<String, dynamic>
            ? geometry['coordinates']
            : null;
      }),
    );
  }

  static List<List<LatLng>> _parseStoredRoute(Object? raw) =>
      _parseSegments(raw is List ? raw : const []);

  static List<List<LatLng>> _parseSegments(Iterable<Object?> raw) {
    final segments = <List<LatLng>>[];
    for (final coordinates in raw) {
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

  static RideHistoryData _fromApi(Map<String, dynamic> value) {
    final distance = (value['distance_m'] as num?)?.toDouble() ?? 0;
    final duration = (value['duration_seconds'] as num?)?.round() ?? 0;
    final purpose = (value['purpose'] as String?)?.trim().isNotEmpty == true
        ? value['purpose'] as String
        : 'commute';
    final type = switch (purpose) {
      'nature_tour' => 'Tourism',
      'leisure' => 'Leisure',
      'fitness' => 'Fitness',
      'replaced_trip' => 'Replaced trip',
      _ => 'Commute',
    };
    final routeSegments = value.containsKey('route')
        ? _parseStoredRoute(value['route'])
        : null;
    return RideHistoryData(
      id: (value['id'] as num?)?.toInt(),
      title: purpose.replaceAll('_', ' ').split(' ').map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}').join(' '),
      date: (value['started_at'] as String? ?? '').replaceFirst('T', ' ').split('.').first,
      type: type,
      distance: (distance / 1000).toStringAsFixed(1),
      duration: '${duration ~/ 60} min',
      averageSpeed: (value['average_speed_kmh'] as num?)?.toStringAsFixed(1) ?? '—',
      greenPoints: '${value['green_points'] ?? '—'}',
      message: 'Every ride makes a greener city.',
      routeSegments: routeSegments,
    );
  }

  void _onNavTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 1,
    onMore: () => MoreOptionsSheet.show(context),
  );

  List<RideHistoryData> get _visibleRides {
    return _rides;
  }

  @override
  Widget build(BuildContext context) {
    final overlay = SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    );
    if (_loadingInitial) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay,
        child: const Scaffold(
          backgroundColor: AppColors.white,
          body: SafeArea(
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primaryGreen),
            ),
          ),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(currentIndex: 1, onTap: _onNavTap),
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
              controller: _scrollController,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _HistoryHeader(
                    onBack: () => Navigator.of(context).maybePop(),
                    onSearch: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Search is coming soon.')),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final filter in const [
                          'All',
                          'Replaced Trips',
                          'Commute',
                          'Leisure',
                          'Fitness',
                          'Tourism',
                        ]) ...[
                          FilterChipButton(
                            label: filter,
                            selected: _filter == filter,
                            onTap: () => _selectFilter(filter),
                          ),
                          if (filter != 'Tourism') const SizedBox(width: 9),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _HistoryStats(summary: _summary),
                  const SizedBox(height: 18),
                  if (_loadError != null && _visibleRides.isEmpty)
                    _HistoryLoadError(
                      message: _loadError!,
                      onRetry: () => _loadPage(reset: true),
                    )
                  else if (_visibleRides.isEmpty)
                    _EmptyHistory(filter: _filter)
                  else
                    for (
                      var index = 0;
                      index < _visibleRides.length;
                      index++
                    ) ...[
                      RideHistoryCard(
                        ride: _visibleRides[index],
                        onTap: () =>
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RideDetailsScreen(
                              rideId: _visibleRides[index].id,
                              startPlace: _visibleRides[index].fromPlace,
                              endPlace: _visibleRides[index].toPlace,
                            ),
                          ),
                        ),
                      ),
                      if (index != _visibleRides.length - 1)
                        const SizedBox(height: 14),
                    ],
                  if (_loadingMore)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 22),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 22),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => _selectFilter('All'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        side: const BorderSide(color: AppColors.lightBorder),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        shape: const StadiumBorder(),
                        backgroundColor: AppColors.white,
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: const Text(
                        'View All Rides',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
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
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filter});

  final String filter;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.route_outlined,
          color: AppColors.secondaryGreen,
          size: 40,
        ),
        const SizedBox(height: 10),
        Text(filter == 'All' ? 'No rides yet' : 'No $filter rides yet', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 5),
        const Text(
          'Your future rides in this category will appear here.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body,
        ),
      ],
    ),
  );
}

class _HistoryLoadError extends StatelessWidget {
  const _HistoryLoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Column(
      children: [
        const Icon(Icons.cloud_off_rounded, color: AppColors.greyText, size: 40),
        const SizedBox(height: 10),
        const Text('Could not load rides', style: AppTextStyles.sectionTitle),
        const SizedBox(height: 5),
        Text(message, textAlign: TextAlign.center, style: AppTextStyles.body),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
      ],
    ),
  );
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({required this.onBack, required this.onSearch});

  final VoidCallback onBack;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 70,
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
              Text(
                'Ride History',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.screenTitle,
              ),
              SizedBox(height: 5),
              Text(
                'Your journey creates a greener tomorrow.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: AppColors.greyText, fontSize: 11),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            onPressed: onSearch,
            tooltip: 'Search rides',
            style: IconButton.styleFrom(backgroundColor: AppColors.lightGreen),
            icon: const Icon(
              Icons.search_rounded,
              color: AppColors.primaryGreen,
            ),
          ),
        ),
      ],
    ),
  );
}

class _HistoryStats extends StatelessWidget {
  const _HistoryStats({required this.summary});

  final Map<String, dynamic>? summary;

  num? _number(String key) {
    final value = summary?[key];
    return value is num ? value : num.tryParse(value?.toString() ?? '');
  }

  String _whole(String key) {
    final value = _number(key);
    return value != null ? value.round().toString() : '—';
  }

  String _distance() {
    final value = _number('distance_m');
    return value != null ? '${(value / 1000).toStringAsFixed(1)} km' : '—';
  }

  String _co2() {
    final value = _number('estimated_co2_g');
    return value != null ? '${(value / 1000).toStringAsFixed(1)} kg' : '—';
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: _HistoryStat(
          icon: Icons.pedal_bike_rounded,
          label: 'Total Rides',
          value: _whole('total_rides'),
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.route_outlined,
          label: 'Distance',
          value: _distance(),
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.eco_rounded,
          label: 'CO₂ Saved',
          value: _co2(),
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.star_rounded,
          label: 'Points',
          value: '${_whole('green_points')} pts',
          accent: AppColors.orange,
        ),
      ),
    ],
  );
}

class _HistoryStat extends StatelessWidget {
  const _HistoryStat({
    required this.icon,
    required this.label,
    required this.value,
    this.accent = AppColors.primaryGreen,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
    height: 92,
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Column(
      children: [
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: accent == AppColors.orange
                ? const Color(0xFFFFF4DC)
                : AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: accent, size: 17),
        ),
        const Spacer(),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.darkText,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}
