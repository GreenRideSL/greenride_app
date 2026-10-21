import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../services/greenride_api.dart';
import '../more/more_options_sheet.dart';
import '../user/user_form_support.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, this.api});

  final GreenRideApi? api;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmation = TextEditingController();
  late final _api = widget.api ?? GreenRideApi();

  bool _saving = false;
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  bool _showConfirmation = false;

  @override
  void dispose() {
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmation.dispose();
    if (widget.api == null) _api.close();
    super.dispose();
  }

  void _onNavTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 0,
    onHome: () => Navigator.of(context).popUntil((route) => route.isFirst),
    onMore: () => MoreOptionsSheet.show(context),
  );

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    try {
      await _api.changePassword(
        currentPassword: _currentPassword.text,
        password: _newPassword.text,
        passwordConfirmation: _confirmation.text,
      );
      if (!mounted) return;
      _currentPassword.clear();
      _newPassword.clear();
      _confirmation.clear();
      _formKey.currentState?.reset();
      showFeatureMessage(context, 'Password changed successfully.');
    } on ApiException catch (error) {
      if (mounted) showFeatureMessage(context, userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    bottomAction: AppBottomNav(currentIndex: 0, onTap: _onNavTap),
    children: [
      const FeatureHeader(
        title: 'Change Password',
        subtitle: 'Choose a secure password for your account',
      ),
      const SizedBox(height: 24),
      Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.lock_reset_rounded,
            color: AppColors.primaryGreen,
            size: 38,
          ),
        ),
      ),
      const SizedBox(height: 22),
      GreenCard(
        child: AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Password', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 18),
                _PasswordField(
                  controller: _currentPassword,
                  label: 'Current Password',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.password],
                  visible: _showCurrentPassword,
                  onToggleVisibility: () => setState(
                    () => _showCurrentPassword = !_showCurrentPassword,
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password.'
                      : null,
                ),
                const SizedBox(height: 16),
                _PasswordField(
                  controller: _newPassword,
                  label: 'New Password',
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  visible: _showNewPassword,
                  onToggleVisibility: () =>
                      setState(() => _showNewPassword = !_showNewPassword),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Enter a new password.';
                    }
                    if (value.length < 8) {
                      return 'Use at least 8 characters.';
                    }
                    if (value == _currentPassword.text) {
                      return 'Choose a different password.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _PasswordField(
                  controller: _confirmation,
                  label: 'Confirm New Password',
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  visible: _showConfirmation,
                  onToggleVisibility: () =>
                      setState(() => _showConfirmation = !_showConfirmation),
                  onSubmitted: (_) => _save(),
                  validator: (value) => value != _newPassword.text
                      ? 'Passwords do not match.'
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 22),
      PrimaryGreenButton(
        label: _saving ? 'Updating...' : 'Update Password',
        leadingIcon: Icons.lock_outline_rounded,
        trailingIcon: null,
        onPressed: _saving ? null : _save,
      ),
    ],
  );
}

class _PasswordField extends StatelessWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.textInputAction,
    required this.autofillHints,
    required this.visible,
    required this.onToggleVisibility,
    required this.validator,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final TextInputAction textInputAction;
  final Iterable<String> autofillHints;
  final bool visible;
  final VoidCallback onToggleVisibility;
  final FormFieldValidator<String> validator;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    obscureText: !visible,
    enableSuggestions: false,
    autocorrect: false,
    textInputAction: textInputAction,
    autofillHints: autofillHints,
    onFieldSubmitted: onSubmitted,
    validator: validator,
    style: const TextStyle(color: AppColors.darkText, fontSize: 16),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: const Icon(Icons.lock_outline_rounded),
      suffixIcon: IconButton(
        onPressed: onToggleVisibility,
        tooltip: visible ? 'Hide password' : 'Show password',
        icon: Icon(
          visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        ),
      ),
      filled: true,
      fillColor: AppColors.softGrey,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.lightBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: AppColors.secondaryGreen,
          width: 1.5,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
    ),
  );
}
