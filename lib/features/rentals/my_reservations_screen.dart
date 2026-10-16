import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import 'rental_data.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import 'reservation_screen.dart';

class MyReservationsScreen extends StatefulWidget {
  const MyReservationsScreen({super.key});

  @override
  State<MyReservationsScreen> createState() => _MyReservationsScreenState();
}

class _MyReservationsScreenState extends State<MyReservationsScreen> {
  int _tab = 0;
  final _api = GreenRideApi();

  static const _fallbackUpcoming = <_DesignReservationInfo>[
    _DesignReservationInfo(
      bike: ecoCruiser,
      status: 'Confirmed',
      provider: 'GreenRide City',
      location: 'Colombo 03',
      date: 'Tue, Apr 16, 2024',
      time: '10:00 AM – 1:00 PM',
      favorite: false,
    ),
    _DesignReservationInfo(
      bike: aeroSprint,
      status: 'Pending',
      provider: 'GreenRide Mall Hub',
      location: 'Colombo 07',
      date: 'Sat, Apr 20, 2024',
      time: '2:00 PM – 5:00 PM',
      favorite: true,
    ),
  ];

  static const _fallbackPast = <_DesignReservationInfo>[
    _DesignReservationInfo(
      bike: trailBlazer,
      status: 'Completed',
      provider: 'GreenRide Park Hub',
      location: 'Colombo 05',
      date: 'Sun, Apr 7, 2024',
      time: '9:00 AM – 12:00 PM',
      favorite: false,
    ),
    _DesignReservationInfo(
      bike: ecoCruiser,
      status: 'Completed',
      provider: 'GreenRide City Hub',
      location: 'Colombo 03',
      date: 'Mon, Mar 25, 2024',
      time: '1:00 PM – 4:00 PM',
      favorite: true,
    ),
  ];

  List<_DesignReservationInfo> _upcoming = _fallbackUpcoming;
  List<_DesignReservationInfo> _past = _fallbackPast;
  List<_DesignReservationInfo> _cancelled = const [];

  @override
  void initState() {
    super.initState();
    final store = AppDataStore.instance;
    if (store.upcomingReservationsData != null) {
      _upcoming = store.upcomingReservationsData!.map(_fromApi).toList();
    }
    if (store.pastReservationsData != null) {
      _past = store.pastReservationsData!.map(_fromApi).toList();
    }
    if (store.cancelledReservationsData != null) {
      _cancelled = store.cancelledReservationsData!.map(_fromApi).toList();
    }
    _loadReservations('upcoming');
  }

  Future<void> _loadReservations(String tab) async {
    try {
      final raw = await AppDataStore.instance.loadReservations(tab);
      if (!mounted) return;
      final parsed = raw.whereType<Map<String, dynamic>>().map(_fromApi).toList();
      setState(() {
        if (tab == 'upcoming') _upcoming = parsed;
        if (tab == 'past') _past = parsed;
        if (tab == 'cancelled') _cancelled = parsed;
      });
    } on ApiException {
      // Keep the design fallback when the local API is unavailable.
    }
  }

  static _DesignReservationInfo _fromApi(Map<String, dynamic> value) {
    final bikeValue = value['bike'];
    final shopValue = value['shop'];
    final bike = bikeValue is Map<String, dynamic> ? RentalBike.fromApi(bikeValue) : ecoCruiser;
    final shop = shopValue is Map<String, dynamic> ? shopValue : const <String, dynamic>{};
    final starts = value['starts_at'] as String? ?? '';
    final ends = value['ends_at'] as String? ?? '';
    return _DesignReservationInfo(
      id: (value['id'] as num?)?.toInt(),
      bike: bike,
      status: value['status'] as String? ?? 'pending',
      provider: shop['name'] as String? ?? 'GreenRide partner',
      location: shop['address'] as String? ?? '',
      date: starts.split('T').first,
      time: '${starts.split('T').last.split('.').first} - ${ends.split('T').last.split('.').first}',
      favorite: bike.isFavorite,
    );
  }

  Future<void> _cancelReservation(_DesignReservationInfo info) async {
    if (info.id == null) {
      showFeatureMessage(context, 'This reservation cannot be cancelled offline.');
      return;
    }
    try {
      await _api.cancelReservation(info.id!);
      if (mounted) {
        showFeatureMessage(context, 'Reservation cancelled.');
        _loadReservations('upcoming');
        _loadReservations('cancelled');
      }
    } on ApiException catch (error) {
      if (mounted) showFeatureMessage(context, error.message ?? 'Reservation cannot be cancelled.');
    }
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    children: [
      const FeatureHeader(
        title: 'My Reservations',
        subtitle: 'Manage your bike reservations',
      ),
      const SizedBox(height: 17),
      _DesignReservationTabBar(
        selected: _tab,
        counts: <int>[_upcoming.length, _past.length, _cancelled.length],
        onSelected: (tab) {
          setState(() => _tab = tab);
          _loadReservations(const ['upcoming', 'past', 'cancelled'][tab]);
        },
      ),
      const SizedBox(height: 24),
      if (_tab == 0) ...[
        _DesignSectionHeading(
          title: 'Upcoming Reservations',
          onSeeAll: () => showFeatureMessage(
            context,
            'All upcoming reservations are shown.',
          ),
        ),
        const SizedBox(height: 13),
        for (final reservation in _upcoming) ...[
          _DesignReservationCard(
            info: reservation,
            upcoming: true,
            onCancel: () => _cancelReservation(reservation),
          ),
          const SizedBox(height: 15),
        ],
      ],
      if (_tab == 0 || _tab == 1) ...[
        _DesignSectionHeading(
          title: 'Past Reservations',
          onSeeAll: () => setState(() => _tab = 1),
        ),
        const SizedBox(height: 13),
        for (final reservation in _past) ...[
          _DesignReservationCard(info: reservation),
          const SizedBox(height: 15),
        ],
      ],
      if (_tab == 2) ...[
        _DesignSectionHeading(
          title: 'Cancelled Reservations',
          onSeeAll: () =>
              showFeatureMessage(context, 'Cancelled reservations are shown.'),
        ),
        const SizedBox(height: 13),
        for (final reservation in (_cancelled.isEmpty ? const <_DesignReservationInfo>[
          _DesignReservationInfo(
            bike: aeroSprint,
            status: 'Cancelled',
            provider: 'GreenRide Mall Hub',
            location: 'Colombo 07',
            date: 'Fri, Mar 15, 2024',
            time: '2:00 PM - 5:00 PM',
            favorite: false,
          ),
        ] : _cancelled))
          _DesignReservationCard(info: reservation),
      ],
    ],
  );
}

class _DesignReservationInfo {
  const _DesignReservationInfo({
    this.id,
    required this.bike,
    required this.status,
    required this.provider,
    required this.location,
    required this.date,
    required this.time,
    required this.favorite,
  });

  final int? id;
  final RentalBike bike;
  final String status;
  final String provider;
  final String location;
  final String date;
  final String time;
  final bool favorite;
}

class _DesignReservationTabBar extends StatelessWidget {
  const _DesignReservationTabBar({
    required this.selected,
    required this.onSelected,
    required this.counts,
  });

  final int selected;
  final ValueChanged<int> onSelected;
  final List<int> counts;

  static const _labels = <String>['Upcoming', 'Past', 'Cancelled'];

  @override
  Widget build(BuildContext context) => Container(
    height: 58,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.lightBorder),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0A101828),
          blurRadius: 8,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: Row(
      children: [
        for (var index = 0; index < _labels.length; index++)
          Expanded(
            child: InkWell(
              onTap: () => onSelected(index),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected == index
                      ? AppColors.lightGreen
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${_labels[index]} (${counts[index]})',
                    style: TextStyle(
                      color: selected == index
                          ? AppColors.primaryGreen
                          : AppColors.greyText,
                      fontSize: 15,
                      fontWeight: selected == index
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _DesignSectionHeading extends StatelessWidget {
  const _DesignSectionHeading({required this.title, required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: AppTextStyles.sectionTitle.copyWith(fontSize: 20),
        ),
      ),
      InkWell(
        onTap: onSeeAll,
        borderRadius: BorderRadius.circular(8),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 5, horizontal: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'See All',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.primaryGreen,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _DesignReservationCard extends StatelessWidget {
  const _DesignReservationCard({required this.info, this.upcoming = false, this.onCancel});

  final _DesignReservationInfo info;
  final bool upcoming;
  final VoidCallback? onCancel;

  void _openDetails(BuildContext context) =>
      openFeatureScreen(context, ReservationScreen(bike: info.bike, reservationId: info.id));

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: EdgeInsets.fromLTRB(12, 12, 12, upcoming ? 10 : 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => _openDetails(context),
          borderRadius: BorderRadius.circular(13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DesignReservationImage(info: info, upcoming: upcoming),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: _DesignReservationMainInfo(info: info),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 10,
                      child: _DesignReservationSchedule(info: info),
                    ),
                  ],
                ),
              ),
              if (!upcoming) ...[
                const SizedBox(width: 3),
                const Padding(
                  padding: EdgeInsets.only(top: 34),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFF98A2B3),
                    size: 24,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (upcoming) ...[
          const Divider(height: 22, color: AppColors.lightBorder),
          _DesignReservationActions(
            onDetails: () => _openDetails(context),
            onCancel: onCancel,
          ),
        ],
      ],
    ),
  );
}

class _DesignReservationImage extends StatelessWidget {
  const _DesignReservationImage({required this.info, required this.upcoming});

  final _DesignReservationInfo info;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final size = upcoming ? 94.0 : 84.0;
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              info.bike.imageAsset,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                color: AppColors.lightGreen,
                alignment: Alignment.center,
                child: Icon(
                  Icons.pedal_bike_rounded,
                  color: AppColors.primaryGreen,
                  size: size * .48,
                ),
              ),
            ),
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  info.favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: info.favorite
                      ? AppColors.primaryGreen
                      : const Color(0xFF98A2B3),
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DesignReservationMainInfo extends StatelessWidget {
  const _DesignReservationMainInfo({required this.info});

  final _DesignReservationInfo info;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        info.bike.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.darkText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 4),
      _DesignRating(bike: info.bike),
      const SizedBox(height: 9),
      _DesignProviderLine(
        icon: Icons.pedal_bike_rounded,
        text: info.provider,
        circle: true,
      ),
      const SizedBox(height: 5),
      _DesignProviderLine(
        icon: Icons.location_on_outlined,
        text: info.location,
      ),
    ],
  );
}

class _DesignRating extends StatelessWidget {
  const _DesignRating({required this.bike});

  final RentalBike bike;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: AppColors.orange, size: 18),
        const SizedBox(width: 3),
        Text(
          bike.rating,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '(${bike.reviews} reviews)',
          style: const TextStyle(color: AppColors.greyText, fontSize: 13),
        ),
      ],
    ),
  );
}

class _DesignProviderLine extends StatelessWidget {
  const _DesignProviderLine({
    required this.icon,
    required this.text,
    this.circle = false,
  });

  final IconData icon;
  final String text;
  final bool circle;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (circle)
        CircleAvatar(
          radius: 11,
          backgroundColor: AppColors.primaryGreen,
          child: Icon(icon, color: AppColors.white, size: 13),
        )
      else
        Icon(icon, color: const Color(0xFF98A2B3), size: 17),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: circle ? AppColors.darkText : AppColors.greyText,
            fontSize: 13,
            fontWeight: circle ? FontWeight.w500 : FontWeight.w400,
          ),
        ),
      ),
    ],
  );
}

class _DesignReservationSchedule extends StatelessWidget {
  const _DesignReservationSchedule({required this.info});

  final _DesignReservationInfo info;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: _DesignStatusBadge(status: info.status),
      ),
      const SizedBox(height: 10),
      _DesignScheduleLine(icon: Icons.calendar_month_outlined, text: info.date),
      const SizedBox(height: 7),
      _DesignScheduleLine(icon: Icons.schedule_outlined, text: info.time),
      const SizedBox(height: 6),
      const Text(
        '3 hours',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: AppColors.greyText, fontSize: 12),
      ),
    ],
  );
}

class _DesignScheduleLine extends StatelessWidget {
  const _DesignScheduleLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primaryGreen, size: 18),
      const SizedBox(width: 7),
      Expanded(
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppColors.darkText, fontSize: 13),
        ),
      ),
    ],
  );
}

class _DesignStatusBadge extends StatelessWidget {
  const _DesignStatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final confirmed = status == 'Confirmed';
    final pending = status == 'Pending';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: confirmed
            ? AppColors.lightGreen
            : pending
            ? const Color(0xFFFFF3C7)
            : AppColors.softGrey,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: confirmed
              ? AppColors.primaryGreen
              : pending
              ? const Color(0xFFC78300)
              : AppColors.greyText,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _DesignReservationActions extends StatelessWidget {
  const _DesignReservationActions({required this.onDetails, this.onCancel});

  final VoidCallback onDetails;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () =>
              showFeatureMessage(context, 'Rescheduling is a preview only.'),
          style: _actionStyle(),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_month_outlined, size: 17),
                SizedBox(width: 5),
                Text('Reschedule'),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: OutlinedButton(
          onPressed: onCancel ??
              () => showFeatureMessage(context, 'Cancellation is unavailable.'),
          style: _actionStyle(
            foregroundColor: AppColors.red,
            side: const BorderSide(color: Color(0xFFF2A8AE)),
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cancel_outlined, size: 17),
                SizedBox(width: 5),
                Text('Cancel'),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: FilledButton(
          onPressed: onDetails,
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 42),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            backgroundColor: AppColors.primaryGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('View Details'),
                SizedBox(width: 3),
                Icon(Icons.chevron_right_rounded, size: 19),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  static ButtonStyle _actionStyle({Color? foregroundColor, BorderSide? side}) =>
      OutlinedButton.styleFrom(
        minimumSize: const Size(0, 42),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        foregroundColor: foregroundColor ?? AppColors.darkText,
        side: side ?? const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      );
}


