import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/primary_green_button.dart';

class ReadyToRideScreen extends StatelessWidget {
  const ReadyToRideScreen({super.key, required this.purpose});

  final String purpose;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      title: const Text('Ready to Ride'),
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.pedal_bike_rounded,
              color: AppColors.secondaryGreen,
              size: 80,
            ),
            const SizedBox(height: 22),
            Text(
              '$purpose selected',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.darkText,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Ride tracking will continue from this placeholder screen.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.greyText, height: 1.4),
            ),
            const SizedBox(height: 28),
            PrimaryGreenButton(
              label: 'Back',
              trailingIcon: null,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
