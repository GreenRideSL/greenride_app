import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/goal_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';

class SetNewGoalScreen extends StatefulWidget {
  const SetNewGoalScreen({super.key});

  @override
  State<SetNewGoalScreen> createState() => _SetNewGoalScreenState();
}

class _SetNewGoalScreenState extends State<SetNewGoalScreen> {
  String _goalType = 'Distance';
  String _period = 'Weekly';
  int _target = 25;

  static const _goalTypes = <(String, String, IconData)>[
    ('Distance', 'Ride a certain amount of km', Icons.pedal_bike_rounded),
    (
      'Number of Rides',
      'Complete a set number of rides',
      Icons.calendar_month_rounded,
    ),
    ('Active Time', 'Spend time riding', Icons.timer_outlined),
    ('Active Days', 'Stay consistent each week', Icons.schedule_rounded),
    ('CO₂ Saving', 'Reduce your carbon footprint', Icons.eco_outlined),
  ];

  String get _targetLabel => switch (_goalType) {
    'Distance' => 'Target Distance',
    'Number of Rides' => 'Target Rides',
    'Active Time' => 'Target Active Time',
    'Active Days' => 'Target Active Days',
    _ => 'CO₂ Saving Target',
  };

  String get _targetUnit => switch (_goalType) {
    'Distance' => 'km',
    'Number of Rides' => 'rides',
    'Active Time' => 'hours',
    'Active Days' => 'days',
    _ => 'kg CO₂',
  };

  void _selectGoalType(String type) {
    setState(() {
      _goalType = type;
      _target = switch (type) {
        'Distance' => 25,
        'Number of Rides' => 5,
        'Active Time' => 5,
        'Active Days' => 5,
        _ => 10,
      };
    });
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _saveGoal() async {
    final type = switch (_goalType) {
      'Distance' => 'distance',
      'Number of Rides' => 'rides',
      'Active Time' => 'duration',
      'Active Days' => 'active_days',
      _ => 'co2',
    };
    final target = switch (type) {
      'distance' || 'co2' => _target * 1000,
      'duration' => _target * 3600,
      _ => _target,
    };
    try {
      await GreenRideApi().createGoal({
        'client_goal_id': _uuid(),
        'type': type,
        'target': target,
        'period': _period == 'Monthly' ? 'monthly' : 'weekly',
      });
      AppDataStore.instance.goalsData = null;
      AppDataStore.instance.dashboardData = null;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Goal created successfully')),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 422
          ? 'Please check the goal details.'
          : error.message ?? 'Unable to create the goal.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
                  _Header(onBack: () => Navigator.of(context).maybePop()),
                  const SizedBox(height: 8),
                  const Text(
                    'Small steps. A greener tomorrow.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: 22),
                  const _GoalHero(),
                  const SizedBox(height: 26),
                  const _SectionTitle('Goal Type'),
                  const SizedBox(height: 5),
                  const Text(
                    'Choose what you want to achieve',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: 13),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth < 350 ? 1 : 2;
                      final width = columns == 1
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 12) / 2;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final option in _goalTypes)
                            SizedBox(
                              width: width,
                              height: 125,
                              child: GoalCard(
                                icon: option.$3,
                                title: option.$1,
                                subtitle: option.$2,
                                selected: _goalType == option.$1,
                                onTap: () => _selectGoalType(option.$1),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 27),
                  _SectionTitle(_targetLabel),
                  const SizedBox(height: 13),
                  _TargetSelector(
                    value: _target,
                    unit: _targetUnit,
                    onDecrease: _target > 1
                        ? () => setState(() => _target--)
                        : null,
                    onIncrease: () => setState(() => _target++),
                  ),
                  const SizedBox(height: 27),
                  const _SectionTitle('Time Period'),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      for (var index = 0; index < 2; index++) ...[
                        Expanded(
                          child: _PeriodButton(
                            label: const ['Weekly', 'Monthly'][index],
                            selected:
                                _period ==
                                const ['Weekly', 'Monthly'][index],
                            onTap: () => setState(
                              () => _period = const ['Weekly', 'Monthly'][index],
                            ),
                          ),
                        ),
                        if (index < 1) const SizedBox(width: 9),
                      ],
                    ],
                  ),
                  const SizedBox(height: 32),
                  PrimaryGreenButton(label: 'Set Goal', onPressed: _saveGoal),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 54,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 22),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 52),
          child: Text(
            'Set New Goal',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.screenTitle,
          ),
        ),
      ],
    ),
  );
}

class _GoalHero extends StatelessWidget {
  const _GoalHero();

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1774 / 887,
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14101828),
            blurRadius: 12,
            offset: Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        AppAssets.setNewGoalTop,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        semanticLabel: 'Ride today for a brighter tomorrow. Set a goal. Make a difference.',
      ),
    ),
  );
}

class _TargetSelector extends StatelessWidget {
  const _TargetSelector({
    required this.value,
    required this.unit,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
  final String unit;
  final VoidCallback? onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          tooltip: 'Decrease target',
          onPressed: onDecrease,
        ),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$value',
                style: const TextStyle(
                  color: AppColors.darkText,
                  fontSize: 32,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                unit,
                style: const TextStyle(
                  color: AppColors.greyText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        _StepButton(
          icon: Icons.add_rounded,
          tooltip: 'Increase target',
          onPressed: onIncrease,
        ),
      ],
    ),
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: tooltip,
    icon: Icon(icon),
    color: AppColors.primaryGreen,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.lightGreen,
      minimumSize: const Size(50, 50),
    ),
  );
}

class _PeriodButton extends StatelessWidget {
  const _PeriodButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.lightGreen : AppColors.white,
    shape: StadiumBorder(
      side: BorderSide(
        color: selected ? AppColors.primaryGreen : AppColors.lightBorder,
        width: selected ? 1.5 : 1,
      ),
    ),
    child: InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? AppColors.primaryGreen : AppColors.greyText,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: AppTextStyles.sectionTitle);
}
