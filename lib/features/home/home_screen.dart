import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_item.dart';
import '../../services/app_data_store.dart';
import '../goals/set_new_goal_screen.dart';
import '../goals/goals_screen.dart';
import '../rides/ride_history_screen.dart';
import '../more/more_options_sheet.dart';
import '../profile/profile_screen.dart';
import '../achievements/achievements_screen.dart';

final homeRouteObserver = RouteObserver<PageRoute<dynamic>>();

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onLogout});

  final Future<void> Function()? onLogout;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with RouteAware {
  bool _showMore = false;
  Map<String, dynamic>? _dashboard;

  @override
  void initState() {
    super.initState();
    _dashboard = AppDataStore.instance.dashboardData;
    _loadDashboard();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute<dynamic>) homeRouteObserver.subscribe(this, route);
  }

  @override
  void didPopNext() => _loadDashboard(refresh: true);

  @override
  void dispose() {
    homeRouteObserver.unsubscribe(this);
    super.dispose();
  }

  Future<void> _loadDashboard({bool refresh = false}) async {
    final data = await AppDataStore.instance.loadDashboard(refresh: refresh);
    if (data != null && mounted) setState(() => _dashboard = data);
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _onNavTap(BuildContext context, int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: _showMore ? 4 : 0,
    onHome: () {
      if (_showMore) setState(() => _showMore = false);
    },
    onMore: () => setState(() => _showMore = true),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_showMore,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _showMore) setState(() => _showMore = false);
    },
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: AppColors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        bottomNavigationBar: AppBottomNav(
          currentIndex: _showMore ? 4 : 0,
          onTap: (index) => _onNavTap(context, index),
        ),
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: RefreshIndicator(
                    onRefresh: () => _loadDashboard(refresh: true),
                    child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      AppSpacing.md,
                      AppSpacing.screenHorizontal,
                      AppSpacing.xl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Header(
                          onProfileTap: () => _open(
                            context,
                            ProfileScreen(onLogout: widget.onLogout),
                          ),
                        ),
                        const SizedBox(height: 28),
                        ValueListenableBuilder<Map<String, dynamic>?>(
                          valueListenable: AppDataStore.instance.profileListenable,
                          builder: (context, profile, _) => _Hero(
                            userName: (profile?['name'] as String?) ??
                                ((_dashboard?['user'] as Map<String, dynamic>?)?['name'] as String?) ?? '',
                            onSetTarget: () =>
                                _open(context, const SetNewGoalScreen()),
                          ),
                        ),
                        const SizedBox(height: 20),
                        _GreenIndexCard(
                          greenIndex: _dashboard?['green_index'] as Map<String, dynamic>?,
                        ),
                        const SizedBox(height: 16),
                        _StatsStrip(
                          summary: _dashboard?['summary'] as Map<String, dynamic>?,
                        ),
                        const SizedBox(height: 16),
                        _GoalsCard(
                          weeklyGoal: _dashboard?['weekly_goal'] as Map<String, dynamic>?,
                          onSeeAll: () => _open(context, const GoalsScreen()),
                        ),
                        const SizedBox(height: 16),
                        _AchievementsCard(
                          badges: (_dashboard?['achievement_preview'] as List?) ?? const [],
                          onSeeAll: () => _open(context, const AchievementsScreen()),
                        ),
                        const SizedBox(height: 16),
                        _ActivityCard(
                          activity: _dashboard?['activity'] as Map<String, dynamic>?,
                          onViewAll: () => _open(context, const RideHistoryScreen()),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
              ),
            ),
            if (_showMore) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _showMore = false),
                  child: const ColoredBox(color: Color(0x5C101828)),
                ),
              ),
              Positioned(
                right: 18,
                bottom: 0,
                child: MoreOptionsSheet(
                  onClose: () => setState(() => _showMore = false),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _GreenRideBrandMark(),
            const SizedBox(height: 4),
            const Text(
              'RIDE TODAY. A GREENER TOMORROW.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.greyText,
                fontSize: 8.2,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.25,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 14),
      ProfileAvatar(size: 56, onTap: onProfileTap),
    ],
  );
}

class _GreenRideBrandMark extends StatelessWidget {
  const _GreenRideBrandMark();

  @override
  Widget build(BuildContext context) => Transform.translate(
    offset: const Offset(-3, 0),
    child: Image.asset(
      AppAssets.greenrideWordmark,
      width: 126,
      height: 48,
      fit: BoxFit.contain,
      alignment: Alignment.centerLeft,
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onSetTarget, required this.userName});

  final VoidCallback onSetTarget;
  final String userName;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Expanded(
        flex: 7,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                userName.isEmpty ? 'Welcome Back!' : 'Welcome Back,\n$userName!',
                style: AppTextStyles.display,
                softWrap: false,
                maxLines: 2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ready to make an impact today?',
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: PrimaryGreenButton(
                label: 'Set Weekly Target',
                onPressed: onSetTarget,
                leadingIcon: Icons.adjust_rounded,
                expand: false,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 4),
      const Expanded(flex: 3, child: _HeroBikeArtwork()),
    ],
  );
}

class _HeroBikeArtwork extends StatelessWidget {
  const _HeroBikeArtwork();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 132,
    child: CustomPaint(painter: _HeroBikePainter()),
  );
}

class _HeroBikePainter extends CustomPainter {
  const _HeroBikePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 118;
    final sy = size.height / 132;
    Offset point(double x, double y) => Offset(x * sx, y * sy);

    final background = Paint()..color = const Color(0xFFE8F9EF);
    final blob = Path()
      ..moveTo(size.width * .13, size.height * .46)
      ..quadraticBezierTo(
        size.width * .23,
        size.height * .06,
        size.width * .66,
        size.height * .05,
      )
      ..quadraticBezierTo(
        size.width * 1.03,
        size.height * .08,
        size.width * .98,
        size.height * .42,
      )
      ..lineTo(size.width, size.height * .94)
      ..lineTo(size.width * .3, size.height * .94)
      ..quadraticBezierTo(
        size.width * .03,
        size.height * .78,
        size.width * .13,
        size.height * .46,
      )
      ..close();
    canvas.drawPath(blob, background);

    final green = Paint()
      ..color = const Color(0xFF278C55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.7 * ((sx + sy) / 2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final faint = Paint()
      ..color = const Color(0xFF9CDAB7)
      ..style = PaintingStyle.fill;

    final rear = point(24, 89);
    final front = point(94, 89);
    final wheelRadius = 19.5 * sx;
    canvas.drawCircle(rear, wheelRadius, green);
    canvas.drawCircle(front, wheelRadius, green);
    for (var index = 0; index < 18; index++) {
      final angle = index * 3.141592653589793 * 2 / 18;
      final offset = Offset(
        wheelRadius * 1.18 * math.cos(angle),
        wheelRadius * 1.18 * math.sin(angle),
      );
      canvas.drawCircle(rear + offset, 1.05 * sx, faint);
      canvas.drawCircle(front + offset, 1.05 * sx, faint);
    }

    final crank = point(57, 87);
    final seatPost = point(49, 51);
    final handle = point(79, 53);
    canvas.drawLine(rear, crank, green);
    canvas.drawLine(crank, seatPost, green);
    canvas.drawLine(seatPost, rear, green);
    canvas.drawLine(seatPost, handle, green);
    canvas.drawLine(handle, crank, green);
    canvas.drawLine(handle, front, green);
    canvas.drawLine(point(76, 44), handle, green);
    canvas.drawLine(point(75, 44), point(86, 44), green);
    canvas.drawLine(point(45, 47), point(55, 47), green);
    canvas.drawLine(seatPost, point(45, 47), green);
    canvas.drawCircle(crank, 3.4 * sx, green);
    canvas.drawLine(crank, point(64, 92), green);
    canvas.drawLine(point(64, 92), point(70, 92), green);
    canvas.drawCircle(
      point(57, 87),
      1.4 * sx,
      Paint()..color = const Color(0xFF278C55),
    );

    final leaf = Path()
      ..moveTo(point(63, 33).dx, point(63, 33).dy)
      ..quadraticBezierTo(
        point(65, 22).dx,
        point(74, 20).dy,
        point(76, 19).dx,
        point(76, 19).dy,
      )
      ..quadraticBezierTo(
        point(75, 29).dx,
        point(75, 29).dy,
        point(63, 33).dx,
        point(63, 33).dy,
      )
      ..close();
    canvas.drawPath(
      leaf,
      Paint()
        ..color = const Color(0xFF49C878)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GreenIndexCard extends StatelessWidget {
  const _GreenIndexCard({this.greenIndex});

  final Map<String, dynamic>? greenIndex;

  num? get _value => greenIndex?['value'] as num?;
  String get _label => greenIndex?['label'] as String? ?? 'Unavailable';

  @override
  Widget build(BuildContext context) => GreenCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Green Index', style: AppTextStyles.sectionTitle),
                  SizedBox(height: 2),
                  Text(
                    'Your overall eco impact this week',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.softGrey,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.lightBorder),
              ),
              child: const Text(
                'This Week',
                style: TextStyle(color: AppColors.greyText, fontSize: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: ((_value ?? 0) / 100).clamp(0.0, 1.0),
                      strokeWidth: 11,
                      strokeCap: StrokeCap.round,
                      backgroundColor: AppColors.lightGreen,
                      color: AppColors.secondaryGreen,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _value?.toStringAsFixed(1) ?? '—',
                        style: TextStyle(
                          color: AppColors.darkText,
                          fontSize: 33,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _label,
                        style: TextStyle(
                          color: AppColors.secondaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                constraints: const BoxConstraints(minHeight: 112),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppColors.lightGreen,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.mutedGreen),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.eco_rounded,
                      color: AppColors.primaryGreen,
                      size: 24,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greenIndex?['weekly_green_points'] is num
                                ? "${greenIndex!['weekly_green_points']} Green Points earned this week."
                                : 'Record replacement trips to build your Green Index.',
                            style: TextStyle(
                              color: AppColors.darkText,
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 7),
                          Text(
                            'Keep up the green momentum!',
                            style: TextStyle(
                              color: AppColors.greyText,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({this.summary});

  final Map<String, dynamic>? summary;

  @override
  Widget build(BuildContext context) => GreenCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
    child: IntrinsicHeight(
      child: Row(
        children: [
          Expanded(
            child: StatItem(
              icon: Icons.energy_savings_leaf_outlined,
              label: 'Green Points',
              value: '${summary?['green_points'] ?? '—'}',
            ),
          ),
          VerticalDivider(width: 14, color: AppColors.lightBorder),
          Expanded(
            child: StatItem(
              icon: Icons.pedal_bike_rounded,
              label: 'Total Rides',
              value: '${summary?['total_rides'] ?? '—'}',
            ),
          ),
          VerticalDivider(width: 14, color: AppColors.lightBorder),
          Expanded(
            child: StatItem(
              icon: Icons.route_outlined,
              label: 'Distance',
              value: summary?['distance_m'] is num
                  ? '${((summary!['distance_m'] as num) / 1000).toStringAsFixed(1)} km'
                  : '—',
            ),
          ),
        ],
      ),
    ),
  );
}

class _GoalsCard extends StatelessWidget {
  const _GoalsCard({this.weeklyGoal, required this.onSeeAll});

  final Map<String, dynamic>? weeklyGoal;
  final VoidCallback onSeeAll;
  String get _period => weeklyGoal?['period'] == 'monthly' ? 'month' : 'week';
  String get _periodTitle => _period == 'month' ? 'Monthly' : 'Weekly';

  String get _title => switch (weeklyGoal?['type']) {
    'distance' => '$_periodTitle distance',
    'duration' => '$_periodTitle riding time',
    'rides' => '$_periodTitle rides',
    'active_days' => '$_periodTitle active days',
    'co2' => '$_periodTitle CO₂ saved',
    _ => '$_periodTitle goal',
  };

  String _amount(num amount) {
    final (value, unit) = switch (weeklyGoal?['unit']) {
      'meters' => (amount / 1000, 'km'),
      'seconds' => (amount / 60, 'min'),
      'grams' when amount < 1000 => (amount, 'g'),
      'grams' => (amount / 1000, 'kg'),
      'days' => (amount, amount == 1 ? 'day' : 'days'),
      'rides' => (amount, amount == 1 ? 'ride' : 'rides'),
      _ => (amount, ''),
    };
    return '${value.toStringAsFixed(value % 1 == 0 ? 0 : 1)} $unit'.trimRight();
  }

  double get _progress => ((weeklyGoal?['progress'] as num?) ?? 0).clamp(0, 1).toDouble();

  @override
  Widget build(BuildContext context) => GreenCard(
    child: Column(
      children: [
        SectionHeader(
          title: 'My Goals',
          actionLabel: 'See All',
          onAction: onSeeAll,
        ),
        const SizedBox(height: 10),
        if (weeklyGoal != null) Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: AppColors.lightGreen,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.track_changes_rounded,
                color: AppColors.primaryGreen,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _title,
                          style: AppTextStyles.caption,
                        ),
                      ),
                      Text(
                        '${(_progress * 100).round()}%',
                        style: TextStyle(
                          color: AppColors.greyText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 2),
                  Text(
                    '${_amount((weeklyGoal?['current'] as num?) ?? 0)} / ${_amount((weeklyGoal?['target'] as num?) ?? 0)}',
                    style: TextStyle(
                      color: AppColors.darkText,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.all(Radius.circular(10)),
                    child: LinearProgressIndicator(
                      minHeight: 10,
                      value: _progress,
                      backgroundColor: Color(0xFFE1E9E4),
                      color: AppColors.secondaryGreen,
                    ),
                  ),
                  SizedBox(height: 7),
                  Text(
                    _progress >= 1 ? '$_periodTitle goal completed' : '${_amount(math.max(0, ((weeklyGoal?['target'] as num?) ?? 0) - ((weeklyGoal?['current'] as num?) ?? 0)))} left this $_period',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
          ],
        ),
        if (weeklyGoal == null || weeklyGoal?['system_key'] != null) ...[
          const SizedBox(height: 14),
          const Text('Make your next ride count. Set a personal goal.', style: AppTextStyles.caption),
          const SizedBox(height: 12),
          PrimaryGreenButton(
            label: 'Create a Goal',
            leadingIcon: Icons.add_rounded,
            onPressed: onSeeAll,
          ),
        ],
      ],
    ),
  );
}

class _AchievementsCard extends StatelessWidget {
  const _AchievementsCard({required this.badges, required this.onSeeAll});

  final List<dynamic> badges;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) => GreenCard(
    child: Column(
      children: [
        SectionHeader(
          title: 'Achievements',
          actionLabel: 'See All',
          onAction: onSeeAll,
        ),
        const SizedBox(height: 10),
        if (badges.isEmpty) const Text('Your riding milestones will appear here.', style: AppTextStyles.caption),
        Row(
          children: [
            for (var i = 0; i < badges.length; i++) ...[
            if (i > 0) const SizedBox(width: 9),
            Expanded(
              child: _Achievement(
                icon: badges[i]['icon_key'] == 'streak' ? Icons.local_fire_department_rounded : badges[i]['icon_key'] == 'distance' ? Icons.pedal_bike_rounded : Icons.emoji_events_rounded,
                color: badges[i]['unlocked_at'] != null ? AppColors.primaryGreen : AppColors.greyText,
                title: '${badges[i]['title']}',
                subtitle: badges[i]['unlocked_at'] != null ? 'Unlocked!' : '${(((badges[i]['progress'] as num?) ?? 0) * 100).round()}% complete',
              ),
            ),
            ],
          ],
        ),
      ],
    ),
  );
}

class _Achievement extends StatelessWidget {
  const _Achievement({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 112),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
    decoration: BoxDecoration(
      color: AppColors.softGrey,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppColors.lightBorder),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: color, size: 34),
        const SizedBox(height: 7),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.darkText,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.greyText, fontSize: 10.5),
        ),
      ],
    ),
  );
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({this.activity, required this.onViewAll});

  final Map<String, dynamic>? activity;
  final VoidCallback onViewAll;

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  List<double> get _serverValues {
    final days = activity?['days'];
    if (days is! List || days.isEmpty) return const [];
    return days.map((entry) => entry is Map<String, dynamic>
        ? (entry['value'] as num?)?.toDouble() ?? 0
        : 0.0).toList();
  }

  @override
  Widget build(BuildContext context) {
    final values = _serverValues;
    final chartValues = List<double>.generate(_days.length, (index) {
      final value = index < values.length ? values[index] : 0.0;
      return value.isFinite && value > 0 ? value : 0.0;
    });
    final peak = chartValues.fold(0.0, (highest, value) => math.max(highest, value));
    final days = activity?['days'];
    final today = activity?['today'] is String && days is List
        ? days.indexWhere((day) => day is Map && day['date'] == activity!['today'])
        : -1;
    return GreenCard(
    child: Column(
      children: [
        SectionHeader(
          title: 'My Activity',
          actionLabel: 'View All',
          onAction: onViewAll,
        ),
        const SizedBox(height: 6),
        Text(
          activity == null ? 'Activity unavailable' : '${(chartValues.fold(0.0, (sum, value) => sum + value) / 1000).toStringAsFixed(1)} km this week',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 128,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var index = 0; index < _days.length; index++)
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) => Align(
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              width: 19,
                              height: peak == 0
                                  ? 0
                                  : constraints.maxHeight * chartValues[index] / peak,
                              decoration: BoxDecoration(
                                color: index == today
                                    ? AppColors.secondaryGreen
                                    : const Color(0xFF24BF64),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(3),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _days[index],
                        style: TextStyle(
                          color: index == today
                              ? AppColors.darkText
                              : AppColors.greyText,
                          fontSize: 11,
                          fontWeight: index == today
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
    );
  }
}
