import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';

class GreenRideApp extends StatelessWidget {
  const GreenRideApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      // No routes or feature screens yet. The builder keeps the app runnable.
      builder: (context, child) => ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: child ?? const SizedBox.expand(),
      ),
    );
  }
}
