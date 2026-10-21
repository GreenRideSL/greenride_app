import '../../core/config/app_config.dart';
import 'rental_data.dart';

/// The saved reservation snapshot is authoritative even after a catalog edit.
class ReservationData {
  const ReservationData(this.raw);
  final Map<String, dynamic> raw;

  static Map<String, dynamic> map(dynamic value) =>
      value is Map<String, dynamic> ? value : const {};

  int get id => (raw['id'] as num).toInt();
  Map<String, dynamic> get shop => map(raw['shop']);
  Map<String, dynamic> get rider => map(raw['rider']);
  Map<String, dynamic> get pricing => map(raw['pricing']);
  RentalBike get bike => RentalBike.fromApi({
    ...map(raw['bike']),
    'id': raw['bike_id'],
    'hourly_rate_minor': pricing['hourly_rate_minor'],
    'currency': pricing['currency'],
  });
  DateTime? get startsAt => DateTime.tryParse('${raw['starts_at']}')?.toLocal();
  DateTime? get endsAt => DateTime.tryParse('${raw['ends_at']}')?.toLocal();
  String get status => '${raw['status'] ?? 'pending'}';
  String get statusLabel => switch (status) {
    'active' => 'Collected',
    'confirmed' => 'Confirmed',
    'completed' => 'Completed',
    'cancelled' => 'Cancelled',
    'rejected' => 'Rejected',
    'expired' => 'Expired',
    _ => 'Pending',
  };
  bool get canCancel => raw['can_cancel'] == true;
  List<String> get actions =>
      (raw['available_actions'] as List?)?.whereType<String>().toList() ?? [];
  bool get paid => raw['payment_status'] == 'paid';
  String get currency => '${pricing['currency'] ?? AppConfig.currencyCode}';
  String get totalLabel => pricing['total_minor'] is num
      ? '$currency ${((pricing['total_minor'] as num) / 100).toStringAsFixed(2)}'
      : 'Price unavailable';
  String get durationLabel {
    if (startsAt == null || endsAt == null) return '';
    final minutes = endsAt!.difference(startsAt!).inMinutes;
    return minutes % 60 == 0 ? '${minutes ~/ 60} hours' : '$minutes minutes';
  }

  String get dateLabel => formatDate(startsAt);
  String get timeLabel =>
      '${formatTime(startsAt)} - ${formatTime(endsAt)}${startsAt?.day != endsAt?.day ? ' (next day)' : ''}';
  static String formatDate(DateTime? date) {
    if (date == null) return '';
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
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
    return '${days[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  static String formatTime(DateTime? date) => date == null
      ? ''
      : '${date.hour % 12 == 0 ? 12 : date.hour % 12}:${date.minute.toString().padLeft(2, '0')} ${date.hour < 12 ? 'AM' : 'PM'}';
}
