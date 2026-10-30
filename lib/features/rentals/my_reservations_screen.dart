import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import 'rental_data.dart';
import 'rental_widgets.dart';
import 'reservation_data.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import 'reservation_screen.dart';
import 'rental_reviews_screen.dart';

class MyReservationsScreen extends StatefulWidget {
  const MyReservationsScreen({super.key});

  @override
  State<MyReservationsScreen> createState() => _MyReservationsScreenState();
}

class _MyReservationsScreenState extends State<MyReservationsScreen> {
  int _tab = 0;
  final _api = GreenRideApi();
  static const _tabs = ['upcoming', 'past', 'cancelled'];
  final _lists = List.generate(3, (_) => <_DesignReservationInfo>[]);
  final _counts = [0, 0, 0];
  final _pages = [0, 0, 0];
  final _lastPages = [1, 1, 1];
  final _generations = [0, 0, 0];
  final _loading = [false, false, false];
  final List<String?> _errors = [null, null, null];
  final _busy = <int>{};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void _refresh() {
    _loadReservations(_tab);
    if (_tab == 0) _loadReservations(1);
  }

  Future<void> _loadReservations(int tab, {bool more = false}) async {
    if (more && (_loading[tab] || _pages[tab] >= _lastPages[tab])) return;
    final generation = ++_generations[tab];
    setState(() {
      _loading[tab] = true;
      _errors[tab] = null;
    });
    try {
      final response = await _api.reservations(
        tab: _tabs[tab],
        page: more ? _pages[tab] + 1 : 1,
      );
      final raw = response['data'];
      if (raw is! List) {
        throw const ApiException(
          0,
          {},
          message: 'Unable to read reservations.',
        );
      }
      final parsed = raw
          .whereType<Map<String, dynamic>>()
          .map((value) => _DesignReservationInfo(ReservationData(value)))
          .toList();
      if (!mounted || generation != _generations[tab]) return;
      final meta = ReservationData.map(response['meta']);
      final counts = ReservationData.map(meta['counts']);
      AppDataStore.instance.reservationCounts = counts;
      setState(() {
        if (!more) _lists[tab].clear();
        final ids = _lists[tab].map((item) => item.id).toSet();
        _lists[tab].addAll(parsed.where((item) => !ids.contains(item.id)));
        _pages[tab] = (meta['current_page'] as num?)?.toInt() ?? 1;
        _lastPages[tab] = (meta['last_page'] as num?)?.toInt() ?? 1;
        for (var i = 0; i < 3; i++) {
          _counts[i] = (counts[_tabs[i]] as num?)?.toInt() ?? _lists[i].length;
        }
      });
    } on ApiException catch (error) {
      if (mounted && generation == _generations[tab]) {
        setState(
          () => _errors[tab] = error.message ?? 'Unable to load reservations.',
        );
      }
    } finally {
      if (mounted && generation == _generations[tab]) {
        setState(() => _loading[tab] = false);
      }
    }
  }

  Future<void> _openReservation(
    _DesignReservationInfo info, {
    bool reschedule = false,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReservationScreen(
          bike: info.bike,
          reservationId: info.id,
          reschedule: reschedule,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _cancelReservation(_DesignReservationInfo info) async {
    if (_busy.contains(info.id) || !info.reservation.canCancel) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: const Text('Cancel reservation?'),
          content: const Text(
            'This will release the bicycle for other riders.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep reservation'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancel reservation'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || _busy.contains(info.id)) return;
    setState(() => _busy.add(info.id));
    try {
      await _api.cancelReservation(info.id);
      AppDataStore.instance.upcomingReservationsData = null;
      AppDataStore.instance.cancelledReservationsData = null;
      if (mounted) {
        showFeatureMessage(context, 'Reservation cancelled.');
        _refresh();
      }
    } on ApiException catch (error) {
      if (mounted) {
        showFeatureMessage(
          context,
          error.message ?? 'Unable to cancel reservation.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(info.id));
    }
  }

  List<Widget> _section(int tab, String title) => [
    _DesignSectionHeading(
      title: title,
      onSeeAll: () {
        setState(() => _tab = tab);
        _loadReservations(
          tab,
          more: _pages[tab] > 0 && _pages[tab] < _lastPages[tab],
        );
      },
    ),
    const SizedBox(height: 13),
    if (_loading[tab])
      const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(),
        ),
      ),
    if (_errors[tab] != null)
      TextButton.icon(
        onPressed: () => _loadReservations(tab),
        icon: const Icon(Icons.refresh),
        label: Text(_errors[tab]!),
      ),
    if (!_loading[tab] && _errors[tab] == null && _lists[tab].isEmpty)
      GreenCard(
        child: Text(
          'No ${_tabs[tab]} reservations yet.',
          style: AppTextStyles.caption,
        ),
      ),
    for (final info in _lists[tab]) ...[
      _DesignReservationCard(
        info: info,
        upcoming: tab == 0,
        onDetails: () => _openReservation(info),
        onCancel: info.reservation.canCancel && !_busy.contains(info.id)
            ? () => _cancelReservation(info)
            : null,
        onReschedule: info.reservation.canCancel && !_busy.contains(info.id)
            ? () => _openReservation(info, reschedule: true)
            : null,
      ),
      const SizedBox(height: 15),
    ],
    if (_pages[tab] < _lastPages[tab] && !_loading[tab])
      TextButton(
        onPressed: () => _loadReservations(tab, more: true),
        child: const Text('Load more'),
      ),
  ];

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    children: [
      FeatureHeader(
        title: 'My Reservations',
        subtitle: 'Manage your bike reservations',
        trailing: IconButton(
          tooltip: 'Refresh reservations',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ),
      const SizedBox(height: 17),
      _DesignReservationTabBar(
        selected: _tab,
        counts: _counts,
        onSelected: (tab) {
          setState(() => _tab = tab);
          _loadReservations(tab);
        },
      ),
      const SizedBox(height: 24),
      if (_tab == 0) ..._section(0, 'Upcoming Reservations'),
      if (_tab == 0 || _tab == 1) ..._section(1, 'Past Reservations'),
      if (_tab == 2) ..._section(2, 'Cancelled Reservations'),
    ],
  );
}

class _DesignReservationInfo {
  const _DesignReservationInfo(this.reservation);
  final ReservationData reservation;
  int get id => reservation.id;
  RentalBike get bike => reservation.bike;
  String get status => reservation.statusLabel;
  String get provider => '${reservation.shop['name'] ?? ''}';
  String get location => '${reservation.shop['address'] ?? ''}';
  String get date => reservation.dateLabel;
  String get time => reservation.timeLabel;
  bool get favorite => bike.isFavorite;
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
  const _DesignReservationCard({
    required this.info,
    this.upcoming = false,
    this.onCancel,
    this.onReschedule,
    this.onDetails,
  });

  final _DesignReservationInfo info;
  final bool upcoming;
  final VoidCallback? onCancel;
  final VoidCallback? onReschedule;
  final VoidCallback? onDetails;

  void _openDetails(BuildContext context) => onDetails?.call();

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
            onReschedule: onReschedule,
          ),
        ],
        if (info.reservation.status == 'completed') Wrap(children: [
          RentalReviewsButton(id: info.bike.id!, name: info.bike.name),
          if (info.reservation.shop['id'] is num) RentalReviewsButton(
            id: (info.reservation.shop['id'] as num).toInt(),
            name: '${info.reservation.shop['name'] ?? 'Shop'}', shop: true),
        ]),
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
            RentalBikePhoto(bike: info.bike),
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
      Text(
        info.reservation.durationLabel,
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
  const _DesignReservationActions({
    required this.onDetails,
    this.onCancel,
    this.onReschedule,
  });

  final VoidCallback onDetails;
  final VoidCallback? onCancel;
  final VoidCallback? onReschedule;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: onReschedule,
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
          onPressed: onCancel,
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
        disabledForegroundColor: AppColors.greyText,
        side: side ?? const BorderSide(color: AppColors.lightBorder),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      );
}
