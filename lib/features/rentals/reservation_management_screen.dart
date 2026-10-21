import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../more/more_options_sheet.dart';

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
  late final List<_BookingRequest> _requests = List.of(_initialRequests);

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _reject(_BookingRequest request) {
    setState(() => _requests.remove(request));
    _showMessage('${request.riderName}\'s request was rejected.');
  }

  void _confirm(_BookingRequest request) {
    setState(() => _requests.remove(request));
    _showMessage('${request.bikeName} reservation confirmed.');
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
                _ManagementHeader(
                  onNotifications: () =>
                      _showMessage('You have 1 new reservation request.'),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                    children: [
                      _ReservationTabs(
                        selected: _selectedTab,
                        newCount: _requests.length + 1,
                        onSelected: (index) =>
                            setState(() => _selectedTab = index),
                      ),
                      const SizedBox(height: 24),
                      if (_selectedTab == 0)
                        _NewRequestsContent(
                          requests: _requests,
                          onReject: _reject,
                          onConfirm: _confirm,
                          onSeeAll: () => _showMessage(
                            'All new reservation requests are shown.',
                          ),
                          onReservedSeeAll: () =>
                              setState(() => _selectedTab = 1),
                        )
                      else
                        _StatusReservationsContent(
                          completed: _selectedTab == 2,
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
  const _ManagementHeader({required this.onNotifications});

  final VoidCallback onNotifications;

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
              Text(
                'Manage bike booking requests',
                maxLines: 1,
                style: TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 14,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 16,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: onNotifications,
                tooltip: 'Notifications',
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  size: 27,
                  color: _headingColor,
                ),
              ),
              const Positioned(
                right: 8,
                top: 8,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF0FA66A),
                    shape: BoxShape.circle,
                    border: Border.fromBorderSide(
                      BorderSide(color: AppColors.white, width: 2),
                    ),
                  ),
                  child: SizedBox(width: 11, height: 11),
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
    required this.onSelected,
  });

  final int selected;
  final int newCount;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      'New ($newCount)',
      'Confirmed (8)',
      'Completed (14)',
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
    required this.onReject,
    required this.onConfirm,
    required this.onSeeAll,
    required this.onReservedSeeAll,
  });

  final List<_BookingRequest> requests;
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
            onReject: () => onReject(requests[index]),
            onConfirm: () => onConfirm(requests[index]),
          ),
          if (index != requests.length - 1) const SizedBox(height: 16),
        ],
      const SizedBox(height: 32),
      _SectionHeading(title: 'Reserved Bikes', onSeeAll: onReservedSeeAll),
      const SizedBox(height: 16),
      for (var index = 0; index < _reservedBikes.length; index++) ...[
        _ReservedBikeCard(info: _reservedBikes[index]),
        if (index != _reservedBikes.length - 1) const SizedBox(height: 14),
      ],
    ],
  );
}

class _StatusReservationsContent extends StatelessWidget {
  const _StatusReservationsContent({required this.completed});

  final bool completed;

  @override
  Widget build(BuildContext context) {
    final reservations = _reservedBikes
        .where((item) => item.completed == completed)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionHeading(
          title: completed
              ? 'Completed Reservations'
              : 'Confirmed Reservations',
        ),
        const SizedBox(height: 16),
        for (var index = 0; index < reservations.length; index++) ...[
          _ReservedBikeCard(info: reservations[index]),
          if (index != reservations.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: _headingColor,
            fontSize: 20,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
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
    required this.onReject,
    required this.onConfirm,
  });

  final _BookingRequest request;
  final VoidCallback onReject;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
    decoration: _cardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BikeImage(
              asset: request.imageAsset,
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
                subtitle: '${request.time}\n3 hours',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 9,
              child: _RequestFact(
                icon: Icons.sell_outlined,
                title: '${AppConfig.currencyCode} 45.00',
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
                const Icon(Icons.schedule_rounded, size: 18, color: _mutedText),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    request.requestedAgo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _mutedText, fontSize: 12.5),
                  ),
                ),
              ],
            );
            final actions = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RequestButton(
                  label: '× Reject',
                  color: const Color(0xFFE34A52),
                  outlined: true,
                  onPressed: onReject,
                ),
                const SizedBox(width: 10),
                _RequestButton(
                  label: '✓ Confirm',
                  color: _deepGreen,
                  onPressed: onConfirm,
                ),
              ],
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
  );
}

class _RequestBikeDetails extends StatelessWidget {
  const _RequestBikeDetails({required this.request});

  final _BookingRequest request;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              request.bikeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _headingColor,
                fontSize: 17,
                height: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const _StatusPill(label: 'New Request', type: _StatusType.newRequest),
        ],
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
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _headingColor,
                fontSize: 12.5,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _mutedText,
                fontSize: 11.5,
                height: 1.25,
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
  final VoidCallback onPressed;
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
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

class _ReservedBikeCard extends StatelessWidget {
  const _ReservedBikeCard({required this.info});

  final _ReservedBike info;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${info.bikeName} details opened.')),
      ),
    borderRadius: BorderRadius.circular(18),
    child: Ink(
      padding: const EdgeInsets.fromLTRB(16, 16, 13, 16),
      decoration: _cardDecoration,
      child: Row(
        children: [
          _BikeImage(
            asset: info.imageAsset,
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
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        info.bikeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _headingColor,
                          fontSize: 16.5,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    _StatusPill(
                      label: info.completed ? 'Completed' : 'Confirmed',
                      type: info.completed
                          ? _StatusType.completed
                          : _StatusType.confirmed,
                    ),
                  ],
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
                const Text(
                  '3 hours • ${AppConfig.currencyCode} 45.00',
                  style: TextStyle(color: _mutedText, fontSize: 11.5),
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

class _BikeImage extends StatelessWidget {
  const _BikeImage({
    required this.asset,
    required this.type,
    required this.electric,
    required this.width,
    required this.height,
    this.compactBadge = false,
  });

  final String asset;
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
          Image.asset(asset, fit: BoxFit.cover),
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
        child: Text(
          '($reviews reviews)',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _mutedText, fontSize: 11.5),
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
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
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
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          color: foreground,
          fontSize: 10.5,
          height: 1,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _EmptyRequestsCard extends StatelessWidget {
  const _EmptyRequestsCard();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
    decoration: _cardDecoration,
    child: const Column(
      children: [
        Icon(Icons.event_available_rounded, color: _deepGreen, size: 34),
        SizedBox(height: 9),
        Text(
          'No new requests',
          style: TextStyle(
            color: _headingColor,
            fontSize: 15,
            fontWeight: FontWeight.w700,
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

class _BookingRequest {
  const _BookingRequest({
    required this.bikeName,
    required this.imageAsset,
    required this.type,
    required this.electric,
    required this.rating,
    required this.reviews,
    required this.hub,
    required this.location,
    required this.riderName,
    required this.date,
    required this.time,
    required this.requestedAgo,
  });

  final String bikeName;
  final String imageAsset;
  final String type;
  final bool electric;
  final String rating;
  final int reviews;
  final String hub;
  final String location;
  final String riderName;
  final String date;
  final String time;
  final String requestedAgo;
}

class _ReservedBike {
  const _ReservedBike({
    required this.bikeName,
    required this.imageAsset,
    required this.type,
    required this.electric,
    required this.rating,
    required this.reviews,
    required this.hub,
    required this.location,
    required this.date,
    required this.time,
    this.completed = false,
  });

  final String bikeName;
  final String imageAsset;
  final String type;
  final bool electric;
  final String rating;
  final int reviews;
  final String hub;
  final String location;
  final String date;
  final String time;
  final bool completed;
}

const _initialRequests = <_BookingRequest>[
  _BookingRequest(
    bikeName: 'EcoCruiser V2',
    imageAsset: AppAssets.ecoCruiserBike,
    type: 'Electric',
    electric: true,
    rating: '4.9',
    reviews: 128,
    hub: 'GreenRide City Hub',
    location: 'Colombo 03',
    riderName: 'Kasun Perera',
    date: 'Tue, Apr 16, 2024',
    time: '10:00 AM - 1:00 PM',
    requestedAgo: 'Requested 12 min ago',
  ),
  _BookingRequest(
    bikeName: 'AeroSprint Pro',
    imageAsset: AppAssets.aeroSprintBike,
    type: 'Road',
    electric: false,
    rating: '4.7',
    reviews: 85,
    hub: 'GreenRide Mall Hub',
    location: 'Colombo 07',
    riderName: 'Malee Perera',
    date: 'Sat, Apr 20, 2024',
    time: '2:00 PM - 5:00 PM',
    requestedAgo: 'Requested just now',
  ),
];

const _reservedBikes = <_ReservedBike>[
  _ReservedBike(
    bikeName: 'TrailBlazer X',
    imageAsset: AppAssets.trailBlazerBike,
    type: 'Mountain',
    electric: false,
    rating: '4.8',
    reviews: 210,
    hub: 'GreenRide Park Hub',
    location: 'Colombo 05',
    date: 'Sun, Apr 7, 2024',
    time: '9:00 AM - 12:00 PM',
  ),
  _ReservedBike(
    bikeName: 'EcoCruiser V2',
    imageAsset: AppAssets.ecoCruiserBike,
    type: 'Electric',
    electric: true,
    rating: '4.9',
    reviews: 128,
    hub: 'GreenRide City Hub',
    location: 'Colombo 03',
    date: 'Mon, Apr 25, 2024',
    time: '1:00 PM - 4:00 PM',
  ),
  _ReservedBike(
    bikeName: 'VoltRider 500',
    imageAsset: AppAssets.trailBlazerBike,
    type: 'Electric',
    electric: true,
    rating: '4.6',
    reviews: 64,
    hub: 'GreenRide Central Hub',
    location: 'Colombo 10',
    date: 'Tue, Mar 16, 2024',
    time: '4:00 PM - 7:00 PM',
    completed: true,
  ),
];
