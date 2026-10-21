import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/app_assets.dart';
import '../../core/config/app_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import 'my_reservations_screen.dart';
import 'rental_data.dart';
import '../../services/greenride_api.dart';

/// Reservation form matching the GreenRide reservation design.
class ReservationScreen extends StatefulWidget {
  const ReservationScreen({super.key, this.bike = ecoCruiser, this.reservationId});

  final RentalBike bike;
  final int? reservationId;

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final _api = GreenRideApi();
  final _storage = const FlutterSecureStorage();
  bool _favorite = false;
  DateTime _pickupDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _pickupTime = const TimeOfDay(hour: 10, minute: 0);
  TimeOfDay _returnTime = const TimeOfDay(hour: 13, minute: 0);
  int _duration = 3;
  String _riderName = 'Kasun Perera';
  String _riderEmail = 'kasun@example.com';
  String _riderPhone = '+94 71 555 1234';
  bool _sending = false;
  Map<String, dynamic>? _quote;

  @override
  void initState() {
    super.initState();
    _loadReservation();
  }

  Future<void> _loadReservation() async {
    if (widget.reservationId == null) return;
    try {
      await _api.reservation(widget.reservationId!);
    } on ApiException {
      // The booking form remains usable when a reservation detail is unavailable.
    }
  }

  String get _requestKey => 'greenride.reservation_request.${widget.bike.id}';

  Future<String> _requestId() async {
    final existing = await _storage.read(key: _requestKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final value = _uuid();
    await _storage.write(key: _requestKey, value: value);
    return value;
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  String _formatDate(DateTime date) {
    const weekdays = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = <String>[
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} '
        '${date.day}, ${date.year}';
  }

  String _formatTime(TimeOfDay time) =>
      MaterialLocalizations.of(context)
          .formatTimeOfDay(time, alwaysUse24HourFormat: false);

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _pickupDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (selected != null && mounted) {
      setState(() { _pickupDate = selected; _quote = null; });
    }
  }

  Future<void> _pickTime({required bool pickup}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: pickup ? _pickupTime : _returnTime,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (pickup) {
        _pickupTime = selected;
      } else {
        _returnTime = selected;
      }
      _quote = null;
    });
  }

  Future<void> _pickDuration() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text(
                'Select duration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            for (var hours = 1; hours <= 8; hours++)
              ListTile(
                leading: const Icon(Icons.hourglass_empty_rounded),
                title: Text('$hours ${hours == 1 ? 'hour' : 'hours'}'),
                trailing: hours == _duration
                    ? const Icon(Icons.check_rounded)
                    : null,
                onTap: () => Navigator.of(context).pop(hours),
              ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() { _duration = selected; _quote = null; });
    }
  }

  Future<void> _editRider() async {
    final nameController = TextEditingController(text: _riderName);
    final emailController = TextEditingController(text: _riderEmail);
    final phoneController = TextEditingController(text: _riderPhone);
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit rider details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _riderName = nameController.text.trim();
        _riderEmail = emailController.text.trim();
        _riderPhone = phoneController.text.trim();
      });
    }
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
  }

  DateTime get _startsAt => DateTime(
    _pickupDate.year,
    _pickupDate.month,
    _pickupDate.day,
    _pickupTime.hour,
    _pickupTime.minute,
  ).toUtc();

  Future<void> _requestQuote() async {
    if (_sending || widget.bike.id == null) {
      showFeatureMessage(context, 'This bike is not available from the API yet.');
      return;
    }
    setState(() => _sending = true);
    try {
      final response = await _api.rentalQuote({
        'bike_id': widget.bike.id,
        'starts_at': _startsAt.toIso8601String(),
        'ends_at': _startsAt.add(Duration(hours: _duration)).toIso8601String(),
      });
      final data = response['data'];
      final quote = data is Map<String, dynamic> && data['quote'] is Map<String, dynamic>
          ? data['quote'] as Map<String, dynamic>
          : data is Map<String, dynamic>
              ? data
              : null;
      if (quote == null || quote['id'] is! num) {
        throw const ApiException(409, {}, message: 'The quote was unavailable.');
      }
      if (mounted) setState(() => _quote = quote);
    } on ApiException catch (error) {
      if (mounted) showFeatureMessage(context, error.message ?? 'Unable to get a rental quote.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendRequest() async {
    if (_quote == null) {
      await _requestQuote();
      return;
    }
    if (_sending || widget.bike.id == null) return;
    setState(() => _sending = true);
    try {
      await _api.createReservation({
        'client_request_id': await _requestId(),
        'quote_id': _quote!['id'],
        'rider': {
          'name': _riderName,
          'email': _riderEmail,
          'phone': _riderPhone,
        },
      });
      await _storage.delete(key: _requestKey);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MyReservationsScreen()),
      );
    } on ApiException catch (error) {
      if (mounted) showFeatureMessage(context, error.message ?? 'Unable to send reservation request.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
  Future<void> _toggleFavorite() async {
    final next = !_favorite;
    setState(() => _favorite = next);
    if (widget.bike.id == null) return;
    try {
      await _api.setBikeFavorite(widget.bike.id!, next);
    } on ApiException {
      if (mounted) setState(() => _favorite = !next);
    }
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    showNavigation: false,
    backgroundColor: AppColors.background,
    bottomAction: SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.white,
          border: Border(top: BorderSide(color: AppColors.lightBorder)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  foregroundColor: AppColors.darkText,
                  side: const BorderSide(color: AppColors.lightBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _sendRequest,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 52),
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: AppColors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(17),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
        child: FittedBox(
                  fit: BoxFit.scaleDown,
          child: Text(
            _quote == null ? 'Get Server Quote' : 'Send Reservation Request',
          ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    children: [
      FeatureHeader(
        title: 'Reservation',
        trailing: IconButton(
          tooltip: 'Favorite bike',
          onPressed: _toggleFavorite,
          icon: Icon(
            _favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: AppColors.primaryGreen,
            size: 27,
          ),
        ),
      ),
      const SizedBox(height: 13),
      ReservationBikeCard(bike: widget.bike),
      const SizedBox(height: 24),
      const _ReservationSectionHeading(
        icon: Icons.calendar_month_outlined,
        title: 'Rental Schedule',
      ),
      const SizedBox(height: 13),
      RentalScheduleCard(
        pickupDate: _formatDate(_pickupDate),
        pickupTime: _formatTime(_pickupTime),
        duration: '$_duration ${_duration == 1 ? 'hour' : 'hours'}',
        returnTime: _formatTime(_returnTime),
        onPickupDateTap: _pickDate,
        onPickupTimeTap: () => _pickTime(pickup: true),
        onDurationTap: _pickDuration,
        onReturnTimeTap: () => _pickTime(pickup: false),
      ),
      const SizedBox(height: 22),
      const PickupDetailsCard(),
      const SizedBox(height: 22),
      RiderDetailsCard(
        name: _riderName,
        email: _riderEmail,
        phone: _riderPhone,
        onEdit: _editRider,
      ),
      const SizedBox(height: 22),
      ReservationSummaryCard(bike: widget.bike, duration: _duration),
      if (_quote != null) ...[
        const SizedBox(height: 14),
        _ServerQuoteCard(quote: _quote!),
      ],
      const SizedBox(height: 22),
      const InformationBanner(),
      const SizedBox(height: 12),
    ],
  );
}

class _ServerQuoteCard extends StatelessWidget {
  const _ServerQuoteCard({required this.quote});

  final Map<String, dynamic> quote;

  @override
  Widget build(BuildContext context) {
    final total = quote['total_minor'] as num?;
    final currency = quote['currency'] as String? ?? AppConfig.currencyCode;
    final expires = quote['expires_at'] as String?;
    return GreenCard(
      color: AppColors.lightGreen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Server quote', style: AppTextStyles.sectionTitle),
          const SizedBox(height: 6),
          Text(
            total == null
                ? 'Pricing is not configured for this bike yet.'
                : 'Total: $currency ${(total / 100).toStringAsFixed(2)}',
            style: AppTextStyles.body,
          ),
          if (expires != null) ...[
            const SizedBox(height: 4),
            Text('Expires: ${expires.replaceFirst('T', ' ').split('.').first}', style: AppTextStyles.caption),
          ],
        ],
      ),
    );
  }
}

class ReservationBikeCard extends StatelessWidget {
  const ReservationBikeCard({super.key, required this.bike});

  final RentalBike bike;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(16),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final imageWidth = (constraints.maxWidth * .48).clamp(98.0, 182.0);
        final imageHeight = imageWidth * .77;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: imageWidth,
              height: imageHeight,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.scale(
                      scale: 1.12,
                      child: Image.asset(
                        bike.name == ecoCruiser.name
                            ? AppAssets.ecoCruiserHero
                            : bike.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: AppColors.lightGreen,
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.pedal_bike_rounded,
                            color: AppColors.primaryGreen,
                            size: 46,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      top: 12,
                      child: _ReservationElectricBadge(label: bike.type),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 17),
            Expanded(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: imageHeight),
                child: _ReservationBikeSummary(bike: bike),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ReservationElectricBadge extends StatelessWidget {
  const _ReservationElectricBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.mutedGreen),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.bolt_rounded, size: 16, color: AppColors.primaryGreen),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.primaryGreen,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ],
    ),
  );
}

class _ReservationBikeSummary extends StatelessWidget {
  const _ReservationBikeSummary({required this.bike});

  final RentalBike bike;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        bike.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.darkText,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
      const SizedBox(height: 7),
      Row(
        children: [
          const Icon(Icons.star_rounded, color: AppColors.orange, size: 18),
          const SizedBox(width: 4),
          Text(
            bike.rating,
            style: const TextStyle(
              color: AppColors.darkText,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '(${bike.reviews} reviews)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.greyText, fontSize: 13),
            ),
          ),
        ],
      ),
      const SizedBox(height: 9),
      Row(
        children: [
          const CircleAvatar(
            radius: 12,
            backgroundColor: AppColors.primaryGreen,
            child: Icon(
              Icons.pedal_bike_rounded,
              color: AppColors.white,
              size: 14,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'GreenRide City Hub',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      const Row(
        children: [
          Icon(Icons.location_on_outlined, color: AppColors.greyText, size: 16),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              'Colombo 03',
              style: TextStyle(color: AppColors.greyText, fontSize: 13),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.bottomRight,
        child: RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: bike.priceLabel,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const TextSpan(
                text: '/hr',
                style: TextStyle(
                  color: AppColors.greyText,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

class RentalScheduleCard extends StatelessWidget {
  const RentalScheduleCard({
    super.key,
    required this.pickupDate,
    required this.pickupTime,
    required this.duration,
    required this.returnTime,
    required this.onPickupDateTap,
    required this.onPickupTimeTap,
    required this.onDurationTap,
    required this.onReturnTimeTap,
  });

  final String pickupDate;
  final String pickupTime;
  final String duration;
  final String returnTime;
  final VoidCallback onPickupDateTap;
  final VoidCallback onPickupTimeTap;
  final VoidCallback onDurationTap;
  final VoidCallback onReturnTimeTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      final items = <_ReservationScheduleItem>[
        _ReservationScheduleItem(
          icon: Icons.calendar_month_outlined,
          label: 'Pickup Date',
          value: pickupDate,
          onTap: onPickupDateTap,
        ),
        _ReservationScheduleItem(
          icon: Icons.schedule_outlined,
          label: 'Pickup Time',
          value: pickupTime,
          onTap: onPickupTimeTap,
        ),
        _ReservationScheduleItem(
          icon: Icons.hourglass_empty_rounded,
          label: 'Duration',
          value: duration,
          onTap: onDurationTap,
        ),
        _ReservationScheduleItem(
          icon: Icons.schedule_outlined,
          label: 'Return Time',
          value: returnTime,
          onTap: onReturnTimeTap,
        ),
      ];
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final item in items)
            SizedBox(
              width: width,
              child: _ReservationScheduleTile(item: item),
            ),
        ],
      );
    },
  );
}

class _ReservationScheduleItem {
  const _ReservationScheduleItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
}

class _ReservationScheduleTile extends StatelessWidget {
  const _ReservationScheduleTile({required this.item});

  final _ReservationScheduleItem item;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: item.onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.lightGreen,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Icon(item.icon, color: AppColors.primaryGreen, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 13,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  item.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.darkText,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF8CA6A0),
            size: 22,
          ),
        ],
      ),
    ),
  );
}

class PickupDetailsCard extends StatelessWidget {
  const PickupDetailsCard({super.key});

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _ReservationCardHeading(
          icon: Icons.location_on_outlined,
          title: 'Pickup Details',
        ),
        const SizedBox(height: 14),
        const _ReservationPickupRow(
          icon: Icons.business_outlined,
          title: 'GreenRide City Hub',
          subtitle: 'Colombo 03',
        ),
        const Divider(height: 17, color: AppColors.lightBorder),
        const _ReservationPickupRow(
          icon: Icons.phone_outlined,
          title: '+94 77 123 4567',
        ),
        const Divider(height: 17, color: AppColors.lightBorder),
        Row(
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.primaryGreen,
              size: 19,
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Helmet included • ID required at pickup',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ReservationPickupRow extends StatelessWidget {
  const _ReservationPickupRow({
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: subtitle == null ? 59 : 60,
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppColors.primaryGreen, size: 20),
        ),
        const SizedBox(width: 15),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AppColors.greyText,
                    fontSize: 13,
                  ),
                ),
              ],
            ],
          ),
        ),
        const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF91A1AD),
          size: 24,
        ),
      ],
    ),
  );
}

class RiderDetailsCard extends StatelessWidget {
  const RiderDetailsCard({
    super.key,
    required this.name,
    required this.email,
    required this.phone,
    required this.onEdit,
  });

  final String name;
  final String email;
  final String phone;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 11),
    child: Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: _ReservationCardHeading(
                icon: Icons.person_outline_rounded,
                title: 'Rider Details',
              ),
            ),
            InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(8),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Edit',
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
        ),
        const SizedBox(height: 8),
        _ReservationRiderRow(
          icon: Icons.person_outline_rounded,
          label: 'Name',
          value: name,
        ),
        const Divider(height: 1, color: AppColors.lightBorder),
        _ReservationRiderRow(
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          value: email,
        ),
        const Divider(height: 1, color: AppColors.lightBorder),
        _ReservationRiderRow(
          icon: Icons.phone_outlined,
          label: 'Phone',
          value: phone,
        ),
      ],
    ),
  );
}

class _ReservationRiderRow extends StatelessWidget {
  const _ReservationRiderRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 47,
    child: Row(
      children: [
        const SizedBox(width: 1),
        Icon(icon, color: Color(0xFF9AA8B6), size: 20),
        const SizedBox(width: 12),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(color: Color(0xFF9AA8B6), fontSize: 14),
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.darkText,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

class ReservationSummaryCard extends StatelessWidget {
  const ReservationSummaryCard({
    super.key,
    required this.bike,
    this.duration = 3,
  });

  final RentalBike bike;
  final int duration;

  @override
  Widget build(BuildContext context) {
    final rentalMinor = (bike.hourlyRateMinor ?? bike.price * 100) * duration;
    final totalMinor = rentalMinor + 200;
    return GreenCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _ReservationCardHeading(
            icon: Icons.receipt_long_outlined,
            title: 'Reservation Summary',
          ),
          const SizedBox(height: 12),
          _ReservationAmountLine(
            label: 'Rental ($duration ${duration == 1 ? 'hr' : 'hrs'})',
            value: '${bike.currency} ${(rentalMinor / 100).toStringAsFixed(2)}',
          ),
          const SizedBox(height: 7),
          _ReservationAmountLine(
            label: 'Service Fee',
            value: '${bike.currency} 2.00',
            showInfo: true,
          ),
          const Divider(height: 18, color: AppColors.lightBorder),
          _ReservationAmountLine(
            label: 'Total',
            value: '${bike.currency} ${(totalMinor / 100).toStringAsFixed(2)}',
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

class _ReservationAmountLine extends StatelessWidget {
  const _ReservationAmountLine({
    required this.label,
    required this.value,
    this.emphasized = false,
    this.showInfo = false,
  });

  final String label;
  final String value;
  final bool emphasized;
  final bool showInfo;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Row(
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: emphasized ? AppColors.darkText : AppColors.greyText,
                  fontSize: emphasized ? 17 : 14,
                  fontWeight: emphasized ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
            if (showInfo) ...[
              const SizedBox(width: 5),
              const Icon(
                Icons.info_outline_rounded,
                color: AppColors.greyText,
                size: 15,
              ),
            ],
          ],
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: emphasized ? AppColors.primaryGreen : AppColors.darkText,
          fontSize: emphasized ? 23 : 14,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class InformationBanner extends StatelessWidget {
  const InformationBanner({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.mutedGreen),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.secondaryGreen,
          child: Icon(Icons.check_rounded, color: AppColors.white, size: 20),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Your reservation request will be sent to the provider for confirmation.',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 14,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                "You'll receive a notification once it's confirmed.",
                style: AppTextStyles.caption.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReservationCardHeading extends StatelessWidget {
  const _ReservationCardHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primaryGreen, size: 23),
      const SizedBox(width: 9),
      Flexible(
        child: Text(
          title,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 19,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _ReservationSectionHeading extends StatelessWidget {
  const _ReservationSectionHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppColors.primaryGreen, size: 23),
      const SizedBox(width: 9),
      Expanded(
        child: Text(
          title,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.sectionTitle.copyWith(fontSize: 19),
        ),
      ),
    ],
  );
}
