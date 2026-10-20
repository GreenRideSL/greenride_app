import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_text_styles.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/primary_green_button.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../services/greenride_api.dart';
import '../../services/app_data_store.dart';
import '../more/more_options_sheet.dart';
import '../user/user_form_support.dart';

class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key, this.onLogout, this.api});

  final Future<void> Function()? onLogout;
  final GreenRideApi? api;

  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  late final _api = widget.api ?? GreenRideApi();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _bio = TextEditingController();
  final _location = TextEditingController();
  String _rideType = 'Commute';
  Uint8List? _photo;
  bool _saving = false;
  bool _pickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _applyProfile(AppDataStore.instance.profileData);
    _loadProfile();
  }

  void _applyProfile(Map<String, dynamic>? profile) {
    if (profile == null) return;
    _name.text = profile['name'] as String? ?? '';
    _email.text = profile['email'] as String? ?? '';
    _bio.text = profile['bio'] as String? ?? '';
    _location.text = profile['location'] as String? ?? '';
    _rideType = switch (profile['preferred_ride_type']) {
      'leisure' => 'Leisure',
      'fitness' => 'Fitness',
      'nature_tour' => 'Nature',
      _ => 'Commute',
    };
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await AppDataStore.instance.loadProfile(refresh: true);
      if (profile != null && mounted) setState(() => _applyProfile(profile));
    } on ApiException {
      // Keep the editable defaults when the local API is unavailable.
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _bio.dispose();
    _location.dispose();
    _api.close();
    super.dispose();
  }

  void _onNavTap(int index) => handleAppBottomNavTap(
    context,
    tappedIndex: index,
    currentIndex: 0,
    onHome: () => Navigator.of(context).popUntil((route) => route.isFirst),
    onMore: () => MoreOptionsSheet.show(context),
  );

  Future<void> _pickPhoto() async {
    if (_saving || _pickingPhoto) return;
    FocusScope.of(context).unfocus();
    setState(() => _pickingPhoto = true);
    try {
      final photo = await pickUserPhoto(context);
      if (photo != null && mounted) setState(() => _photo = photo);
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _pickingPhoto) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final preferredRideType = switch (_rideType) {
      'Leisure' => 'leisure',
      'Fitness' => 'fitness',
      'Nature' => 'nature_tour',
      _ => 'commute',
    };
    try {
      final response = await _api.updateProfile({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'bio': _bio.text.trim().isEmpty ? null : _bio.text.trim(),
        'location': _location.text.trim().isEmpty ? null : _location.text.trim(),
        'preferred_ride_type': preferredRideType,
      }, avatar: _photo);
      final data = response['data'];
      final profile = data is Map<String, dynamic> ? data['profile'] : null;
      if (profile is! Map<String, dynamic>) {
        throw const ApiException(0, {}, message: 'The profile response was invalid.');
      }
      if (!mounted) return;
      AppDataStore.instance.profileData = profile;
      setState(() {
        _photo = null;
        _applyProfile(profile);
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.')));
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userErrorMessage(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: AppColors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
    child: Scaffold(
      backgroundColor: AppColors.background,
      bottomNavigationBar: AppBottomNav(currentIndex: 0, onTap: _onNavTap),
      body: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                8,
                AppSpacing.screenHorizontal,
                AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ScreenHeader(
                    title: 'Personalize Profile',
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ProfileAvatar(
                      size: 146,
                      editable: true,
                      bytes: _photo,
                      onTap: _saving || _pickingPhoto ? null : _pickPhoto,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Tap to change photo',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.greyText, fontSize: 15),
                  ),
                  const SizedBox(height: 32),
                  _ProfileField(
                    controller: _name,
                    icon: Icons.person_outline_rounded,
                    label: 'Username',
                    hint: 'e.g., EcoRider24',
                    helper: 'This is how other riders will see you on the leaderboards.',
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 22),
                  _ProfileField(
                    controller: _email,
                    icon: Icons.mail_outline_rounded,
                    label: 'Email',
                    hint: 'e.g., rider@example.com',
                    helper: 'You can update your email anytime.',
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    trailing: TextButton.icon(
                      onPressed: () {},
                      label: const Text('Change Email'),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right_rounded, size: 20),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryGreen,
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _ProfileField(
                    controller: _bio,
                    icon: Icons.description_outlined,
                    label: 'Bio (Optional)',
                    hint: 'Share your favorite riding spots...',
                    maxLines: 4,
                    maxLength: 150,
                    showCounter: true,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.newline,
                  ),
                  const SizedBox(height: 22),
                  _ProfileField(
                    controller: _location,
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    hint: 'Your location',
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 26),
                  const Row(
                    children: [
                      Icon(
                        Icons.pedal_bike_rounded,
                        color: AppColors.darkText,
                        size: 24,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Preferred Ride Type',
                          style: AppTextStyles.sectionTitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select the types of rides you enjoy the most.',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (final option in const [
                        ('Commute', Icons.pedal_bike_rounded),
                        ('Leisure', Icons.landscape_outlined),
                        ('Fitness', Icons.fitness_center_rounded),
                        ('Nature', Icons.eco_outlined),
                      ])
                        _RideTypeChip(
                          label: option.$1,
                          icon: option.$2,
                          selected: _rideType == option.$1,
                          onSelected: () =>
                              setState(() => _rideType = option.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 30),
                  PrimaryGreenButton(
                    label: _saving ? 'Saving…' : 'Save Profile',
                    onPressed: _saving || _pickingPhoto ? null : _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 56,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 23),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 52),
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.screenTitle,
          ),
        ),
      ],
    ),
  );
}

class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.controller,
    required this.icon,
    required this.label,
    required this.hint,
    required this.textInputAction,
    this.helper,
    this.trailing,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.showCounter = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final IconData icon;
  final String label;
  final String hint;
  final String? helper;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final bool showCounter;
  final ValueChanged<String>? onChanged;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Icon(icon, color: AppColors.darkText, size: 23),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppTextStyles.sectionTitle)),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: controller,
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        maxLines: maxLines,
        maxLength: maxLength,
        onChanged: onChanged,
        style: const TextStyle(color: AppColors.darkText, fontSize: 16),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          hintStyle: const TextStyle(color: Color(0xFF98A2B3)),
          filled: true,
          fillColor: AppColors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 17,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.lightBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: AppColors.secondaryGreen,
              width: 1.5,
            ),
          ),
        ),
      ),
      if (helper != null || showCounter)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (helper != null)
                Expanded(
                  child: Text(
                    helper!,
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ),
              ?trailing,
              if (showCounter)
                Expanded(
                  child: Text(
                    '${controller.text.length}/150',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: AppColors.greyText,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
    ],
  );
}

class _RideTypeChip extends StatelessWidget {
  const _RideTypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) => ChoiceChip(
    selected: selected,
    onSelected: (_) => onSelected(),
    avatar: Icon(
      icon,
      size: 17,
      color: selected ? AppColors.primaryGreen : AppColors.darkText,
    ),
    label: Text(label),
    labelStyle: TextStyle(
      color: selected ? AppColors.primaryGreen : AppColors.greyText,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
    ),
    selectedColor: AppColors.lightGreen,
    backgroundColor: AppColors.white,
    side: BorderSide(
      color: selected ? AppColors.primaryGreen : AppColors.lightBorder,
      width: selected ? 1.4 : 1,
    ),
    shape: const StadiumBorder(),
    showCheckmark: false,
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
  );
}
