import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import 'widgets/emergency_contact_icon.dart';

class EmergencyContactsScreen extends StatelessWidget {
  const EmergencyContactsScreen({super.key});

  static const _contacts = [
    (
      'Suwa Sariya (Ambulance)',
      '1990',
      'Free emergency ambulance service (24/7)',
      EmergencyContactIconType.ambulance,
      AppColors.red,
    ),
    (
      'Police Emergency',
      '119',
      'For immediate police assistance (24/7)',
      EmergencyContactIconType.police,
      Color(0xFF3169BD),
    ),
    (
      'Fire and Rescue',
      '110',
      'For fire emergencies (24/7)',
      EmergencyContactIconType.fireAndRescue,
      AppColors.red,
    ),
    (
      'National Hospital (Colombo)',
      '011 269 1111',
      'General hospital – Colombo',
      EmergencyContactIconType.hospital,
      Color(0xFF13847A),
    ),
    (
      'Lady Ridgeway Hospital',
      '011 269 8500',
      "Children's hospital – Colombo",
      EmergencyContactIconType.pediatricHospital,
      Color(0xFF13847A),
    ),
    (
      'Teaching Hospital Karapitiya (Galle)',
      '091 223 3456',
      'General hospital – Galle',
      EmergencyContactIconType.teachingHospital,
      Color(0xFF13847A),
    ),
  ];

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
          name: contact.$1,
          number: contact.$2,
          description: contact.$3,
          type: contact.$4,
          color: contact.$5,
        ),
        const SizedBox(height: 13),
      ],
      GreenCard(
        color: AppColors.lightGreen,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.primaryGreen,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'In case of an emergency',
                    style: AppTextStyles.label,
                  ),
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

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.name,
    required this.number,
    required this.description,
    required this.type,
    required this.color,
  });
  final String name;
  final String number;
  final String description;
  final EmergencyContactIconType type;
  final Color color;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(15),
    child: Row(
      children: [
        EmergencyContactIcon(
          type: type,
          backgroundColor: color,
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
              onPressed: () => showFeatureMessage(
                context,
                'Call $number is a preview only.',
              ),
              tooltip: 'Call $number',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.lightGreen,
                foregroundColor: AppColors.primaryGreen,
              ),
              icon: const Icon(Icons.call_rounded),
            ),
            const Text('Call', style: AppTextStyles.caption),
          ],
        ),
      ],
    ),
  );
}
