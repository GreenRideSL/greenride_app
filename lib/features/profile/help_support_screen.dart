import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/feature_scaffold.dart';
import '../../core/widgets/green_card.dart';
import '../../core/widgets/primary_green_button.dart';
import '../more/more_options_sheet.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _contactNumber = TextEditingController();
  final _description = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _contactNumber.dispose();
    _description.dispose();
    super.dispose();
  }

  void _onNavTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 0,
    onHome: () => Navigator.of(context).popUntil((route) => route.isFirst),
    onMore: () => MoreOptionsSheet.show(context),
  );

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    showFeatureMessage(context, 'Your support request details are ready.');
  }

  @override
  Widget build(BuildContext context) => FeatureScaffold(
    bottomAction: AppBottomNav(currentIndex: 0, onTap: _onNavTap),
    children: [
      const FeatureHeader(title: 'How We Can Help You?'),
      const SizedBox(height: 22),
      Center(
        child: Container(
          width: 76,
          height: 76,
          decoration: const BoxDecoration(
            color: AppColors.lightGreen,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.support_agent_rounded,
            color: AppColors.primaryGreen,
            size: 40,
          ),
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Tell us what you need help with.',
        textAlign: TextAlign.center,
        style: AppTextStyles.body,
      ),
      const SizedBox(height: 22),
      GreenCard(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SupportField(
                controller: _name,
                icon: Icons.person_outline_rounded,
                label: 'Your Name',
                hint: 'Enter your name',
                textInputAction: TextInputAction.next,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Enter your name.'
                    : null,
              ),
              const SizedBox(height: 20),
              _SupportField(
                controller: _contactNumber,
                icon: Icons.phone_outlined,
                label: 'Contact Number',
                hint: 'Enter your contact number',
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  final number =
                      value?.replaceAll(RegExp(r'[^0-9+]'), '') ?? '';
                  if (number.isEmpty) return 'Enter your contact number.';
                  if (number.replaceAll('+', '').length < 7) {
                    return 'Enter a valid contact number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              _SupportField(
                controller: _description,
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Description',
                hint: 'Describe what you need help with',
                textInputAction: TextInputAction.newline,
                minLines: 4,
                maxLines: 6,
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Describe what you need help with.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 22),
      PrimaryGreenButton(
        label: 'Submit',
        leadingIcon: Icons.send_rounded,
        trailingIcon: null,
        onPressed: _submit,
      ),
    ],
  );
}

class _SupportField extends StatelessWidget {
  const _SupportField({
    required this.controller,
    required this.icon,
    required this.label,
    required this.hint,
    required this.textInputAction,
    required this.validator,
    this.keyboardType,
    this.minLines,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final IconData icon;
  final String label;
  final String hint;
  final TextInputAction textInputAction;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final int? minLines;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(icon, color: AppColors.primaryGreen, size: 21),
          const SizedBox(width: 9),
          Text(label, style: AppTextStyles.label),
        ],
      ),
      const SizedBox(height: 9),
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        minLines: minLines,
        maxLines: maxLines,
        validator: validator,
        style: const TextStyle(color: AppColors.darkText, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFF98A2B3)),
          filled: true,
          fillColor: AppColors.softGrey,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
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
      ),
    ],
  );
}
