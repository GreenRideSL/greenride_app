import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../services/greenride_api.dart';
import 'widgets/emergency_contact_icon.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final _api = GreenRideApi();
  List<_Contact> _contacts = _fallbackContacts;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      final response = await _api.emergencyContacts();
      final raw = response['data'];
      if (raw is! List || raw.isEmpty) return;
      final contacts = _curateContacts(
        raw.whereType<Map<String, dynamic>>().map(_fromApi),
      );
      if (contacts.isNotEmpty && mounted) setState(() => _contacts = contacts);
    } on ApiException {
      // Keep the reviewed emergency fallback when the local API is unavailable.
    }
  }

  static final _greenRideSupport = _Contact(
    'GreenRide Safety Support',
    '011 111 XXXX',
    'Ride incidents, breakdowns, and safety guidance',
    EmergencyContactIconType.ambulance,
    AppColors.primaryGreen,
    icon: Icons.health_and_safety_outlined,
  );

  static final _fallbackContacts = <_Contact>[
    _Contact('Suwa Sariya (Ambulance)', '1990', 'Free emergency ambulance service (24/7)', EmergencyContactIconType.ambulance, AppColors.red),
    _Contact('Police Emergency', '119', 'For immediate police assistance (24/7)', EmergencyContactIconType.police, Color(0xFF3169BD)),
    _Contact('National Hospital (Colombo)', '011 269 1111', 'General hospital - Colombo', EmergencyContactIconType.hospital, Color(0xFF13847A)),
    _greenRideSupport,
  ];

  static List<_Contact> _curateContacts(Iterable<_Contact> contacts) {
    final curated = contacts.where((contact) {
      final name = contact.name.toLowerCase();
      return !name.contains('fire and rescue') &&
          !name.contains('lady ridgeway') &&
          !name.contains('karapitiya');
    }).toList();
    if (!curated.any((contact) =>
        contact.name.toLowerCase().contains('greenride'))) {
      curated.add(_greenRideSupport);
    }
    return curated;
  }

  static _Contact _fromApi(Map<String, dynamic> value) {
    final name = value['name'] as String? ?? 'Emergency contact';
    final category = (value['category'] as String? ?? '').toLowerCase();
    final isGreenRide = name.toLowerCase().contains('greenride');
    final type = category.contains('police')
        ? EmergencyContactIconType.police
        : category.contains('fire')
            ? EmergencyContactIconType.fireAndRescue
            : category.contains('pediatric') || category.contains('child')
                ? EmergencyContactIconType.pediatricHospital
                : category.contains('hospital')
                    ? EmergencyContactIconType.hospital
                    : EmergencyContactIconType.ambulance;
    final color = isGreenRide
        ? AppColors.primaryGreen
        : switch (type) {
            EmergencyContactIconType.police => const Color(0xFF3169BD),
            EmergencyContactIconType.hospital ||
            EmergencyContactIconType.pediatricHospital ||
            EmergencyContactIconType.teachingHospital => const Color(0xFF13847A),
            _ => AppColors.red,
          };
    return _Contact(
      name,
      value['phone'] as String? ?? 'Unavailable',
      value['description'] as String? ?? '',
      type,
      color,
      icon: isGreenRide ? Icons.health_and_safety_outlined : null,
    );
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    children: [
      const FeatureHeader(
        title: 'Emergency Contacts',
        subtitle: 'Quick access to important emergency services in Sri Lanka',
      ),
      const SizedBox(height: 18),
      for (final contact in _contacts) ...[
        _ContactCard(
          name: contact.name,
          number: contact.number,
          description: contact.description,
          type: contact.type,
          color: contact.color,
          icon: contact.icon,
        ),
        const SizedBox(height: 13),
      ],
      GreenCard(
        color: AppColors.lightGreen,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, color: AppColors.primaryGreen),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('In case of an emergency', style: AppTextStyles.label),
                  const SizedBox(height: 5),
                  Text(
                    'Stay calm, provide your exact location, and follow the instructions from the operator.',
                    style: AppTextStyles.body.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Contact {
  const _Contact(
    this.name,
    this.number,
    this.description,
    this.type,
    this.color, {
    this.icon,
  });

  final String name;
  final String number;
  final String description;
  final EmergencyContactIconType type;
  final Color color;
  final IconData? icon;
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.name,
    required this.number,
    required this.description,
    required this.type,
    required this.color,
    this.icon,
  });

  final String name;
  final String number;
  final String description;
  final EmergencyContactIconType type;
  final Color color;
  final IconData? icon;

  String get _dialNumber => number.replaceAll(RegExp(r'[^+0-9]'), '');
  bool get _showsCallAction => _dialNumber.isNotEmpty;
  bool get _hasCompleteNumber => !number.toUpperCase().contains('X');

  Future<void> _handleAction(BuildContext context) async {
    if (!_showsCallAction) {
      showFeatureMessage(
        context,
        'For immediate danger, call Police 119 or Suwa Sariya 1990.',
      );
      return;
    }
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Make a call?'),
            content: Text(
              'Are you sure you want to call $name at $number?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Call'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    if (!_hasCompleteNumber) {
      showFeatureMessage(
        context,
        'The full GreenRide Safety Support number has not been configured yet.',
      );
      return;
    }

    final uri = Uri(scheme: 'tel', path: _dialNumber);
    if (!await launchUrl(uri) && context.mounted) {
      showFeatureMessage(context, 'Unable to open the phone app.');
    }
  }

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(15),
    child: Row(
      children: [
        EmergencyContactIcon(
          type: type,
          backgroundColor: color,
          icon: icon,
          semanticLabel: icon == null ? null : 'GreenRide safety support',
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppTextStyles.label),
              const SizedBox(height: 4),
              Text(
                number,
                style: const TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(description, style: AppTextStyles.caption),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              onPressed: () => _handleAction(context),
              tooltip: _showsCallAction ? 'Call $number' : 'Emergency guidance',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.lightGreen,
                foregroundColor: AppColors.primaryGreen,
              ),
              icon: Icon(
                _showsCallAction
                    ? Icons.call_rounded
                    : Icons.info_outline_rounded,
              ),
            ),
            Text(
              _showsCallAction ? 'Call' : 'Info',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ],
    ),
  );
}
