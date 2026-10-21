import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../core/widgets/ride_purpose_card.dart';
import 'ready_to_ride_screen.dart';

class StartRideScreen extends StatefulWidget {
  const StartRideScreen({super.key});

  @override
  State<StartRideScreen> createState() => _StartRideScreenState();
}

class _StartRideScreenState extends State<StartRideScreen> {
  String _selected = 'Replaced Trip';

  static const _purposes = <(String, String, IconData)>[
    (
      'Replaced Trip',
      'I would normally use a car, tuk or bus',
      Icons.directions_car_outlined,
    ),
    ('Commute', 'Travel to work, school or university', Icons.work_rounded),
    ('Fitness', 'Exercise and training ride', Icons.directions_run_rounded),
    ('Leisure', 'Casual ride for fun', Icons.umbrella_rounded),
    ('Nature Tour', 'Explore nature and beautiful places', Icons.eco_rounded),
  ];

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    8,
                    AppSpacing.screenHorizontal,
                    0,
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        tooltip: 'Back',
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenHorizontal,
                      25,
                      AppSpacing.screenHorizontal,
                      20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'What’s your ride\npurpose?',
                          style: AppTextStyles.display,
                        ),
                        const SizedBox(height: 16),
                        
                        const SizedBox(height: 30),
                        for (
                          var index = 0;
                          index < _purposes.length;
                          index++
                        ) ...[
                          RidePurposeCard(
                            title: _purposes[index].$1,
                            description: _purposes[index].$2,
                            icon: _purposes[index].$3,
                            selected: _selected == _purposes[index].$1,
                            onTap: () =>
                                setState(() => _selected = _purposes[index].$1),
                          ),
                          if (index != _purposes.length - 1)
                            const SizedBox(height: 14),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    12,
                    AppSpacing.screenHorizontal,
                    AppSpacing.md,
                  ),
                  child: PrimaryGreenButton(
                    label: 'Next',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReadyToRideScreen(purpose: _selected),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
