import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../services/app_data_store.dart';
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
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final cached = AppDataStore.instance.goalsData;
    if (cached != null) _goals = cached;
    _loadGoals();
  }

  Future<void> _loadGoals({bool force = false}) async {
    if (force) AppDataStore.instance.goalsData = null;
    if (mounted) setState(() => _loading = true);
    try {
      final response = await _api.goals();
      final raw = response['data'];
      final goals = raw is List
          ? raw.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[];
      AppDataStore.instance.goalsData = goals;
      if (!mounted) return;
      setState(() {
        _goals = goals;
        _error = null;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.message ?? 'Unable to load goals.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openNewGoal(BuildContext context) async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const SetNewGoalScreen()),
    );
    if (created == true && context.mounted) {
      await _loadGoals(force: true);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Goal created successfully')),
        );
      }
    }
  }

  void _onNavTap(BuildContext context, int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 3,
    onMore: () => MoreOptionsSheet.show(context),
  );

  List<Map<String, dynamic>> get _activeGoals =>
      _goals.where((goal) => goal['status'] == 'active' && goal['system_key'] == null).toList();

  List<Map<String, dynamic>> get _completedGoals =>
      _goals.where((goal) => goal['status'] == 'completed').toList()..sort(
        (a, b) => (b['completed_at']?.toString() ?? '').compareTo(
          a['completed_at']?.toString() ?? '',
        ),
      );

  List<Map<String, dynamic>> get _expiredGoals =>
      _goals.where((goal) => goal['status'] == 'expired').toList();

  Map<String, dynamic>? _weeklySystemGoal(String key) {
    for (final goal in _goals) {
      if (goal['system_key'] == key && goal['is_current_period'] == true) {
        return goal;
      }
    }
    return null;
  }

  Map<String, dynamic>? get _featuredGoal {
    // Active goals take priority over completed goals, regardless of API order.
    final active = _activeGoals;
    final today = DateUtils.dateOnly(DateTime.now());
    final available = active.isNotEmpty
        ? active
        : _completedGoals.where((goal) {
            if (goal['system_key'] != null) return false;
            final start = DateTime.tryParse('${goal['period_start'] ?? ''}');
            final end = DateTime.tryParse('${goal['period_end'] ?? ''}');
            return start != null &&
                end != null &&
                !today.isBefore(start) &&
                !today.isAfter(end);
          }).toList();

    if (available.isEmpty) return null;
    return available.firstWhere(
      (goal) => goal['type'] == 'distance' && goal['period'] == 'weekly',
      orElse: () => available.firstWhere(
        (goal) => goal['type'] == 'distance',
        orElse: () => available.first,
      ),
    );
  }

  void _showAllCompletedGoals() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => _CompletedGoalsScreen(goals: _completedGoals),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarDividerColor: AppColors.white,
      ),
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
              child: RefreshIndicator(
                onRefresh: () => _loadGoals(force: true),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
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
                        loading: _loading,
                        onBack: () => Navigator.of(context).maybePop(),
                        onRefresh: () => _loadGoals(force: true),
                        onAdd: () => _openNewGoal(context),
                      ),
                      if (_error != null) ...[
                        _ErrorCard(message: _error!, onRetry: _loadGoals),
                        const SizedBox(height: 14),
                      ],
                      _WeeklyGoal(goal: _featuredGoal),
                      const SizedBox(height: 16),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _GoalSummary(
                                goal: _weeklySystemGoal('weekly_rides'),
                                type: 'rides',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _GoalSummary(
                                goal: _weeklySystemGoal('weekly_co2'),
                                type: 'co2',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _SectionTitle(
                        title: 'Current Targets',
                        count: '${_activeGoals.length}',
                      ),
                      const SizedBox(height: 12),
                      if (_activeGoals.isEmpty)
                        const _EmptyCard(message: 'No active goals yet.')
                      else
                        for (final goal in _activeGoals) ...[
                          _GoalRow(goal: goal),
                          const SizedBox(height: 10),
                        ],
                      if (_expiredGoals.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        _SectionTitle(
                          title: 'Expired Goals',
                          count: '${_expiredGoals.length}',
                        ),
                        const SizedBox(height: 12),
                        for (final goal in _expiredGoals) ...[
                          _GoalRow(goal: goal),
                          const SizedBox(height: 10),
                        ],
                      ],
                      const SizedBox(height: 14),
                      _SectionTitle(
                        title: 'Completed Goals',
                        onSeeAll: _completedGoals.length > 2
                            ? _showAllCompletedGoals
                            : null,
                      ),
                      const SizedBox(height: 12),
                      if (_completedGoals.isEmpty)
                        const _EmptyCard(
                          message: 'Completed goals will appear here.',
                        )
                      else
                        _CompletedGoalsGrid(
                          goals: _completedGoals.take(2).toList(),
                        ),
                      const SizedBox(height: 16),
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
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.loading,
    required this.onBack,
    required this.onRefresh,
    required this.onAdd,
  });

  final bool loading;
  final VoidCallback onBack;
  final VoidCallback onRefresh;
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
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: loading ? null : onRefresh,
                tooltip: 'Refresh goals',
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                onPressed: onAdd,
                tooltip: 'Set new goal',
                style: IconButton.styleFrom(backgroundColor: AppColors.lightGreen),
                icon: const Icon(Icons.add_rounded, color: AppColors.primaryGreen),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _WeeklyGoal extends StatelessWidget {
  const _WeeklyGoal({required this.goal});

  final Map<String, dynamic>? goal;

  @override
  Widget build(BuildContext context) => GreenCard(
    child: LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _GoalIcon(Icons.track_changes_rounded),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  goal == null ? 'Your Goal' : _summaryTitle(goal!),
                  style: AppTextStyles.label.copyWith(height: 1.2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal == null
                          ? 'No active goal set.'
                          : _goalProgressLabel(goal!),
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 11),
                    _Progress(
                      _progress(goal),
                      '${(_progress(goal) * 100).round()}%',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      goal == null
                          ? 'Set a goal to start tracking.'
                          : '${_formatValue(_remaining(goal!), goal!['unit'])} remaining',
                      style: const TextStyle(
                        color: AppColors.greyText,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              if (constraints.maxWidth >= 230 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 18) ...[
                const SizedBox(width: 12),
                Image.asset(
                  AppAssets.goalsTop,
                  width: constraints.maxWidth < 300 ? 76 : 112,
                  height: 90,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({required this.goal, required this.type});

  final Map<String, dynamic>? goal;
  final String type;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GoalIcon(_goalIcon(type)),
        const SizedBox(height: 9),
        Text(
          type == 'rides' ? 'Weekly Rides' : 'Weekly CO₂ Saving Goal',
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          goal == null ? 'Weekly target' : _goalDateRange(context, goal!),
          style: const TextStyle(
            color: AppColors.greyText,
            fontSize: 9.5,
            height: 1.25,
          ),
        ),
        const Spacer(),
        const SizedBox(height: 14),
        Text(
          goal == null ? '—' : _goalProgressLabel(goal!),
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        _Progress(_progress(goal), '${(_progress(goal) * 100).round()}%'),
      ],
    ),
  );
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.goal});

  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(12),
    child: Row(
      children: [
        _GoalIcon(_goalIcon(goal['type'])),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      '${_typeLabel(goal['type'])} • ${goal['period'] ?? ''}',
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      _goalProgressLabel(goal),
                      style: const TextStyle(
                        color: AppColors.darkText,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_statusLabel(goal['status'])} · ${_goalDateRange(context, goal)}',
                style: const TextStyle(
                  color: AppColors.greyText,
                  fontSize: 9.5,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              _Progress(_progress(goal), '${(_progress(goal) * 100).round()}%'),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CompletedGoal extends StatelessWidget {
  const _CompletedGoal({required this.goal});

  final Map<String, dynamic> goal;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.all(13),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: goal['type'] == 'rides'
                    ? const Color(0xFFFFF7CC)
                    : AppColors.lightGreen,
                shape: BoxShape.circle,
              ),
              child: Icon(
                goal['type'] == 'rides'
                    ? Icons.emoji_events_rounded
                    : Icons.eco_outlined,
                color: goal['type'] == 'rides'
                    ? const Color(0xFFD3A000)
                    : AppColors.secondaryGreen,
                size: 18,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.secondaryGreen,
              size: 17,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _completedGoalTitle(goal),
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Completed!',
          style: TextStyle(color: AppColors.secondaryGreen, fontSize: 10),
        ),
        const SizedBox(height: 12),
        Text(
          _completionDate(context, goal['completed_at']),
          style: const TextStyle(color: Color(0xFF98A2B3), fontSize: 9.5),
        ),
      ],
    ),
  );
}

class _CompletedGoalsGrid extends StatelessWidget {
  const _CompletedGoalsGrid({required this.goals});

  final List<Map<String, dynamic>> goals;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var index = 0; index < goals.length; index += 2) ...[
        if (index > 0) const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _CompletedGoal(goal: goals[index])),
              const SizedBox(width: 12),
              Expanded(
                child: index + 1 < goals.length
                    ? _CompletedGoal(goal: goals[index + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}

class _CompletedGoalsScreen extends StatelessWidget {
  const _CompletedGoalsScreen({required this.goals});

  final List<Map<String, dynamic>> goals;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Completed Goals'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.darkText,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
              child: _CompletedGoalsGrid(goals: goals),
            ),
          ),
        ),
      ),
    ),
  );
}

String _completedGoalTitle(Map<String, dynamic> goal) {
  final target = _formatValue(goal['target'], goal['unit']);
  return switch (goal['type']) {
    'rides' => '$target completed',
    'distance' => '$target milestone',
    'co2' => '$target CO₂ saved',
    'duration' => '$target of riding',
    'active_days' => '$target active',
    _ => _typeLabel(goal['type']),
  };
}

String _completionDate(BuildContext context, Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  return date == null
      ? 'Date unavailable'
      : MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => GreenCard(
    color: const Color(0xFFFFF2F2),
    child: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: AppColors.red),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(color: AppColors.red))),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => GreenCard(
    child: Text(message, style: const TextStyle(color: AppColors.greyText)),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.count, this.onSeeAll});

  final String title;
  final String? count;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: AppTextStyles.sectionTitle)),
      if (count != null)
        Text(
          count!,
          style: const TextStyle(
            color: AppColors.secondaryGreen,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      if (onSeeAll != null)
        TextButton(
          onPressed: onSeeAll,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.secondaryGreen,
            padding: EdgeInsets.zero,
            minimumSize: const Size(64, 40),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('See All', style: TextStyle(fontSize: 12)),
              Icon(Icons.chevron_right_rounded, size: 17),
            ],
          ),
        ),
    ],
  );
}

class _GoalIcon extends StatelessWidget {
  const _GoalIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: const BoxDecoration(
      color: AppColors.lightGreen,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: AppColors.secondaryGreen, size: 21),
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

String _typeLabel(Object? type) => switch (type?.toString()) {
  'distance' => 'Distance',
  'rides' => 'Number of Rides',
  'duration' => 'Active Time',
  'active_days' => 'Active Days',
  'co2' => 'CO₂ Saving',
  _ => 'Goal',
};

String _summaryTitle(Map<String, dynamic> goal) {
  final period = switch (goal['period']) {
    'weekly' => 'Weekly',
    'monthly' => 'Monthly',
    _ => '',
  };
  final type = switch (goal['type']) {
    'rides' => 'Rides',
    'co2' => 'CO₂ Saving Goal',
    _ => _typeLabel(goal['type']),
  };
  return [period, type].where((value) => value.isNotEmpty).join(' ');
}

String _goalDateRange(BuildContext context, Map<String, dynamic> goal) {
  final start = DateTime.tryParse('${goal['period_start'] ?? ''}');
  final end = DateTime.tryParse('${goal['period_end'] ?? ''}');
  if (start == null || end == null) return 'Goal period unavailable';
  final dates = MaterialLocalizations.of(context);
  return '${dates.formatShortDate(start)} – ${dates.formatShortDate(end)}';
}

IconData _goalIcon(Object? type) => switch (type?.toString()) {
  'rides' => Icons.pedal_bike_rounded,
  'duration' => Icons.timer_outlined,
  'active_days' => Icons.calendar_today_rounded,
  'co2' => Icons.eco_outlined,
  _ => Icons.route_outlined,
};

String _statusLabel(Object? status) => switch (status?.toString()) {
  'completed' => 'Completed',
  'expired' => 'Expired',
  _ => 'Active',
};

double _progress(Map<String, dynamic>? goal) =>
    ((goal?['progress'] as num?) ?? 0).clamp(0, 1).toDouble();

num _remaining(Map<String, dynamic> goal) {
  final target = (goal['target'] as num?) ?? 0;
  final current = (goal['current'] as num?) ?? 0;
  return target > current ? target - current : 0;
}

String _goalProgressLabel(Map<String, dynamic> goal) {
  if (goal['unit'] == 'grams') {
    final current = ((goal['current'] as num?) ?? 0) / 1000;
    final target = ((goal['target'] as num?) ?? 0) / 1000;
    final currentLabel = current.toStringAsFixed(current < 1 ? 2 : 1);
    final targetLabel = target.toStringAsFixed(target < 1 ? 2 : 1);
    return '$currentLabel / $targetLabel kg';
  }
  if (goal['unit'] == 'rides') {
    final current = (goal['current'] as num?)?.round() ?? 0;
    final target = (goal['target'] as num?)?.round() ?? 0;
    return '$current/$target rides';
  }
  return '${_formatValue(goal['current'], goal['unit'])} / ${_formatValue(goal['target'], goal['unit'])}';
}

String _formatValue(Object? value, Object? unit) {
  final number = value is num ? value.toDouble() : 0;
  switch (unit?.toString()) {
    case 'meters':
      return '${(number / 1000).toStringAsFixed(number % 1000 == 0 ? 0 : 1)} km';
    case 'seconds':
      return '${(number / 60).round()} min';
    case 'grams':
      return number >= 1000
          ? '${(number / 1000).toStringAsFixed(1)} kg'
          : '${number.round()} g';
    case 'days':
      return '${number.round()} days';
    case 'rides':
      return '${number.round()} rides';
    default:
      return number.round().toString();
  }
}
