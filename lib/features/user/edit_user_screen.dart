import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../models/auth_user.dart';
import '../../services/app_data_store.dart';
import '../../services/greenride_api.dart';
import 'user_form_support.dart';

class EditUserScreen extends StatefulWidget {
  const EditUserScreen({super.key, required this.user, this.api});

  final AuthUser user;
  final GreenRideApi? api;

  @override
  State<EditUserScreen> createState() => _EditUserScreenState();
}

class _EditUserScreenState extends State<EditUserScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final _api = widget.api ?? GreenRideApi();
  Uint8List? _photo;
  bool _saving = false;
  bool _pickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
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
    if (name.isEmpty || name.length > 255) {
      _message('Please enter a name of up to 255 characters.');
      return;
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) ||
        email.length > 255) {
      _message('Please enter a valid email address.');
      return;
    }
    setState(() => _saving = true);
    try {
      final response = await _api.updateUser(widget.user.id, {
        'name': name,
        'email': email,
      }, avatar: _photo);
      if (AppDataStore.instance.profileData?['id'] == widget.user.id) {
        AppDataStore.instance.seedUser(AuthUser.fromJson(response['data']));
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (mounted) _message(userErrorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _remove() async {
    if (_saving || _pickingPhoto) return;
    setState(() => _saving = true);
    try {
      if (!await confirmUserRemoval(context, widget.user.name) || !mounted) {
        return;
      }
      await _api.deleteUser(widget.user.id);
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
          backgroundColor: _editPageBackground,
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _EditHeader(
                              onBack: () => Navigator.of(context).maybePop(),
                              onSave: _save,
                            ),
                            _UserSummary(
                              name: widget.user.name,
                              role: widget.user.role.label,
                              avatarUrl: widget.user.avatarUrl,
                              photo: _photo,
                              onPhotoTap: _pickPhoto,
                            ),
                            const SizedBox(height: 18),
                            _EditCard(
                              title: 'Basic Information',
                              child: Column(
                                children: [
                                  _EditFieldRow(
                                    icon: Icons.person_outline_rounded,
                                    label: 'Name',
                                    controller: _nameController,
                                    textInputAction: TextInputAction.next,
                                  ),
                                  const SizedBox(height: 10),
                                  _EditFieldRow(
                                    icon: Icons.mail_outline_rounded,
                                    label: 'Email',
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                            _AccountRoleCard(role: widget.user.role.label),
                          ],
                        ),
                      ),
                    ),
                    _EditActions(
                      onRemove: _remove,
                      onSave: _save,
                      saving: _saving,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _EditHeader extends StatelessWidget {
  const _EditHeader({required this.onBack, required this.onSave});

  final VoidCallback onBack;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 104,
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
              color: _editHeading,
              size: 32,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 64),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Edit User',
                style: TextStyle(
                  color: _editHeading,
                  fontSize: 22,
                  height: 1.05,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Update user details',
                style: TextStyle(
                  color: Color(0xFF7F93AE),
                  fontSize: 15,
                  height: 1,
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
              foregroundColor: _editHeading,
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

class _UserSummary extends StatelessWidget {
  const _UserSummary({
    required this.name,
    required this.role,
    required this.avatarUrl,
    required this.photo,
    required this.onPhotoTap,
  });

  final String name;
  final String role;
  final String? avatarUrl;
  final Uint8List? photo;
  final VoidCallback onPhotoTap;

  @override
  Widget build(BuildContext context) => Container(
    height: 100,
    padding: const EdgeInsets.symmetric(horizontal: 18),
    decoration: BoxDecoration(
      color: const Color(0xFFEFFAF4),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      children: [
        Tooltip(
          message: 'Change photo (1:1)',
          child: InkWell(
            onTap: onPhotoTap,
            customBorder: const CircleBorder(),
            child: ClipOval(
              child: UserPhoto(url: avatarUrl, bytes: photo, size: 60),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _editHeading,
                  fontSize: 21,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFD8F6E5),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      color: _editGreen,
                      size: 19,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      role,
                      style: const TextStyle(
                        color: _editGreen,
                        fontSize: 15,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x14101828),
                blurRadius: 10,
                offset: Offset(0, 5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.lock_rounded,
            color: Color(0xFF9AABC0),
            size: 22,
          ),
        ),
      ],
    ),
  );
}

class _EditCard extends StatelessWidget {
  const _EditCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _editCardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _editHeading,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        child,
      ],
    ),
  );
}

class _EditFieldRow extends StatelessWidget {
  const _EditFieldRow({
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
        width: 96,
        child: Row(
          children: [
            Icon(icon, color: _editGreen, size: 25),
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
              fillColor: const Color(0xFFF5F9FC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: _editFieldBorder(),
              enabledBorder: _editFieldBorder(),
              focusedBorder: _editFieldBorder(color: _editGreen, width: 1.5),
            ),
          ),
        ),
      ),
    ],
  );
}

class _AccountRoleCard extends StatelessWidget {
  const _AccountRoleCard({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: _editCardDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Account Role',
          style: TextStyle(
            color: _editHeading,
            fontSize: 19,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const SizedBox(
              width: 96,
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, color: _editGreen, size: 26),
                  SizedBox(width: 14),
                  Flexible(
                    child: Text(
                      'Role',
                      maxLines: 1,
                      style: TextStyle(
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
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F4F8),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: const Color(0xFFE0E5EB)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        role,
                        style: const TextStyle(
                          color: Color(0xFF8B99AD),
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.lock_rounded,
                      color: Color(0xFF9AABC0),
                      size: 21,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline_rounded,
              color: Color(0xFFA4ABB4),
              size: 20,
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Role changes are not allowed after account creation.',
                style: TextStyle(
                  color: Color(0xFF6E91B4),
                  fontSize: 13.5,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _EditActions extends StatelessWidget {
  const _EditActions({
    required this.onRemove,
    required this.onSave,
    required this.saving,
  });

  final VoidCallback onRemove;
  final VoidCallback onSave;
  final bool saving;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: AppColors.white,
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton.icon(
            onPressed: onRemove,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFD93232),
              side: const BorderSide(color: Color(0xFFEF4D4D), width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 25),
            label: const Text(
              'Remove User',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: onSave,
            style: FilledButton.styleFrom(
              backgroundColor: _editGreen,
              foregroundColor: AppColors.white,
              elevation: 2,
              shadowColor: const Color(0x33006B3A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.check_rounded, size: 27),
            label: Text(
              saving ? 'Saving…' : 'Save Changes',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ],
    ),
  );
}

OutlineInputBorder _editFieldBorder({
  Color color = const Color(0xFFDDE3E9),
  double width = 1,
}) => OutlineInputBorder(
  borderRadius: BorderRadius.circular(13),
  borderSide: BorderSide(color: color, width: width),
);

const _editPageBackground = Color(0xFFF7F7F7);
const _editHeading = Color(0xFF111827);
const _editGreen = Color(0xFF0D874A);

final _editCardDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(18),
  boxShadow: const [
    BoxShadow(color: Color(0x0D101828), blurRadius: 14, offset: Offset(0, 5)),
  ],
);
