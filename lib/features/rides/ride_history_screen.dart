import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/filter_chip_button.dart';
import '../../core/widgets/ride_history_card.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import 'ride_details_screen.dart';
import '../more/more_options_sheet.dart';

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen> {
  String _filter = 'All';
  final _api = GreenRideApi();

  static const _fallbackRides = [
    RideHistoryData(
      title: 'Downtown Commute',
      date: 'Apr 24, 2024 at 8:12 AM',
      type: 'Commute',
      distance: '8.4',
      duration: '28 min',
      averageSpeed: '18.0',
      greenPoints: '42',
      message: 'Cleaner cities brighter tomorrows.',
    ),
    RideHistoryData(
      title: 'Lake Loop',
      date: 'Apr 21, 2024 at 10:36 AM',
      type: 'Leisure',
      distance: '25.6',
      duration: '1 h 24 min',
      averageSpeed: '18.3',
      greenPoints: '128',
      message: 'Great rides lead to greater days.',
    ),
    RideHistoryData(
      title: 'Evening Fitness',
      date: 'Apr 18, 2024 at 6:22 PM',
      type: 'Fitness',
      distance: '14.2',
      duration: '52 min',
      averageSpeed: '16.4',
      greenPoints: '71',
      message: 'A healthier you, a greener planet.',
    ),
  ];

  List<RideHistoryData> _rides = const [];

  @override
  void initState() {
    super.initState();
    final cached = AppDataStore.instance.ridesData;
    if (cached != null) _rides = cached.map(_fromApi).toList();
    _loadRides();
  }

  Future<void> _loadRides() async {
    try {
      final response = await _api.rides();
      final raw = response['data'];
      if (raw is! List) return;
      final rides = raw.whereType<Map<String, dynamic>>().map(_fromApi).toList();
      if (mounted) setState(() => _rides = rides);
    } on ApiException {
      if (mounted && _rides.isEmpty) setState(() => _rides = _fallbackRides);
    }
  }

  static RideHistoryData _fromApi(Map<String, dynamic> value) {
    final distance = (value['distance_m'] as num?)?.toDouble() ?? 0;
    final duration = (value['duration_seconds'] as num?)?.round() ?? 0;
    final purpose = value['purpose'] as String? ?? 'commute';
    return RideHistoryData(
      id: (value['id'] as num?)?.toInt(),
      title: purpose.replaceAll('_', ' ').split(' ').map((word) => word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}').join(' '),
      date: (value['started_at'] as String? ?? '').replaceFirst('T', ' ').split('.').first,
      type: purpose[0].toUpperCase() + purpose.substring(1).replaceAll('_', ' '),
      distance: (distance / 1000).toStringAsFixed(1),
      duration: '${duration ~/ 60} min',
      averageSpeed: (value['average_speed_kmh'] as num?)?.toStringAsFixed(1) ?? '—',
      greenPoints: '${value['green_points'] ?? '—'}',
      message: 'Every ride makes a greener city.',
    );
  }

  void _onNavTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 1,
    onMore: () => MoreOptionsSheet.show(context),
  );

  List<RideHistoryData> get _visibleRides {
    if (_filter == 'All') return _rides;
    return _rides.where((ride) => ride.type == _filter).toList();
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
                          'Commute',
                          'Leisure',
                          'Fitness',
                          'Tourism',
                        ]) ...[
                          FilterChipButton(
                            label: filter,
                            selected: _filter == filter,
                            onTap: () => setState(() => _filter = filter),
                          ),
                          if (filter != 'Tourism') const SizedBox(width: 9),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const _HistoryStats(),
                  const SizedBox(height: 18),
                  if (_visibleRides.isEmpty)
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
                            builder: (_) => RideDetailsScreen(rideId: _visibleRides[index].id),
                          ),
                        ),
                      ),
                      if (index != _visibleRides.length - 1)
                        const SizedBox(height: 14),
                    ],
                  const SizedBox(height: 22),
                  Center(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _filter = 'All'),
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
        Text('No $filter rides yet', style: AppTextStyles.sectionTitle),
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
  const _HistoryStats();

  @override
  Widget build(BuildContext context) => const Row(
    children: [
      Expanded(
        child: _HistoryStat(
          icon: Icons.pedal_bike_rounded,
          label: 'Total Rides',
          value: '36',
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.route_outlined,
          label: 'Distance',
          value: '248 km',
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.eco_rounded,
          label: 'CO₂ Saved',
          value: '18.6 kg',
        ),
      ),
      SizedBox(width: 7),
      Expanded(
        child: _HistoryStat(
          icon: Icons.star_rounded,
          label: 'Points',
          value: '1,240 pts',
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
