import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_popup.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import 'my_reservations_screen.dart';
import 'rental_data.dart';
import 'rental_widgets.dart';
import 'reservation_data.dart';
import '../../services/app_data_store.dart';
import '../../services/greenride_api.dart';

/// Reservation form matching the GreenRide reservation design.
class ReservationScreen extends StatefulWidget {
  const ReservationScreen({
    super.key,
    this.bike = ecoCruiser,
    this.reservationId,
    this.reschedule = false,
  });

  final RentalBike bike;
  final int? reservationId;
  final bool reschedule;

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final _api = GreenRideApi();
  final _storage = const FlutterSecureStorage();
  bool _favorite = false;
  DateTime _pickupDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _pickupTime = const TimeOfDay(hour: 10, minute: 0);
  int _durationMinutes = 180;
  int get _duration => (_durationMinutes / 60).ceil();
  TimeOfDay get _returnTime => TimeOfDay.fromDateTime(_endsAt.toLocal());
  String _riderName = '';
  String _riderEmail = '';
  String _riderPhone = '';
  bool _sending = false;
  Map<String, dynamic>? _quote;
  ReservationData? _reservation;
  Map<String, dynamic> _shop = {};
  String? _loadError;
  bool _loading = false;
  Map<String, dynamic>? _pendingRequest;
  RentalBike get _bike {
    final bike = _reservation?.bike ?? widget.bike;
    return _quote == null
        ? bike
        : RentalBike.fromApi({
            ...bike.raw,
            'hourly_rate_minor': _quote!['hourly_rate_minor'],
            'currency': _quote!['currency'],
          });
  }

  bool get _readOnly => widget.reservationId != null && !widget.reschedule;
  bool get _editable =>
      !_readOnly &&
      !_sending &&
      !_loading &&
      _pendingRequest == null &&
      (widget.reservationId == null || _reservation?.canCancel == true);
  DateTime get _endsAt => _startsAt.add(Duration(minutes: _durationMinutes));

  @override
  void initState() {
    super.initState();
    _favorite = widget.bike.isFavorite;
    final profile = AppDataStore.instance.profileData ?? {};
    _riderName = '${profile['name'] ?? ''}';
    _riderEmail = '${profile['email'] ?? ''}';
    _riderPhone = '${profile['phone'] ?? ''}';
    _loadReservation();
  }

  Future<void> _loadReservation() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      if (widget.reservationId != null) {
        final response = await _api.reservation(widget.reservationId!);
        final data = ReservationData.map(
          ReservationData.map(response['data'])['reservation'],
        );
        if (!mounted) return;
        if (data['id'] is! num) {
          throw const ApiException(0, {}, message: 'Reservation unavailable.');
        }
        final reservation = ReservationData(data);
        final starts = reservation.startsAt!;
        setState(() {
          _reservation = reservation;
          _shop = reservation.shop;
          _pickupDate = starts;
          _pickupTime = TimeOfDay.fromDateTime(starts);
          _durationMinutes = reservation.endsAt!.difference(starts).inMinutes;
          _riderName = '${reservation.rider['name'] ?? ''}';
          _riderEmail = '${reservation.rider['email'] ?? ''}';
          _riderPhone = '${reservation.rider['phone'] ?? ''}';
        });
      } else if (widget.bike.shopId != null) {
        final response = await _api.rentalShop(widget.bike.shopId!);
        if (mounted) {
          setState(
            () => _shop = ReservationData.map(
              ReservationData.map(response['data'])['shop'],
            ),
          );
        }
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(
          () => _loadError =
              error.message ?? 'Unable to load reservation details.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  String get _requestKey => 'greenride.reservation_request.${_quote?['id']}';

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
    final hex = bytes
        .map((value) => value.toRadixString(16).padLeft(2, '0'))
        .join();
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
      builder: AppPopup.builder,
      initialDate: _pickupDate,
      firstDate: DateUtils.dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected != null && mounted) {
      setState(() {
        _pickupDate = selected;
        _quote = null;
      });
    }
  }

  Future<void> _pickTime({required bool pickup}) async {
    final selected = await showTimePicker(
      context: context,
      builder: AppPopup.builder,
      initialTime: pickup ? _pickupTime : _returnTime,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (pickup) {
        _pickupTime = selected;
      } else {
        var minutes =
            selected.hour * 60 +
            selected.minute -
            (_pickupTime.hour * 60 + _pickupTime.minute);
        if (minutes <= 0) minutes += 1440;
        if (minutes > 480) {
          showFeatureMessage(
            context,
            'Choose a return time within 8 hours of pickup.',
          );
          return;
        }
        _durationMinutes = minutes;
      }
      _quote = null;
    });
  }

  Future<void> _pickDuration() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      showDragHandle: true,
      builder: (context) => AppPopup(
        child: SafeArea(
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
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _durationMinutes = selected * 60;
        _quote = null;
      });
    }
  }

  Future<void> _editRider() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController(text: _riderName);
    final emailController = TextEditingController(text: _riderEmail);
    final phoneController = TextEditingController(text: _riderPhone);
    final dialog = DialogRoute<bool>(
      context: context,
      builder: (context) => AppPopup(
        child: AlertDialog(
          title: const Text('Edit rider details'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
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
                  TextFormField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: _validatePhone,
                    decoration: const InputDecoration(
                      labelText: 'Phone *',
                      hintText: '+94771234567',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final saved = await Navigator.of(context).push(dialog);
    if (saved == true && mounted) {
      setState(() {
        _riderName = nameController.text.trim();
        _riderEmail = emailController.text.trim();
        _riderPhone = phoneController.text.replaceAll(RegExp(r'[\s()-]'), '');
      });
    }
    await dialog.completed;
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').replaceAll(RegExp(r'[\s()-]'), '');
    if (phone.isEmpty) return 'Phone number is required.';
    return RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(phone)
        ? null
        : 'Use country code, e.g. +94771234567.';
  }

  DateTime get _startsAt => DateTime(
    _pickupDate.year,
    _pickupDate.month,
    _pickupDate.day,
    _pickupTime.hour,
    _pickupTime.minute,
  ).toUtc();

  Future<void> _requestQuote() async {
    if (_sending || _bike.id == null) {
      showFeatureMessage(
        context,
        'This bike is not available from the API yet.',
      );
      return;
    }
    if (_startsAt.isBefore(DateTime.now().toUtc())) {
      showFeatureMessage(context, 'Choose a future pickup time.');
      return;
    }
    setState(() => _sending = true);
    try {
      final body = <String, dynamic>{
        'bike_id': _bike.id,
        'starts_at': _startsAt.toIso8601String(),
        'ends_at': _endsAt.toIso8601String(),
      };
      final response = widget.reschedule
          ? await _api.rescheduleQuote(widget.reservationId!, body)
          : await _api.rentalQuote(body);
      final data = response['data'];
      final quote =
          data is Map<String, dynamic> && data['quote'] is Map<String, dynamic>
          ? data['quote'] as Map<String, dynamic>
          : data is Map<String, dynamic>
          ? data
          : null;
      if (quote == null || quote['id'] is! num) {
        throw const ApiException(
          409,
          {},
          message: 'The quote was unavailable.',
        );
      }
      if (mounted) {
        setState(() {
          _quote = quote;
          _pendingRequest = null;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        showFeatureMessage(
          context,
          error.message ?? 'Unable to get a rental quote.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendRequest() async {
    if (_sending || _loading) return;
    if (_readOnly) {
      if (_reservation?.canCancel == true) {
        final changed = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => ReservationScreen(
              bike: _bike,
              reservationId: widget.reservationId,
              reschedule: true,
            ),
          ),
        );
        if (changed == true && mounted) _loadReservation();
      }
      return;
    }
    if (_quote == null) {
      await _requestQuote();
      return;
    }
    if (_bike.id == null) return;
    final phone = _riderPhone.replaceAll(RegExp(r'[\s()-]'), '');
    if (!widget.reschedule &&
        (_riderName.trim().isEmpty ||
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                .hasMatch(_riderEmail.trim()) ||
            _validatePhone(phone) != null)) {
      showFeatureMessage(
        context,
        'Enter your name, email and phone with country code (e.g. +94771234567).',
      );
      await _editRider();
      return;
    }
    setState(() => _sending = true);
    try {
      final Map<String, dynamic> response;
      if (widget.reschedule) {
        response = await _api.rescheduleReservation(
          widget.reservationId!,
          (_quote!['id'] as num).toInt(),
        );
      } else {
        _pendingRequest ??= {
          'client_request_id': await _requestId(),
          'quote_id': _quote!['id'],
          'rider': {'name': _riderName, 'email': _riderEmail, 'phone': phone},
        };
        response = await _api.createReservation(_pendingRequest!);
      }
      if (ReservationData.map(
            ReservationData.map(response['data'])['reservation'],
          )['id']
          is! num) {
        throw const ApiException(
          0,
          {},
          message: 'Unable to confirm the reservation. Please retry.',
        );
      }
      AppDataStore.instance.upcomingReservationsData = null;
      AppDataStore.instance.pastReservationsData = null;
      AppDataStore.instance.cancelledReservationsData = null;
      try {
        await _storage.delete(key: _requestKey);
      } catch (_) {
        /* A confirmed booking must still open if cleanup fails. */
      }
      if (!mounted) return;
      if (widget.reschedule) {
        Navigator.of(context).pop(true);
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const MyReservationsScreen()),
      );
    } on ApiException catch (error) {
      if (error.statusCode == 409 || error.statusCode == 422) {
        _quote = null;
        _pendingRequest = null;
      }
      if (mounted) {
        showFeatureMessage(
          context,
          error.message ?? 'Unable to send reservation request.',
        );
      }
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

  Future<void> _cancelOrBack() async {
    if (!_readOnly || _reservation?.canCancel != true) {
      Navigator.of(context).maybePop();
      return;
    }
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
    if (confirmed != true || !mounted) return;
    setState(() => _sending = true);
    try {
      await _api.cancelReservation(widget.reservationId!);
      if (mounted) await _loadReservation();
    } on ApiException catch (error) {
      if (mounted) {
        showFeatureMessage(
          context,
          error.message ?? 'Unable to cancel reservation.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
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
                onPressed: _sending ? null : _cancelOrBack,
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
                child: Text(
                  _readOnly && _reservation?.canCancel != true
                      ? 'Back'
                      : 'Cancel',
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed:
                    _sending ||
                        _loading ||
                        _loadError != null ||
                        (widget.reservationId != null &&
                            _reservation?.canCancel != true)
                    ? null
                    : _sendRequest,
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
                    _sending
                        ? 'Please wait...'
                        : _readOnly
                        ? 'Reschedule'
                        : _quote == null
                        ? 'Check Price & Availability'
                        : widget.reschedule
                        ? 'Request Reschedule'
                        : 'Send Reservation Request',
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
        subtitle: _reservation == null
            ? null
            : '#${_reservation!.id} • ${_reservation!.statusLabel} • ${_reservation!.paid ? 'Paid' : 'Pay at pickup'}',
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
      if (_loading) const LinearProgressIndicator(),
      if (_loadError != null)
        TextButton.icon(
          onPressed: _loadReservation,
          icon: const Icon(Icons.refresh),
          label: Text(_loadError!),
        ),
      ReservationBikeCard(bike: _bike, shop: _shop),
      const SizedBox(height: 24),
      const _ReservationSectionHeading(
        icon: Icons.calendar_month_outlined,
        title: 'Rental Schedule',
      ),
      const SizedBox(height: 13),
      RentalScheduleCard(
        pickupDate: _formatDate(_pickupDate),
        pickupTime: _formatTime(_pickupTime),
        duration: _durationMinutes % 60 == 0
            ? '$_duration ${_duration == 1 ? 'hour' : 'hours'}'
            : '$_durationMinutes minutes',
        returnTime:
            '${_formatTime(_returnTime)}${_endsAt.toLocal().day != _startsAt.toLocal().day ? ' (next day)' : ''}',
        onPickupDateTap: _editable ? _pickDate : null,
        onPickupTimeTap: _editable ? () => _pickTime(pickup: true) : null,
        onDurationTap: _editable ? _pickDuration : null,
        onReturnTimeTap: _editable ? () => _pickTime(pickup: false) : null,
      ),
      const SizedBox(height: 22),
      PickupDetailsCard(shop: _shop),
      const SizedBox(height: 22),
      RiderDetailsCard(
        name: _riderName,
        email: _riderEmail,
        phone: _riderPhone,
        onEdit: _editable && widget.reservationId == null ? _editRider : null,
      ),
      const SizedBox(height: 22),
      ReservationSummaryCard(
        bike: _bike,
        duration: _duration,
        pricing: _quote ?? _reservation?.pricing,
      ),
      const SizedBox(height: 22),
      InformationBanner(
        reservation: _reservation,
        reschedule: widget.reschedule,
      ),
      const SizedBox(height: 12),
    ],
  );
}

class ReservationBikeCard extends StatelessWidget {
  const ReservationBikeCard({
    super.key,
    required this.bike,
    this.shop = const {},
  });

  final RentalBike bike;
  final Map<String, dynamic> shop;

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
                      child: RentalBikePhoto(bike: bike),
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
                child: _ReservationBikeSummary(bike: bike, shop: shop),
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
  const _ReservationBikeSummary({required this.bike, required this.shop});

  final RentalBike bike;
  final Map<String, dynamic> shop;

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
              '${shop['name'] ?? ''}',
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
      Row(
        children: [
          Icon(Icons.location_on_outlined, color: AppColors.greyText, size: 16),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              '${shop['address'] ?? ''}',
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
  final VoidCallback? onPickupDateTap;
  final VoidCallback? onPickupTimeTap;
  final VoidCallback? onDurationTap;
  final VoidCallback? onReturnTimeTap;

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
  final VoidCallback? onTap;
}

class _ReservationScheduleTile extends StatelessWidget {
  const _ReservationScheduleTile({required this.item});

  final _ReservationScheduleItem item;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: item.onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      constraints: const BoxConstraints(minHeight: 72),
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
  const PickupDetailsCard({super.key, this.shop = const {}});
  final Map<String, dynamic> shop;

  Future<void> _open(BuildContext context, Uri uri) async {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The phone may not have a dialer or maps application available.
    }
    if (context.mounted) {
      showFeatureMessage(context, 'Unable to open this contact link.');
    }
  }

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
        _ReservationPickupRow(
          icon: Icons.business_outlined,
          title: '${shop['name'] ?? 'Shop details unavailable'}',
          subtitle: '${shop['address'] ?? ''}',
          onTap: shop['address'] == null
              ? null
              : () => _open(
                  context,
                  Uri.https('www.google.com', '/maps/search/', {
                    'api': '1',
                    'query': shop['latitude'] is num && shop['longitude'] is num
                        ? '${shop['latitude']},${shop['longitude']}'
                        : '${shop['address']}',
                  }),
                ),
        ),
        const Divider(height: 17, color: AppColors.lightBorder),
        _ReservationPickupRow(
          icon: Icons.phone_outlined,
          title: '${shop['phone'] ?? 'Contact the shop'}',
          onTap: shop['phone'] == null
              ? null
              : () => _open(
                  context,
                  Uri(
                    scheme: 'tel',
                    path: '${shop['phone']}'.replaceAll(' ', ''),
                  ),
                ),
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
                'Bring your ID • Pay at the shop on collection',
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
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Container(
      constraints: BoxConstraints(minHeight: subtitle == null ? 59 : 60),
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
  final VoidCallback? onEdit;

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
          label: 'Phone *',
          value: phone.trim().isEmpty ? 'Required' : phone,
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
    this.pricing,
  });

  final RentalBike bike;
  final int duration;
  final Map<String, dynamic>? pricing;

  @override
  Widget build(BuildContext context) {
    final currency = '${pricing?['currency'] ?? bike.currency}';
    String amount(dynamic value) => value is num
        ? '$currency ${(value / 100).toStringAsFixed(2)}'
        : 'Check availability';
    final rentalMinor =
        pricing?['subtotal_minor'] ??
        (bike.hourlyRateMinor == null
            ? null
            : bike.hourlyRateMinor! * duration);
    final totalMinor = pricing?['total_minor'];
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
            value: amount(rentalMinor),
          ),
          const SizedBox(height: 7),
          _ReservationAmountLine(
            label: 'Service Fee',
            value: pricing == null
                ? 'Included in quote'
                : amount(pricing!['service_fee_minor'] ?? 0),
            showInfo: true,
          ),
          const Divider(height: 18, color: AppColors.lightBorder),
          _ReservationAmountLine(
            label: 'Total',
            value: amount(totalMinor),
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
      Flexible(
        flex: 2,
        child: Text(
          value,
          textAlign: TextAlign.right,
          style: TextStyle(
            color: emphasized ? AppColors.primaryGreen : AppColors.darkText,
            fontSize: emphasized ? 23 : 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ],
  );
}

class InformationBanner extends StatelessWidget {
  const InformationBanner({
    super.key,
    this.reservation,
    this.reschedule = false,
  });
  final ReservationData? reservation;
  final bool reschedule;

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
              Text(
                reschedule
                    ? 'Rescheduling requires provider confirmation again.'
                    : reservation == null
                    ? 'Your reservation request will be sent to the provider for confirmation.'
                    : 'Reservation #${reservation!.id}: ${reservation!.statusLabel}',
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 14,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                reservation?.paid == true
                    ? 'Payment received at the shop. ${reservation!.totalLabel}.'
                    : 'Pay at the shop when collecting your bicycle. Check My Reservations for updates.',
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
