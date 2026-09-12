import 'package:flutter/material.dart';

import 'goals_screen.dart';

@Deprecated('Use GoalsScreen instead.')
class GoalsPlaceholderScreen extends StatelessWidget {
  const GoalsPlaceholderScreen({super.key, this.onLogout});

  final Future<void> Function()? onLogout;

  @override
  Widget build(BuildContext context) => const GoalsScreen();
}
