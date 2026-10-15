import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../services/greenride_api.dart';
import '../more/more_options_sheet.dart';
import 'set_new_goal_screen.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final _api = GreenRideApi();
  List<Map<String, dynamic>> _goals = const [];

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    try {
      final response = await _api.goals();
      final raw = response['data'];
      if (raw is List && mounted) {
        setState(() => _goals = raw.whereType<Map<String, dynamic>>().toList());
      }
    } on ApiException {
      // Keep the local design fallback when the API is unavailable.
    }
  }

  Future<void> _openNewGoal(BuildContext context) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const SetNewGoalScreen()),
    );
    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal created successfully')),
      );
    }
  }

  void _onNavTap(BuildContext context, int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 3,
    onMore: () => MoreOptionsSheet.show(context),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(
        currentIndex: 3,
        onTap: (index) => _onNavTap(context, index),
      ),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                6,
                AppSpacing.screenHorizontal,
                28,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    onBack: () => Navigator.of(context).maybePop(),
                    onAdd: () => _openNewGoal(context),
                  ),
                  const SizedBox(height: 14),
                  const _WeeklyGoal(),
                  const SizedBox(height: 16),
                  if (_goals.isNotEmpty) ...[
                    _ServerGoals(goals: _goals),
                    const SizedBox(height: 16),
                  ],
                  const Row(
                    children: [
                      Expanded(
                        child: _GoalSummary(
                          icon: Icons.pedal_bike_rounded,
                          title: 'Monthly Rides',
                          subtitle: 'More rides, bigger impact.',
                          value: '12 / 20',
                          percent: '60%',
                          progress: .6,
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _GoalSummary(
                          icon: Icons.eco_outlined,
                          title: 'CO₂ Saving Goal',
                          subtitle: 'Cleaner air, brighter days.',
                          value: '18.6 / 25 kg',
                          percent: '74%',
                          progress: .74,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle('Current Targets'),
                  const SizedBox(height: 12),
                  const _Target(
                    icon: Icons.apartment_rounded,
                    title: 'Commute rides this week',
                    subtitle: 'Get to work the green way.',
                    value: '4 / 5',
                    percent: '80%',
                    progress: .8,
                  ),
                  const SizedBox(height: 10),
                  const _Target(
                    icon: Icons.local_fire_department_outlined,
                    title: 'Active days streak',
                    subtitle: 'Keep the momentum going.',
                    value: '6 / 7',
                    percent: '86%',
                    progress: .86,
                  ),
                  const SizedBox(height: 10),
                  const _Target(
                    icon: Icons.route_outlined,
                    title: 'Distance milestone',
                    subtitle: 'Go further for a greener planet.',
                    value: '248 / 300 km',
                    percent: '83%',
                    progress: .83,
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle('Completed Goals'),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Expanded(
                        child: _CompletedGoal(
                          icon: Icons.emoji_events_rounded,
                          color: AppColors.orange,
                          title: 'First 10 rides',
                          date: 'Apr 5, 2024',
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: _CompletedGoal(
                          icon: Icons.eco_rounded,
                          color: AppColors.secondaryGreen,
                          title: '100 km milestone',
                          date: 'Apr 12, 2024',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  PrimaryGreenButton(
                    label: 'Set New Goal',
                    leadingIcon: Icons.add_circle_outline_rounded,
                    onPressed: () => _openNewGoal(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ServerGoals extends StatelessWidget {
  const _ServerGoals({required this.goals});

  final List<Map<String, dynamic>> goals;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _SectionTitle('Goals from GreenRide'),
      const SizedBox(height: 12),
      for (final goal in goals.take(3)) ...[
        _Target(
          icon: goal['type'] == 'rides'
              ? Icons.pedal_bike_rounded
              : goal['type'] == 'duration'
                  ? Icons.timer_outlined
                  : Icons.route_outlined,
          title: '${goal['type'] ?? 'Goal'} • ${goal['period'] ?? ''}',
          subtitle: '${goal['status'] ?? 'active'}',
          value: '${goal['current'] ?? 0} / ${goal['target'] ?? 0}',
          percent: '${(((goal['progress'] as num?) ?? 0).clamp(0, 1) * 100).round()}%',
          progress: (((goal['progress'] as num?) ?? 0).clamp(0, 1)).toDouble(),
        ),
        const SizedBox(height: 10),
      ],
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.onAdd});
  final VoidCallback onBack;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 70,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 23),
          ),
        ),
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Goals', style: AppTextStyles.screenTitle),
            SizedBox(height: 5),
            Text(
              'Track your progress and stay on target.',
              style: TextStyle(color: AppColors.greyText, fontSize: 11),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(
            onPressed: onAdd,
            tooltip: 'Set new goal',
            style: IconButton.styleFrom(backgroundColor: AppColors.lightGreen),
            icon: const Icon(Icons.add_rounded, color: AppColors.primaryGreen),
          ),
        ),
      ],
    ),
  );
}

class _WeeklyGoal extends StatelessWidget {
  const _WeeklyGoal();
  @override
  Widget build(BuildContext context) => GreenCard(
    child: Stack(
      children: [
        Positioned(
          right: -5,
          bottom: -3,
          child: Image.asset(
            AppAssets.goalsTop,
            width: 136,
            height: 98,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 104),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  _GoalIcon(Icons.track_changes_rounded),
                  SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Weekly Goal', style: AppTextStyles.label),
                        Text(
                          'Ride more. Greener tomorrows.',
                          style: TextStyle(
                            color: AppColors.greyText,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                '18 / 25 km',
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 11),
              const FractionallySizedBox(
                widthFactor: .82,
                alignment: Alignment.centerLeft,
                child: _Progress(.72, '72%'),
              ),
              const SizedBox(height: 8),
              const Text(
                '2 rides left this week',
                style: TextStyle(color: AppColors.greyText, fontSize: 10),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.percent,
    required this.progress,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String percent;
  final double progress;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GoalIcon(icon),
        const SizedBox(height: 9),
        Text(
          title,
          maxLines: 2,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          maxLines: 2,
          style: const TextStyle(color: AppColors.greyText, fontSize: 9.5),
        ),
        const SizedBox(height: 14),
        FittedBox(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.darkText,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 10),
        _Progress(progress, percent),
      ],
    ),
  );
}

class _Target extends StatelessWidget {
  const _Target({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.percent,
    required this.progress,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String percent;
  final double progress;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        _GoalIcon(icon),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.greyText,
                  fontSize: 9.5,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 84, child: _Progress(progress, percent)),
        const Icon(
          Icons.chevron_right_rounded,
          color: Color(0xFF98A2B3),
          size: 20,
        ),
      ],
    ),
  );
}

class _CompletedGoal extends StatelessWidget {
  const _CompletedGoal({
    required this.icon,
    required this.color,
    required this.title,
    required this.date,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String date;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _GoalIcon(icon, color: color),
            const Spacer(),
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.secondaryGreen,
              size: 20,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        const Text(
          'Completed!',
          style: TextStyle(color: AppColors.secondaryGreen, fontSize: 10),
        ),
        const SizedBox(height: 12),
        Text(
          date,
          style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9.5),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppTextStyles.sectionTitle)),
      const Text(
        'See All',
        style: TextStyle(
          color: AppColors.secondaryGreen,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
      const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.secondaryGreen,
        size: 18,
      ),
    ],
  );
}

class _GoalIcon extends StatelessWidget {
  const _GoalIcon(this.icon, {this.color = AppColors.secondaryGreen});
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: const BoxDecoration(
      color: AppColors.lightGreen,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: color, size: 21),
  );
}

class _Progress extends StatelessWidget {
  const _Progress(this.value, this.percent);
  final double value;
  final String percent;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 7,
            color: AppColors.secondaryGreen,
            backgroundColor: AppColors.lightBorder,
          ),
        ),
      ),
      const SizedBox(width: 7),
      Text(
        percent,
        style: const TextStyle(
          color: AppColors.greyText,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
