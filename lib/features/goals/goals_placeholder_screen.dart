import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../home/home_screen.dart';
import '../more/more_options_sheet.dart';
import '../rides/start_ride_screen.dart';

class GoalsPlaceholderScreen extends StatelessWidget {
  const GoalsPlaceholderScreen({super.key, this.onLogout});

  final Future<void> Function()? onLogout;

  void _onNavTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      case 1:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const StartRideScreen()),
        );
        return;
      case 2:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(builder: (_) => const StartRideScreen()),
        );
        return;
      case 3:
        return;
      case 4:
        MoreOptionsSheet.show(context);
        return;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    bottomNavigationBar: AppBottomNav(
      currentIndex: 3,
      onTap: (index) => _onNavTap(context, index),
    ),
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.favorite_border_rounded,
                size: 72,
                color: AppColors.secondaryGreen,
              ),
              const SizedBox(height: 18),
              const Text(
                'Goals',
                style: TextStyle(
                  color: AppColors.darkText,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your full goals dashboard will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.greyText),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => HomeScreen(onLogout: onLogout),
                  ),
                ),
                child: const Text('Return Home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
