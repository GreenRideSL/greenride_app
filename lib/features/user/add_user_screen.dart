import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../services/greenride_api.dart';
import 'user_form_support.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key, this.api});

  final GreenRideApi? api;

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  late final _api = widget.api ?? GreenRideApi();
  Uint8List? _photo;
  bool _saving = false;
  bool _pickingPhoto = false;

  _NewUserRole _selectedRole = _NewUserRole.provider;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _api.close();
    super.dispose();
  }

  void _message(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _pickPhoto() async {
    if (_saving || _pickingPhoto) return;
    _pickingPhoto = true;
    try {
      final photo = await pickUserPhoto(context);
      if (photo != null && mounted) setState(() => _photo = photo);
    } finally {
      _pickingPhoto = false;
    }
  }

  Future<void> _save() async {
    if (_saving || _pickingPhoto) return;
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (name.isEmpty || name.length > 255) {
      _message('Please enter a name of up to 255 characters.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        email.length > 255) {
      _message('Please enter a valid email address.');
      return;
    }
    if (password.length < 12 ||
        utf8.encode(password).length > 72 ||
        password.contains('\u0000') ||
        !RegExp(r'[a-z]').hasMatch(password) ||
        !RegExp(r'[A-Z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password) ||
        !RegExp(r'[^a-zA-Z0-9\s]').hasMatch(password)) {
      _message(
        'Use 12 or more characters with uppercase, lowercase, a number and a symbol (at most 72 bytes).',
      );
      return;
    }
    if (password != _confirmPasswordController.text) {
      _message('The passwords do not match.');
      return;
    }
    setState(() => _saving = true);
    try {
      await _api.createUser({
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': _confirmPasswordController.text,
        'role': _selectedRole.name,
      }, avatar: _photo);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _message(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AbsorbPointer(
      absorbing: _saving,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: AppColors.white,
          systemNavigationBarIconBrightness: Brightness.dark,
        ),
        child: Scaffold(
          backgroundColor: _pageBackground,
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _UserFormHeader(
                        title: 'Add User',
                        subtitle: 'Create a new account',
                        onBack: () => Navigator.of(context).maybePop(),
                        onSave: _save,
                      ),
                      _ProfilePhotoPicker(photo: _photo, onTap: _pickPhoto),
                      const SizedBox(height: 16),
                      _BasicInformationCard(
                        nameController: _nameController,
                        emailController: _emailController,
                      ),
                      const SizedBox(height: 16),
                      _FormCard(
                        title: 'Security',
                        child: Column(
                          children: [
                            _FormFieldRow(
                              icon: Icons.lock_outline_rounded,
                              label: 'Create Password',
                              labelWidth: 160,
                              controller: _passwordController,
                              obscureText: !_showPassword,
                              textInputAction: TextInputAction.next,
                              trailing: _VisibilityButton(
                                visible: _showPassword,
                                onPressed: () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _FormFieldRow(
                              icon: Icons.lock_outline_rounded,
                              label: 'Confirm Password',
                              labelWidth: 160,
                              controller: _confirmPasswordController,
                              obscureText: !_showConfirmPassword,
                              textInputAction: TextInputAction.done,
                              trailing: _VisibilityButton(
                                visible: _showConfirmPassword,
                                onPressed: () => setState(
                                  () => _showConfirmPassword =
                                      !_showConfirmPassword,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _RoleCard(
                        selectedRole: _selectedRole,
                        onChanged: (role) =>
                            setState(() => _selectedRole = role),
                      ),
                      const SizedBox(height: 24),
                      _PrimaryActionButton(
                        icon: Icons.add_rounded,
                        label: _saving ? 'Saving…' : 'Add User',
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _UserFormHeader extends StatelessWidget {
  const _UserFormHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.onSave,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 92,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: _headingColor,
              size: 32,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 64),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _headingColor,
                  fontSize: 22,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _secondaryText,
                  fontSize: 15,
                  height: 1,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onSave,
            style: TextButton.styleFrom(
              foregroundColor: _headingColor,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              minimumSize: const Size(52, 44),
            ),
            child: const Text(
              'Save',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ProfilePhotoPicker extends StatelessWidget {
  const _ProfilePhotoPicker({required this.photo, required this.onTap});

  final Uint8List? photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: CustomPaint(
      foregroundPainter: _DashedRoundedBorderPainter(
        color: const Color(0xFF79E2AE),
        radius: 18,
      ),
      child: Container(
        height: 148,
        decoration: BoxDecoration(
          color: const Color(0xFFECFAF3),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (photo == null)
              const _CameraBadge()
            else
              ClipOval(child: UserPhoto(bytes: photo, size: 56)),
            const SizedBox(height: 14),
            const Text(
              'Add Profile Photo',
              style: TextStyle(
                color: _headingColor,
                fontSize: 18,
                height: 1,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Optional · Choose a photo, then crop',
              style: TextStyle(
                color: Color(0xFFA6AEB6),
                fontSize: 15,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _CameraBadge extends StatelessWidget {
  const _CameraBadge();

  @override
  Widget build(BuildContext context) => Container(
    width: 56,
    height: 56,
    decoration: const BoxDecoration(
      color: Color(0xFFD2F4E3),
      shape: BoxShape.circle,
    ),
    alignment: Alignment.center,
    child: const Icon(Icons.camera_alt_rounded, color: _userGreen, size: 28),
  );
}

class _BasicInformationCard extends StatelessWidget {
  const _BasicInformationCard({
    required this.nameController,
    required this.emailController,
  });

  final TextEditingController nameController;
  final TextEditingController emailController;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _basicInformationCardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Basic Information',
          style: TextStyle(
            color: _headingColor,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        _BasicInformationField(
          icon: Icons.person_outline_rounded,
          label: 'Name',
          controller: nameController,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 10),
        _BasicInformationField(
          icon: Icons.mail_outline_rounded,
          label: 'Email',
          controller: emailController,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
      ],
    ),
  );
}

class _BasicInformationField extends StatelessWidget {
  const _BasicInformationField({
    required this.icon,
    required this.label,
    required this.controller,
    required this.textInputAction,
    this.keyboardType,
  });

  final IconData icon;
  final String label;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 116,
        child: Row(
          children: [
            Icon(icon, color: _basicInformationGreen, size: 25),
            const SizedBox(width: 14),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xFF44505F),
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: SizedBox(
          height: 50,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textAlignVertical: TextAlignVertical.center,
            style: const TextStyle(color: Color(0xFF303846), fontSize: 16),
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints.tightFor(height: 50),
              filled: true,
              fillColor: _fieldBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: _basicInformationFieldBorder(),
              enabledBorder: _basicInformationFieldBorder(),
              focusedBorder: _basicInformationFieldBorder(
                color: _basicInformationGreen,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _headingColor,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    ),
  );
}

class _FormFieldRow extends StatelessWidget {
  const _FormFieldRow({
    required this.icon,
    required this.label,
    required this.controller,
    required this.textInputAction,
    this.labelWidth = 112,
    this.obscureText = false,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final TextEditingController controller;
  final TextInputAction textInputAction;
  final double labelWidth;
  final bool obscureText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: labelWidth,
        child: Row(
          children: [
            Icon(icon, color: _userGreen, size: 24),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: const Color(0xFF414956),
                  fontSize: labelWidth > 120 ? 13.5 : 16,
                  fontWeight: labelWidth > 120
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      Expanded(
        child: SizedBox(
          height: 44,
          child: TextField(
            controller: controller,
            textInputAction: textInputAction,
            obscureText: obscureText,
            textAlignVertical: TextAlignVertical.center,
            style: TextStyle(
              color: const Color(0xFF2F3743),
              fontSize: 16,
              fontWeight: obscureText ? FontWeight.w700 : FontWeight.w400,
              letterSpacing: obscureText ? 1.5 : 0,
            ),
            decoration: InputDecoration(
              isDense: true,
              constraints: const BoxConstraints.tightFor(height: 44),
              filled: true,
              fillColor: _fieldBackground,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              suffixIcon: trailing,
              suffixIconConstraints: trailing == null
                  ? null
                  : const BoxConstraints.tightFor(width: 42, height: 44),
              border: _fieldBorder(),
              enabledBorder: _fieldBorder(),
              focusedBorder: _fieldBorder(color: _userGreen, width: 1.5),
            ),
          ),
        ),
      ),
    ],
  );
}

class _VisibilityButton extends StatelessWidget {
  const _VisibilityButton({required this.visible, required this.onPressed});

  final bool visible;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    onPressed: onPressed,
    tooltip: visible ? 'Hide password' : 'Show password',
    padding: EdgeInsets.zero,
    icon: Icon(
      visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
      color: const Color(0xFF9AABC0),
      size: 22,
    ),
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.selectedRole, required this.onChanged});

  final _NewUserRole selectedRole;
  final ValueChanged<_NewUserRole> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _cardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'User Role',
          style: TextStyle(
            color: _headingColor,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select one',
          style: TextStyle(color: Color(0xFFA0AAB5), fontSize: 15),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _RoleOption(
                label: 'Rider',
                icon: Icons.pedal_bike_rounded,
                selected: selectedRole == _NewUserRole.rider,
                onTap: () => onChanged(_NewUserRole.rider),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RoleOption(
                label: 'Provider',
                icon: Icons.storefront_outlined,
                selected: selectedRole == _NewUserRole.provider,
                onTap: () => onChanged(_NewUserRole.provider),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Color(0xFFA2AAB3),
              size: 20,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'This role cannot be changed after account creation.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Color(0xFF7E8792), fontSize: 12.5),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? const Color(0xFFF0FAF5) : AppColors.white,
    borderRadius: BorderRadius.circular(13),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        height: 106,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: selected ? const Color(0xFF16B77C) : _fieldBorderColor,
            width: selected ? 2 : 1,
          ),
        ),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: _userGreen, size: 42),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: _headingColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: selected
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: _userGreen,
                      size: 24,
                    )
                  : Container(
                      width: 23,
                      height: 23,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFCDD7E2),
                          width: 2,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: _userGreen,
        foregroundColor: AppColors.white,
        elevation: 2,
        shadowColor: const Color(0x33006B3A),
        shape: const StadiumBorder(),
      ),
      icon: Icon(icon, size: 27),
      label: Text(
        label,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
      ),
    ),
  );
}

class _DashedRoundedBorderPainter extends CustomPainter {
  const _DashedRoundedBorderPainter({
    required this.color,
    required this.radius,
  });

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    const dashLength = 5.0;
    const gapLength = 4.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

enum _NewUserRole { rider, provider }

OutlineInputBorder _fieldBorder({
  Color color = _fieldBorderColor,
  double width = 1,
}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(12),
  borderSide: BorderSide(color: color, width: width),
);

const _pageBackground = Color(0xFFFBFCFB);
const _headingColor = Color(0xFF111827);
const _secondaryText = Color(0xFF748091);
const _userGreen = Color(0xFF078A4A);
const _basicInformationGreen = Color(0xFF0D874A);
const _fieldBackground = Color(0xFFF8FAFB);
const _fieldBorderColor = Color(0xFFDDE2E6);

OutlineInputBorder _basicInformationFieldBorder({
  Color color = _fieldBorderColor,
  double width = 1,
}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(13),
  borderSide: BorderSide(color: color, width: width),
);

final _basicInformationCardDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(18),
  boxShadow: const [
    BoxShadow(color: Color(0x0D101828), blurRadius: 14, offset: Offset(0, 5)),
  ],
);

final _cardDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(16),
  border: Border.all(color: const Color(0xFFF0F1F1)),
  boxShadow: const [
    BoxShadow(color: Color(0x0D101828), blurRadius: 12, offset: Offset(0, 5)),
  ],
);
