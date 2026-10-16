import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../features/more/more_options_sheet.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';

class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final _api = GreenRideApi();
  List<_AchievementBadgeData> _badges = const [];
  String _unlockedCount = '12';
  String _streak = '7 days';
  final String _points = '1,240';

  static const _fallbackBadges = <_AchievementBadgeData>[
    _AchievementBadgeData(
      title: 'First Ride',
      description: 'Completed your first ride with GreenRide.',
      date: 'Apr 2, 2024',
      icon: Icons.emoji_events_rounded,
      color: AppColors.orange,
    ),
    _AchievementBadgeData(
      title: 'Eco Commuter',
      description: 'Completed 10 rides.',
      date: 'Apr 14, 2024',
      icon: Icons.eco_rounded,
      color: AppColors.secondaryGreen,
    ),
    _AchievementBadgeData(
      title: '7-Day Streak',
      description: 'Rode for 7 consecutive days.',
      date: 'Apr 18, 2024',
      icon: Icons.local_fire_department_rounded,
      color: AppColors.orange,
    ),
    _AchievementBadgeData(
      title: 'Century Club',
      description: 'Reached 100 km total distance.',
      date: 'Apr 25, 2024',
      icon: Icons.landscape_rounded,
      color: AppColors.secondaryGreen,
    ),
    _AchievementBadgeData(
      title: 'Carbon Saver',
      description: 'Saved 10 kg of CO₂.',
      date: 'Apr 30, 2024',
      icon: Icons.cloud_done_rounded,
      color: AppColors.secondaryGreen,
    ),
    _AchievementBadgeData(
      title: 'Nature Explorer',
      description: 'Completed 5 nature trail rides.',
      date: 'May 5, 2024',
      icon: Icons.park_rounded,
      color: AppColors.primaryGreen,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final cached = AppDataStore.instance.achievementsData;
    if (cached != null) _badges = cached.map(_fromApi).toList();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    try {
      final response = await _api.achievements();
      final data = response['data'];
      if (data is! Map<String, dynamic>) return;
      final values = data['achievements'];
      final badges = values is List
          ? values.whereType<Map<String, dynamic>>().map(_fromApi).toList()
          : <_AchievementBadgeData>[];
      if (!mounted) return;
      setState(() {
        _badges = badges;
        _unlockedCount = '${badges.where((badge) => badge.unlocked).length}';
        _streak = '${data['streak_days'] ?? 0} days';
      });
    } on ApiException {
      if (mounted && _badges.isEmpty) setState(() => _badges = _fallbackBadges);
    }
  }

  static _AchievementBadgeData _fromApi(Map<String, dynamic> value) {
    final iconKey = value['icon_key'] as String? ?? '';
    final icon = iconKey.contains('streak')
        ? Icons.local_fire_department_rounded
        : iconKey.contains('eco')
            ? Icons.eco_rounded
            : iconKey.contains('nature')
                ? Icons.park_rounded
                : Icons.emoji_events_rounded;
    final unlocked = value['unlocked_at'] != null;
    return _AchievementBadgeData(
      title: value['title'] as String? ?? value['code'] as String? ?? 'Achievement',
      description: value['description'] as String? ?? '',
      date: unlocked ? (value['unlocked_at'] as String).split('T').first : 'Locked',
      icon: icon,
      color: unlocked ? AppColors.secondaryGreen : AppColors.greyText,
      unlocked: unlocked,
    );
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    bottomAction: AppBottomNav(
      currentIndex: 3,
      onTap: (index) => handleAppBottomNavTap(
        context,
        tappedIndex: index,
        currentIndex: 3,
        onMore: () => MoreOptionsSheet.show(context),
      ),
    ),
    children: [
      const FeatureHeader(
        title: 'Achievements',
        subtitle: 'Celebrate your greener milestones.',
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(
            child: _AchievementSummaryCard(
              icon: Icons.emoji_events_rounded,
              label: 'Unlocked',
              value: _unlockedCount,
              iconColor: AppColors.primaryGreen,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _AchievementSummaryCard(
              icon: Icons.local_fire_department_rounded,
              label: 'Current Streak',
              value: _streak,
              iconColor: AppColors.orange,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: _AchievementSummaryCard(
              icon: Icons.eco_rounded,
              label: 'Green Points',
              value: _points,
              iconColor: AppColors.secondaryGreen,
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      const Text('Next Badge', style: AppTextStyles.sectionTitle),
      const Text("You're almost there!", style: AppTextStyles.caption),
      const SizedBox(height: 12),
      const _AchievementProgressCard(),
      const SizedBox(height: 28),
      _AchievementSectionHeading(
        title: 'Unlocked Badges',
        suffix: '${_badges.length} loaded',
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final badge in _badges.where((badge) => badge.unlocked))
                SizedBox(
                  width: width,
                  height: 184,
                  child: _AchievementBadgeCard(data: badge),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 28),
      const _AchievementSectionHeading(
        title: 'Locked Achievements',
        suffix: '2 more to unlock',
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final width = (constraints.maxWidth - 12) / 2;
          return Wrap(
            spacing: 12,
            children: [
              SizedBox(
                width: width,
                height: 184,
                child: const _LockedAchievementCard(
                  icon: Icons.lock_rounded,
                  title: 'Monthly Warrior',
                  description: 'Complete 20 rides in a month.',
                  progress: .6,
                  progressLabel: '12 / 20',
                ),
              ),
              SizedBox(
                width: width,
                height: 184,
                child: const _LockedAchievementCard(
                  icon: Icons.groups_rounded,
                  title: 'Community Rider',
                  description: 'Join 5 group rides.',
                  progress: .4,
                  progressLabel: '2 / 5',
                ),
              ),
            ],
          );
        },
      ),
    ],
  );
}

class _AchievementSummaryCard extends StatelessWidget {
  const _AchievementSummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 125,
    child: GreenCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 10, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: .12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 9),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 22,
                height: 1.1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AchievementProgressCard extends StatelessWidget {
  const _AchievementProgressCard();

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(20),
    child: Row(
      children: [
        const _AchievementMedallion(),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Eco Champion',
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 17,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text('Complete 50 rides', style: AppTextStyles.body),
              const SizedBox(height: 14),
              const _AchievementProgressBar(value: .78, label: '78%'),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.pedal_bike_rounded,
                    size: 18,
                    color: AppColors.primaryGreen,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Complete 3 more rides to unlock',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _AchievementMedallion extends StatelessWidget {
  const _AchievementMedallion();

  @override
  Widget build(BuildContext context) => Container(
    width: 88,
    height: 88,
    decoration: BoxDecoration(
      color: AppColors.lightGreen,
      shape: BoxShape.circle,
      border: Border.all(
        color: AppColors.mutedGreen.withValues(alpha: .65),
        width: 3,
      ),
    ),
    child: Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: const BoxDecoration(
          color: AppColors.mutedGreen,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.emoji_events_rounded,
          size: 42,
          color: AppColors.primaryGreen,
        ),
      ),
    ),
  );
}

class _AchievementSectionHeading extends StatelessWidget {
  const _AchievementSectionHeading({required this.title, required this.suffix});

  final String title;
  final String suffix;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppTextStyles.sectionTitle)),
      Text(
        suffix,
        style: const TextStyle(
          color: AppColors.primaryGreen,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    ],
  );
}

class _AchievementBadgeData {
  const _AchievementBadgeData({
    required this.title,
    required this.description,
    required this.date,
    required this.icon,
    required this.color,
    this.unlocked = true,
  });

  final String title;
  final String description;
  final String date;
  final IconData icon;
  final Color color;
  final bool unlocked;
}

class _AchievementBadgeCard extends StatelessWidget {
  const _AchievementBadgeCard({required this.data});

  final _AchievementBadgeData data;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AchievementBadgeIcon(icon: data.icon, color: data.color),
            Padding(
              padding: EdgeInsets.only(top: 4),
              child: Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: AppColors.greyText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Text(
          data.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Text(
            data.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(height: 1.35),
          ),
        ),
        Text(
          data.date,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.greyText,
            fontSize: 11,
          ),
        ),
      ],
    ),
  );
}

class _AchievementBadgeIcon extends StatelessWidget {
  const _AchievementBadgeIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: color, size: 22),
  );
}

class _LockedAchievementCard extends StatelessWidget {
  const _LockedAchievementCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.progress,
    required this.progressLabel,
  });

  final IconData icon;
  final String title;
  final String description;
  final double progress;
  final String progressLabel;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _AchievementBadgeIcon(icon: icon, color: AppColors.greyText),
        const SizedBox(height: 11),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label,
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption.copyWith(height: 1.35),
          ),
        ),
        _AchievementProgressBar(value: progress, label: progressLabel),
      ],
    ),
  );
}

class _AchievementProgressBar extends StatelessWidget {
  const _AchievementProgressBar({required this.value, required this.label});

  final double value;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 8,
            backgroundColor: AppColors.softGrey,
            color: AppColors.secondaryGreen,
          ),
        ),
      ),
      const SizedBox(width: 9),
      Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.greyText,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
