import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/goal_card.dart';
import '../../core/widgets/primary_green_button.dart';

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
    ('Active Days', 'Stay consistent each week', Icons.schedule_rounded),
    ('CO₂ Saving', 'Reduce your carbon footprint', Icons.eco_outlined),
  ];

  void _saveGoal() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Goal created successfully')),
      );
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted) Navigator.of(context).pop(true);
    });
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
                                onTap: () =>
                                    setState(() => _goalType = option.$1),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 27),
                  const _SectionTitle('Target Distance'),
                  const SizedBox(height: 13),
                  _TargetSelector(
                    value: _target,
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
                      for (var index = 0; index < 3; index++) ...[
                        Expanded(
                          child: _PeriodButton(
                            label: const ['Weekly', 'Monthly', 'Custom'][index],
                            selected:
                                _period ==
                                const ['Weekly', 'Monthly', 'Custom'][index],
                            onTap: () => setState(
                              () => _period = const [
                                'Weekly',
                                'Monthly',
                                'Custom',
                              ][index],
                            ),
                          ),
                        ),
                        if (index < 2) const SizedBox(width: 9),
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
  Widget build(BuildContext context) => Container(
    height:
        ((MediaQuery.sizeOf(context).width -
                    (AppSpacing.screenHorizontal * 2)) /
                2)
            .clamp(140, 174)
            .toDouble(),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      color: const Color(0xFFE6F2E8),
      boxShadow: const [
        BoxShadow(
          color: Color(0x14101828),
          blurRadius: 12,
          offset: Offset(0, 5),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const Positioned.fill(child: CustomPaint(painter: _GoalHeroPainter())),
        Positioned.fill(
          child: Image.asset(
            AppAssets.setNewGoalTop,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
        ),
      ],
    ),
  );
}

class _GoalHeroPainter extends CustomPainter {
  const _GoalHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDDF3FC),
    );
    final skyline = Paint()..color = const Color(0xFF9BBCC8);
    for (final rect in <Rect>[
      Rect.fromLTWH(size.width * .47, 39, 15, 67),
      Rect.fromLTWH(size.width * .52, 58, 17, 48),
      Rect.fromLTWH(size.width * .58, 27, 20, 79),
      Rect.fromLTWH(size.width * .65, 49, 16, 57),
      Rect.fromLTWH(size.width * .72, 35, 18, 71),
    ]) {
      canvas.drawRect(rect, skyline);
    }
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .61, size.width, size.height * .39),
      Paint()..color = const Color(0xFF9FD09D),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * .67, size.width, size.height * .15),
      Paint()..color = const Color(0xFF9BD4E5),
    );
    final path = Path()
      ..moveTo(0, size.height * .88)
      ..quadraticBezierTo(
        size.width * .49,
        size.height * .76,
        size.width,
        size.height * .88,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFD9D1BF));

    final tree = Paint()..color = const Color(0xFF4F984B);
    for (final item in <(Offset, double)>[
      (Offset(size.width * .04, 12), 31),
      (Offset(size.width * .14, 7), 22),
      (Offset(size.width * .84, 14), 35),
      (Offset(size.width * .96, 27), 39),
      (Offset(size.width * .4, 92), 19),
    ]) {
      canvas.drawCircle(item.$1, item.$2, tree);
    }

    final fade = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF8FBF8), Color(0xEAF8FBF8), Color(0x00F8FBF8)],
        stops: [0, .6, 1],
      ).createShader(Rect.fromLTWH(0, 0, size.width * .58, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width * .6, size.height), fade);

    final bicycle = Paint()
      ..color = const Color(0xFF006B3B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rear = Offset(size.width * .62, size.height * .82);
    final front = Offset(size.width * .88, size.height * .82);
    final radius = size.height * .14;
    canvas.drawCircle(rear, radius, bicycle);
    canvas.drawCircle(front, radius, bicycle);
    final crank = Offset(size.width * .75, size.height * .79);
    final seat = Offset(size.width * .7, size.height * .59);
    final handle = Offset(size.width * .84, size.height * .55);
    canvas.drawLine(rear, crank, bicycle);
    canvas.drawLine(crank, seat, bicycle);
    canvas.drawLine(seat, rear, bicycle);
    canvas.drawLine(crank, front, bicycle);
    canvas.drawLine(handle, front, bicycle);
    canvas.drawLine(seat, handle, bicycle);
    canvas.drawLine(seat.translate(-8, -2), seat.translate(7, -2), bicycle);

    final rider = Paint()
      ..color = const Color(0xFF1D2939)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final hip = Offset(size.width * .73, size.height * .48);
    final shoulder = Offset(size.width * .69, size.height * .28);
    final head = Offset(size.width * .67, size.height * .17);
    canvas.drawCircle(head, 8, Paint()..color = const Color(0xFFB77451));
    canvas.drawLine(hip, shoulder, rider);
    canvas.drawLine(shoulder, handle, rider..strokeWidth = 5);
    canvas.drawLine(hip, crank, rider);
    canvas.drawLine(hip, seat, rider);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TargetSelector extends StatelessWidget {
  const _TargetSelector({
    required this.value,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int value;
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
              const Text(
                'km',
                style: TextStyle(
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
