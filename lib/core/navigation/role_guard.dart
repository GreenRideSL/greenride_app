import 'package:flutter/material.dart';

import '../../models/auth_user.dart';
import '../../services/app_data_store.dart';
import '../constants/app_colors.dart';

class RoleGuard extends StatelessWidget {
  const RoleGuard({
    super.key,
    required this.allowedRoles,
    required this.child,
  });

  final Set<UserRole> allowedRoles;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (allowedRoles.contains(AppDataStore.instance.currentRole)) return child;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Access restricted'),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.darkText,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 48, color: AppColors.primaryGreen),
              const SizedBox(height: 12),
              const Text(
                'Your account role does not have access to this screen.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.darkText, fontSize: 16),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Go back'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
