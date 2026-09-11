import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/primary_green_button.dart';

class SetNewGoalScreen extends StatelessWidget {
  const SetNewGoalScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Set Weekly Target'),
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.track_changes_rounded,
              color: AppColors.secondaryGreen,
              size: 72,
            ),
            const SizedBox(height: 20),
            const Text(
              'Goal setup is coming next.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.darkText,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This placeholder keeps the Home flow connected for now.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.greyText, height: 1.4),
            ),
            const SizedBox(height: 28),
            PrimaryGreenButton(
              label: 'Back to Home',
              trailingIcon: null,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
