import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../constants/app_colors.dart';
import 'route_preview_card.dart';

class RideHistoryData {
  const RideHistoryData({
    this.id,
    required this.title,
    required this.date,
    required this.type,
    required this.distance,
    required this.duration,
    required this.averageSpeed,
    required this.greenPoints,
    required this.message,
    this.routeSegments,
    this.fromPlace,
    this.toPlace,
  });

  final int? id;
  final String title;
  final String date;
  final String type;
  final String distance;
  final String duration;
  final String averageSpeed;
  final String greenPoints;
  final String message;
  final List<List<LatLng>>? routeSegments;
  final String? fromPlace;
  final String? toPlace;

  String? get routeLabel {
    if (fromPlace != null && toPlace != null && fromPlace != toPlace) {
      return '$fromPlace → $toPlace';
    }
    return fromPlace ?? toPlace;
  }

  RideHistoryData copyWith({
    List<List<LatLng>>? routeSegments,
    String? fromPlace,
    String? toPlace,
  }) => RideHistoryData(
    id: id,
    title: title,
    date: date,
    type: type,
    distance: distance,
    duration: duration,
    averageSpeed: averageSpeed,
    greenPoints: greenPoints,
    message: message,
    routeSegments: routeSegments ?? this.routeSegments,
    fromPlace: fromPlace ?? this.fromPlace,
    toPlace: toPlace ?? this.toPlace,
  );
}

class RideHistoryCard extends StatelessWidget {
  const RideHistoryCard({super.key, required this.ride, required this.onTap});

  final RideHistoryData ride;
  final VoidCallback onTap;

  Color get _typeColor => switch (ride.type) {
    'Fitness' => AppColors.orange,
    'Leisure' => const Color(0xFF23855A),
    _ => AppColors.primaryGreen,
  };

  Color get _typeBackground => switch (ride.type) {
    'Fitness' => const Color(0xFFFFF3E3),
    _ => AppColors.lightGreen,
  };

  int get _routeVariant => switch (ride.type) {
    'Leisure' => 1,
    'Fitness' => 2,
    _ => 0,
  };

  List<List<LatLng>>? get _realRoute => ride.routeSegments;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(19),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: AppColors.lightBorder),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A101828),
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 315;
            final details = _Details(
              ride: ride,
              typeColor: _typeColor,
              typeBackground: _typeBackground,
            );
            return Column(
              children: [
                if (compact) ...[
                  RoutePreviewCard(
                    height: 112,
                    showLabels: false,
                    borderRadius: 14,
                    routeVariant: _routeVariant,
                    routeSegments: _realRoute,
                  ),
                  const SizedBox(height: 12),
                  details,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 108,
                        child: RoutePreviewCard(
                          height: 118,
                          showLabels: false,
                          borderRadius: 14,
                          routeVariant: _routeVariant,
                          routeSegments: _realRoute,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(child: details),
                    ],
                  ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.lightBorder),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      Icons.eco_rounded,
                      color: AppColors.secondaryGreen,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '+${ride.greenPoints} Green Points',
                      style: const TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.softGrey,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          ride.message,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.greyText,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({
    required this.ride,
    required this.typeColor,
    required this.typeBackground,
  });

  final RideHistoryData ride;
  final Color typeColor;
  final Color typeBackground;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              ride.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: typeBackground,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              ride.type,
              style: TextStyle(
                color: typeColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 2),
          const Icon(
            Icons.chevron_right_rounded,
            color: Color(0xFF98A2B3),
            size: 19,
          ),
        ],
      ),
      const SizedBox(height: 5),
      Text(
        ride.date,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 11),
      ),
      if (ride.routeLabel != null) ...[
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              color: AppColors.secondaryGreen,
              size: 13,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                ride.routeLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.greyText,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ],
      const SizedBox(height: 15),
      Row(
        children: [
          Expanded(
            child: _MiniMetric(
              icon: Icons.route_outlined,
              value: '${ride.distance} km',
              label: 'Distance',
            ),
          ),
          Expanded(
            child: _MiniMetric(
              icon: Icons.schedule_rounded,
              value: ride.duration,
              label: 'Duration',
            ),
          ),
          Expanded(
            child: _MiniMetric(
              icon: Icons.speed_rounded,
              value: '${ride.averageSpeed} km/h',
              label: 'Avg Speed',
            ),
          ),
        ],
      ),
    ],
  );
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(
            width: 27,
            height: 27,
            decoration: const BoxDecoration(
              color: AppColors.lightGreen,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primaryGreen, size: 15),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 2),
      Padding(
        padding: const EdgeInsets.only(left: 31),
        child: Text(
          label,
          maxLines: 1,
          style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9),
        ),
      ),
    ],
  );
}
