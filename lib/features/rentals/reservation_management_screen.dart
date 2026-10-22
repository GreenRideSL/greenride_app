import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../more/more_options_sheet.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import 'reservation_data.dart';
import 'rental_data.dart';
import 'rental_widgets.dart';

const _pageBackground = Color(0xFFF8FAF9);
const _headingColor = Color(0xFF101828);
const _mutedText = Color(0xFF8A98A8);
const _lineColor = Color(0xFFEDF0F2);
const _deepGreen = Color(0xFF08753D);

class ReservationManagementScreen extends StatefulWidget {
  const ReservationManagementScreen({super.key});

  @override
  State<ReservationManagementScreen> createState() =>
      _ReservationManagementScreenState();
}

class _ReservationManagementScreenState
    extends State<ReservationManagementScreen> {
  var _selectedTab = 0;
  final _api = GreenRideApi();
  final _lists = List.generate(3, (_) => <ReservationData>[]);
  final _counts = [0, 0, 0];
  final _pages = [0, 0, 0];
  final _lastPages = [1, 1, 1];
  final _generations = [0, 0, 0];
  final _loading = [false, false, false];
  final List<String?> _errors = [null, null, null];
  final _busy = <int>{};
  static const _tabs = ['pending', 'confirmed', 'completed'];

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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _refresh() {
    _load(_selectedTab);
    if (_selectedTab == 0) _load(1);
  }

  Future<void> _load(int tab, {bool more = false}) async {
    if (more && (_loading[tab] || _pages[tab] >= _lastPages[tab])) return;
    final generation = ++_generations[tab];
    setState(() {
      _loading[tab] = true;
      _errors[tab] = null;
    });
    try {
      final response = await _api.managedReservations(
        tab: _tabs[tab],
        page: more ? _pages[tab] + 1 : 1,
      );
      final data = response['data'];
      if (data is! List) {
        throw const ApiException(
          0,
          {},
          message: 'Unable to read reservations.',
        );
      }
      final records = data
          .whereType<Map<String, dynamic>>()
          .map(ReservationData.new)
          .toList();
      if (!mounted || generation != _generations[tab]) return;
      final meta = ReservationData.map(response['meta']);
      final counts = ReservationData.map(meta['counts']);
      AppDataStore.instance.managedReservationCounts = counts;
      setState(() {
        if (!more) _lists[tab].clear();
        final ids = _lists[tab].map((item) => item.id).toSet();
        _lists[tab].addAll(records.where((item) => !ids.contains(item.id)));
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

  String _actionLabel(String action) => switch (action) {
    'confirm' => 'Confirm reservation',
    'reject' => 'Reject reservation',
    'collect' => 'Record payment & handover',
    'complete' => 'Mark returned & complete',
    _ => 'Cancel reservation',
  };

  Future<void> _act(ReservationData reservation, String action) async {
    if (_busy.contains(reservation.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: Text('${_actionLabel(action)}?'),
          content: Text(
            action == 'collect'
                ? 'Confirm you have received ${reservation.totalLabel} at the shop and handed over ${reservation.bike.name}.'
                : action == 'complete'
                ? 'Confirm the bicycle has been returned to the shop.'
                : '${reservation.bike.name} - ${reservation.dateLabel}, ${reservation.timeLabel}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(_actionLabel(action)),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted || _busy.contains(reservation.id)) return;
    setState(() => _busy.add(reservation.id));
    try {
      await _api.reservationAction(reservation.id, action);
      if (mounted) {
        _showMessage('Reservation updated.');
        _refresh();
      }
    } on ApiException catch (error) {
      if (mounted) {
        _showMessage(error.message ?? 'Unable to update reservation.');
        _refresh();
      }
    } finally {
      if (mounted) setState(() => _busy.remove(reservation.id));
    }
  }

  Future<void> _open(ReservationData reservation) async {
    if (_busy.contains(reservation.id)) return;
    setState(() => _busy.add(reservation.id));
    ReservationData fresh;
    try {
      final response = await _api.reservation(reservation.id);
      fresh = ReservationData(
        ReservationData.map(
          ReservationData.map(response['data'])['reservation'],
        ),
      );
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message ?? 'Unable to load reservation.');
      return;
    } finally {
      if (mounted) setState(() => _busy.remove(reservation.id));
    }
    if (!mounted) return;
    final action = await showDialog<String>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: Text('Reservation #${fresh.id} - ${fresh.statusLabel}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fresh.bike.name),
                Text('${fresh.rider['name']}'),
                Text('${fresh.rider['phone']}'),
                Text('${fresh.rider['email']}'),
                const SizedBox(height: 12),
                Text(fresh.dateLabel),
                Text(fresh.timeLabel),
                Text('${fresh.durationLabel} - ${fresh.totalLabel}'),
                Text(fresh.paid ? 'Paid at pickup' : 'Payment due at pickup'),
                if (fresh.status == 'confirmed' &&
                    !fresh.actions.contains('collect'))
                  const Text(
                    'Handover becomes available at the scheduled pickup time.',
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            for (final action in fresh.actions)
              TextButton(
                onPressed: () => Navigator.pop(context, action),
                child: Text(_actionLabel(action)),
              ),
          ],
        ),
      ),
    );
    if (action != null && mounted) await _act(fresh, action);
  }

  void _onNavigationTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 4,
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
      backgroundColor: _pageBackground,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 4,
        onTap: _onNavigationTap,
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                const _ManagementHeader(),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    children: [
                      _ReservationTabs(
                        selected: _selectedTab,
                        newCount: _counts[0],
                        confirmedCount: _counts[1],
                        completedCount: _counts[2],
                        onSelected: (index) {
                          setState(() => _selectedTab = index);
                          _load(index);
                        },
                      ),
                      const SizedBox(height: 24),
                      if (_loading[_selectedTab])
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(),
                          ),
                        ),
                      if (_errors[_selectedTab] != null)
                        TextButton.icon(
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh),
                          label: Text(_errors[_selectedTab]!),
                        ),
                      if (_selectedTab == 0)
                        _NewRequestsContent(
                          requests: _lists[0],
                          reserved: _lists[1],
                          busy: _busy,
                          onReject: (item) => _act(item, 'reject'),
                          onConfirm: (item) => _act(item, 'confirm'),
                          onOpen: _open,
                          onSeeAll: () =>
                              _load(0, more: _pages[0] < _lastPages[0]),
                          onReservedSeeAll: () =>
                              setState(() => _selectedTab = 1),
                        )
                      else
                        _StatusReservationsContent(
                          completed: _selectedTab == 2,
                          reservations: _lists[_selectedTab],
                          onOpen: _open,
                          onSeeAll: () => _load(
                            _selectedTab,
                            more:
                                _pages[_selectedTab] < _lastPages[_selectedTab],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ManagementHeader extends StatelessWidget {
  const _ManagementHeader();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 86,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Positioned(
          left: 12,
          child: IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Back',
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 23,
              color: _headingColor,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 62),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Reservation Management',
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    color: _headingColor,
                    fontSize: 22,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Text(
                  'Manage bike booking requests',
                  softWrap: false,
                  style: TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 14,
                    height: 1.1,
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

class _ReservationTabs extends StatelessWidget {
  const _ReservationTabs({
    required this.selected,
    required this.newCount,
    required this.confirmedCount,
    required this.completedCount,
    required this.onSelected,
  });

  final int selected;
  final int newCount;
  final int confirmedCount;
  final int completedCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      'New ($newCount)',
      'Confirmed ($confirmedCount)',
      'Completed ($completedCount)',
    ];

    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFE2E7E4)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: InkWell(
                onTap: () => onSelected(index),
                borderRadius: BorderRadius.circular(24),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: selected == index
                        ? const Color(0xFFD8F8E5)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[index],
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        color: selected == index
                            ? _deepGreen
                            : const Color(0xFF667085),
                        fontSize: 14,
                        fontWeight: selected == index
                            ? FontWeight.w700
                            : FontWeight.w500,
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
}

class _NewRequestsContent extends StatelessWidget {
  const _NewRequestsContent({
    required this.requests,
    required this.reserved,
    required this.busy,
    required this.onOpen,
    required this.onReject,
    required this.onConfirm,
    required this.onSeeAll,
    required this.onReservedSeeAll,
  });

  final List<_BookingRequest> requests;
  final List<_ReservedBike> reserved;
  final Set<int> busy;
  final ValueChanged<ReservationData> onOpen;
  final ValueChanged<_BookingRequest> onReject;
  final ValueChanged<_BookingRequest> onConfirm;
  final VoidCallback onSeeAll;
  final VoidCallback onReservedSeeAll;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionHeading(title: 'New Requests', onSeeAll: onSeeAll),
      const SizedBox(height: 16),
      if (requests.isEmpty)
        const _EmptyRequestsCard()
      else
        for (var index = 0; index < requests.length; index++) ...[
          _BookingRequestCard(
            request: requests[index],
            onOpen: () => onOpen(requests[index]),
            onReject: busy.contains(requests[index].id)
                ? null
                : () => onReject(requests[index]),
            onConfirm: busy.contains(requests[index].id)
                ? null
                : () => onConfirm(requests[index]),
          ),
          if (index != requests.length - 1) const SizedBox(height: 16),
        ],
      const SizedBox(height: 32),
      _SectionHeading(title: 'Reserved Bikes', onSeeAll: onReservedSeeAll),
      const SizedBox(height: 16),
      if (reserved.isEmpty)
        const _EmptyRequestsCard(message: 'No confirmed reservations'),
      for (var index = 0; index < reserved.length; index++) ...[
        _ReservedBikeCard(
          info: reserved[index],
          onTap: () => onOpen(reserved[index]),
        ),
        if (index != reserved.length - 1) const SizedBox(height: 14),
      ],
    ],
  );
}

class _StatusReservationsContent extends StatelessWidget {
  const _StatusReservationsContent({
    required this.completed,
    required this.reservations,
    required this.onOpen,
    required this.onSeeAll,
  });
  final bool completed;
  final List<ReservationData> reservations;
  final ValueChanged<ReservationData> onOpen;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SectionHeading(
        title: completed ? 'Completed Reservations' : 'Confirmed Reservations',
        onSeeAll: onSeeAll,
      ),
      const SizedBox(height: 16),
      if (reservations.isEmpty)
        _EmptyRequestsCard(
          message: completed
              ? 'No completed reservations'
              : 'No confirmed reservations',
        ),
      for (final info in reservations) ...[
        _ReservedBikeCard(info: info, onTap: () => onOpen(info)),
        const SizedBox(height: 14),
      ],
    ],
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            softWrap: false,
            style: const TextStyle(
              color: _headingColor,
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ),
      ),
      if (onSeeAll != null)
        TextButton(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: _deepGreen,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'See All',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, size: 21),
            ],
          ),
        ),
    ],
  );
}

class _BookingRequestCard extends StatelessWidget {
  const _BookingRequestCard({
    required this.request,
    required this.onOpen,
    required this.onReject,
    required this.onConfirm,
  });

  final _BookingRequest request;
  final VoidCallback onOpen;
  final VoidCallback? onReject;
  final VoidCallback? onConfirm;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onOpen,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BikeImage(
                bike: request.bike,
                type: request.type,
                electric: request.electric,
                width: 109,
                height: 108,
              ),
              const SizedBox(width: 16),
              Expanded(child: _RequestBikeDetails(request: request)),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: _lineColor),
          const SizedBox(height: 13),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 11,
                child: _RequestFact(
                  icon: Icons.person_outline_rounded,
                  title: request.riderName,
                  subtitle: 'Rider',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 14,
                child: _RequestFact(
                  icon: Icons.calendar_today_outlined,
                  title: request.date,
                  subtitle: '${request.time}\n${request.durationLabel}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 9,
                child: _RequestFact(
                  icon: Icons.sell_outlined,
                  title: request.totalLabel,
                  subtitle: 'Total Amount',
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          LayoutBuilder(
            builder: (context, constraints) {
              final requested = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: _mutedText,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        request.requestedAgo,
                        softWrap: false,
                        style: const TextStyle(
                          color: _mutedText,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ],
              );
              final actions = SizedBox(
                width: constraints.maxWidth.clamp(0.0, 300.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _RequestButton(
                        label: '× Reject',
                        color: const Color(0xFFE34A52),
                        outlined: true,
                        onPressed: onReject,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _RequestButton(
                        label: '✓ Confirm',
                        color: _deepGreen,
                        onPressed: onConfirm,
                      ),
                    ),
                  ],
                ),
              );

              if (constraints.maxWidth < 390) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    requested,
                    const SizedBox(height: 12),
                    Align(alignment: Alignment.centerRight, child: actions),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: requested),
                  const SizedBox(width: 8),
                  actions,
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _RequestBikeDetails extends StatelessWidget {
  const _RequestBikeDetails({required this.request});

  final _BookingRequest request;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _BikeNameAndStatus(
        name: request.bikeName,
        status: const _StatusPill(
          label: 'New Request',
          type: _StatusType.newRequest,
        ),
      ),
      const SizedBox(height: 10),
      _RatingLine(rating: request.rating, reviews: request.reviews),
      const SizedBox(height: 8),
      _IconTextLine(icon: Icons.directions_bike_rounded, text: request.hub),
      const SizedBox(height: 7),
      _IconTextLine(
        icon: Icons.location_on_outlined,
        text: request.location,
        muted: true,
      ),
    ],
  );
}

class _RequestFact extends StatelessWidget {
  const _RequestFact({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(icon, size: 17, color: _mutedText),
      ),
      const SizedBox(width: 7),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                softWrap: false,
                style: const TextStyle(
                  color: _headingColor,
                  fontSize: 12.5,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                subtitle,
                softWrap: false,
                style: const TextStyle(
                  color: _mutedText,
                  fontSize: 11.5,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RequestButton extends StatelessWidget {
  const _RequestButton({
    required this.label,
    required this.color,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 37,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: outlined ? color : AppColors.white,
        backgroundColor: outlined ? AppColors.white : color,
        side: BorderSide(color: color),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    ),
  );
}

class _ReservedBikeCard extends StatelessWidget {
  const _ReservedBikeCard({required this.info, required this.onTap});

  final _ReservedBike info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Ink(
      padding: const EdgeInsets.fromLTRB(16, 16, 13, 16),
      decoration: _cardDecoration,
      child: Row(
        children: [
          _BikeImage(
            bike: info.bike,
            type: info.type,
            electric: info.electric,
            width: 92,
            height: 92,
            compactBadge: true,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BikeNameAndStatus(
                  name: info.bikeName,
                  status: _StatusPill(
                    label: info.statusLabel,
                    type: info.completed
                        ? _StatusType.completed
                        : _StatusType.confirmed,
                  ),
                ),
                const SizedBox(height: 6),
                _RatingLine(rating: info.rating, reviews: info.reviews),
                const SizedBox(height: 6),
                _IconTextLine(
                  icon: Icons.directions_bike_rounded,
                  text: '${info.hub}  •  ${info.location}',
                ),
                const SizedBox(height: 7),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: _CompactScheduleLine(
                        icon: Icons.calendar_today_outlined,
                        text: info.date,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 10,
                      child: _CompactScheduleLine(
                        icon: Icons.schedule_rounded,
                        text: info.time,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${info.durationLabel} - ${info.totalLabel}',
                    softWrap: false,
                    style: const TextStyle(color: _mutedText, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          const Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFFCBD2D9),
            size: 25,
          ),
        ],
      ),
    ),
  );
}

class _BikeNameAndStatus extends StatelessWidget {
  const _BikeNameAndStatus({required this.name, required this.status});
  final String name;
  final Widget status;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final title = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          name,
          softWrap: false,
          style: const TextStyle(
            color: _headingColor,
            fontSize: 16.5,
            height: 1.15,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      if (constraints.maxWidth < 190) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            title,
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: status),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: 7),
          status,
        ],
      );
    },
  );
}

class _BikeImage extends StatelessWidget {
  const _BikeImage({
    required this.bike,
    required this.type,
    required this.electric,
    required this.width,
    required this.height,
    this.compactBadge = false,
  });

  final RentalBike bike;
  final String type;
  final bool electric;
  final double width;
  final double height;
  final bool compactBadge;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(12),
    child: SizedBox(
      width: width,
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RentalBikePhoto(bike: bike),
          Positioned(
            left: 7,
            top: 7,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compactBadge ? 6 : 8,
                vertical: compactBadge ? 4 : 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xF2FFFFFF),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    electric
                        ? Icons.bolt_rounded
                        : Icons.change_history_rounded,
                    color: _deepGreen,
                    size: compactBadge ? 10 : 13,
                  ),
                  SizedBox(width: compactBadge ? 2 : 3),
                  Text(
                    type,
                    style: TextStyle(
                      color: _deepGreen,
                      fontSize: compactBadge ? 9 : 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _RatingLine extends StatelessWidget {
  const _RatingLine({required this.rating, required this.reviews});

  final String rating;
  final int reviews;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.star_rounded, color: Color(0xFFF7B500), size: 17),
      const SizedBox(width: 2),
      Text(
        rating,
        style: const TextStyle(
          color: _headingColor,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      const SizedBox(width: 4),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '($reviews reviews)',
            softWrap: false,
            style: const TextStyle(color: _mutedText, fontSize: 11.5),
          ),
        ),
      ),
    ],
  );
}

class _IconTextLine extends StatelessWidget {
  const _IconTextLine({
    required this.icon,
    required this.text,
    this.muted = false,
  });

  final IconData icon;
  final String text;
  final bool muted;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 15, color: muted ? _mutedText : const Color(0xFF12935A)),
      const SizedBox(width: 5),
      Expanded(
        child: Text(
          text,
          softWrap: true,
          style: TextStyle(
            color: muted ? _mutedText : const Color(0xFF536273),
            fontSize: 11.5,
            height: 1.25,
          ),
        ),
      ),
    ],
  );
}

class _CompactScheduleLine extends StatelessWidget {
  const _CompactScheduleLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 15, color: _mutedText),
      const SizedBox(width: 5),
      Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(
              color: _mutedText,
              fontSize: 11.5,
              height: 1.25,
            ),
          ),
        ),
      ),
    ],
  );
}

enum _StatusType { newRequest, confirmed, completed }

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.type});

  final String label;
  final _StatusType type;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (type) {
      _StatusType.newRequest => (
        const Color(0xFFFFF4C7),
        const Color(0xFFC57914),
      ),
      _StatusType.confirmed => (
        const Color(0xFFDCF8E7),
        const Color(0xFF17834A),
      ),
      _StatusType.completed => (
        const Color(0xFFDDF3FC),
        const Color(0xFF287DA0),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          softWrap: false,
          style: TextStyle(
            color: foreground,
            fontSize: 10.5,
            height: 1,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _EmptyRequestsCard extends StatelessWidget {
  const _EmptyRequestsCard({this.message = 'No new requests'});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    decoration: _cardDecoration,
    child: Column(
      children: [
        const Icon(Icons.event_available_rounded, color: _deepGreen, size: 34),
        SizedBox(height: 9),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Text(
            message,
            softWrap: false,
            style: TextStyle(
              color: _headingColor,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );
}

const _cardDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFEDF0EE))),
  boxShadow: [
    BoxShadow(color: Color(0x0A101828), blurRadius: 12, offset: Offset(0, 4)),
  ],
);

typedef _BookingRequest = ReservationData;
typedef _ReservedBike = ReservationData;

extension _ManagementReservation on ReservationData {
  String get bikeName => bike.name;
  String get type => bike.type;
  bool get electric => type.toLowerCase() == 'electric';
  String get rating => bike.rating;
  int get reviews => int.tryParse(bike.reviews) ?? 0;
  String get hub => '${shop['name'] ?? ''}';
  String get location => '${shop['address'] ?? ''}';
  String get riderName => '${rider['name'] ?? ''}';
  String get date => dateLabel;
  String get time => timeLabel;
  String get requestedAgo {
    final created = DateTime.tryParse('${raw['created_at']}')?.toLocal();
    if (created == null) return '';
    final minutes = DateTime.now().difference(created).inMinutes;
    return minutes < 1
        ? 'Requested just now'
        : minutes < 60
        ? 'Requested $minutes min ago'
        : 'Requested ${ReservationData.formatDate(created)}';
  }

  bool get completed => status == 'completed';
}
