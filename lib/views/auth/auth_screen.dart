import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../models/auth_mode.dart';
import '../../services/auth_api.dart';

/// Two reference designs share a form shell; the controller selects its mode.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.onAuthenticate});

  final Future<void> Function(AuthMode mode, Map<String, String> fields)?
  onAuthenticate;

  static const routeName = '/auth';

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _controller = AuthController();
  final _formKey = GlobalKey<FormState>();
  final _feedbackKey = GlobalKey();
  final _scroll = ScrollController();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _passwordObscured = true;
  bool _confirmationObscured = true;
  late final Map<String, TapGestureRecognizer> _legalLinks = {
    for (final title in ['Terms of Service', 'Privacy Policy', 'Eco Pledge'])
      title: TapGestureRecognizer()
        ..onTap = () => _unavailable('$title is not available yet.'),
  };

  @override
  void dispose() {
    for (final recognizer in _legalLinks.values) {
      recognizer.dispose();
    }
    _controller.dispose();
    _scroll.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  void _selectMode(AuthMode mode) {
    if (_controller.busy || mode == _controller.mode) return;
    FocusScope.of(context).unfocus();
    _formKey.currentState?.reset();
    _password.clear();
    _confirmation.clear();
    _passwordObscured = true;
    _confirmationObscured = true;
    _controller.selectMode(mode);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _unavailable(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit() async {
    if (!_controller.canSubmit) return;
    final fieldsValid = _formKey.currentState!.validate();
    final consentValid = _controller.validateConsent();
    if (!fieldsValid || !consentValid) return;
    FocusScope.of(context).unfocus();
    final mode = _controller.mode;
    await _controller.submit(() async {
      final authenticate = widget.onAuthenticate;
      if (authenticate == null) {
        throw const AuthException('Sign in is not available yet.');
      }
      await authenticate(mode, {
        if (mode.isRegister) 'name': _name.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        if (mode.isRegister) 'password_confirmation': _confirmation.text,
      });
    });
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    // Bring the response and field errors into view after the keyboard closes.
    if (_controller.message != null) {
      final formContext = _feedbackKey.currentContext;
      if (formContext != null && formContext.mounted) {
        await Scrollable.ensureVisible(
          formContext,
          duration: const Duration(milliseconds: 200),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      // Preserve the reference's white forms even when Android uses dark mode.
      data: AppTheme.light,
      child: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final mode = _controller.mode;
          return PopScope(
            canPop: !mode.isRegister && !_controller.busy,
            onPopInvokedWithResult: (didPop, result) {
              if (!didPop && mode.isRegister) _selectMode(AuthMode.signIn);
            },
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: AppColors.authBackground,
                systemNavigationBarIconBrightness: Brightness.dark,
              ),
              child: Scaffold(
                backgroundColor: AppColors.authBackground,
                body: SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: SingleChildScrollView(
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        child: Column(
                          children: [
                            _AuthHero(mode: mode),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                16,
                                16,
                                24,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.authCard,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: .04,
                                      ),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    8,
                                    20,
                                    22,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _tabs(mode),
                                      const SizedBox(height: 24),
                                      if (_controller.message != null)
                                        Padding(
                                          key: _feedbackKey,
                                          padding: const EdgeInsets.only(
                                            bottom: 16,
                                          ),
                                          child: Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              _controller.message!,
                                              style: const TextStyle(
                                                color: AppColors.authError,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ),
                                      AutofillGroup(
                                        child: Form(
                                          key: _formKey,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              if (mode.isRegister) ...[
                                                _field(
                                                  label: 'Full Name',
                                                  hint: 'Alex Green',
                                                  icon: Icons.person_outline,
                                                  controller: _name,
                                                  validator:
                                                      _controller.validateName,
                                                  autofillHints: const [
                                                    AutofillHints.name,
                                                  ],
                                                  capitalization:
                                                      TextCapitalization.words,
                                                ),
                                                const SizedBox(height: 16),
                                              ],
                                              _field(
                                                label: 'Email Address',
                                                hint:
                                                    'alex.green@greenrider.com',
                                                icon: Icons.mail_outline,
                                                controller: _email,
                                                validator:
                                                    _controller.validateEmail,
                                                keyboardType:
                                                    TextInputType.emailAddress,
                                                autofillHints: const [
                                                  AutofillHints.email,
                                                ],
                                              ),
                                              const SizedBox(height: 16),
                                              _field(
                                                label: 'Password',
                                                hint: mode.isRegister
                                                    ? 'Create a password (min. 8 chars)'
                                                    : '••••••••',
                                                icon: Icons.lock_outline,
                                                controller: _password,
                                                validator: _controller
                                                    .validatePassword,
                                                obscure: _passwordObscured,
                                                isLast: !mode.isRegister,
                                                autofillHints: [
                                                  mode.isRegister
                                                      ? AutofillHints
                                                            .newPassword
                                                      : AutofillHints.password,
                                                ],
                                                suffixIcon: _visibilityButton(
                                                  obscured: _passwordObscured,
                                                  onPressed: () => setState(
                                                    () => _passwordObscured =
                                                        !_passwordObscured,
                                                  ),
                                                ),
                                                trailing: mode.isRegister
                                                    ? null
                                                    : TextButton(
                                                        onPressed: () =>
                                                            _unavailable(
                                                              'Password reset is not available yet.',
                                                            ),
                                                        style: TextButton.styleFrom(
                                                          foregroundColor:
                                                              AppColors
                                                                  .authLink,
                                                          padding:
                                                              EdgeInsets.zero,
                                                          minimumSize:
                                                              const Size(
                                                                64,
                                                                48,
                                                              ),
                                                          textStyle:
                                                              const TextStyle(
                                                                fontSize: 12,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                        ),
                                                        child: const Text(
                                                          'Forgot?',
                                                        ),
                                                      ),
                                              ),
                                              if (mode.isRegister) ...[
                                                const SizedBox(height: 16),
                                                _field(
                                                  label: 'Confirm Password',
                                                  hint: 'Confirm your password',
                                                  icon:
                                                      Icons.lock_reset_outlined,
                                                  controller: _confirmation,
                                                  validator: (value) =>
                                                      _controller
                                                          .validateConfirmation(
                                                            value,
                                                            _password.text,
                                                          ),
                                                  obscure:
                                                      _confirmationObscured,
                                                  isLast: true,
                                                  suffixIcon: _visibilityButton(
                                                    obscured:
                                                        _confirmationObscured,
                                                    onPressed: () => setState(
                                                      () => _confirmationObscured =
                                                          !_confirmationObscured,
                                                    ),
                                                  ),
                                                  autofillHints: const [
                                                    AutofillHints.newPassword,
                                                  ],
                                                ),
                                                const SizedBox(height: 12),
                                                _consent(),
                                              ],
                                              const SizedBox(height: 14),
                                              FilledButton(
                                                onPressed: _controller.canSubmit
                                                    ? _submit
                                                    : null,
                                                child: _controller.busy
                                                    ? const SizedBox.square(
                                                        dimension: 20,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                            ),
                                                      )
                                                    : Text(
                                                        mode.isRegister
                                                            ? 'Create Account'
                                                            : 'Sign In',
                                                        style: const TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 28),
                                      _socialSignIn(mode),
                                      const SizedBox(height: 28),
                                      if (mode.isRegister)
                                        Wrap(
                                          alignment: WrapAlignment.center,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            const Text(
                                              'Already have an account?',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: AppColors.authBody,
                                              ),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  _selectMode(AuthMode.signIn),
                                              style: TextButton.styleFrom(
                                                foregroundColor:
                                                    AppColors.authLink,
                                              ),
                                              child: const Text(
                                                'Sign In',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      else
                                        Text.rich(
                                          TextSpan(
                                            children: [
                                              const TextSpan(
                                                text: 'By signing in, you agree to our ',
                                              ),
                                              _legal('Terms of Service'),
                                              const TextSpan(text: ' and '),
                                              _legal('Privacy Policy'),
                                              const TextSpan(text: '.'),
                                            ],
                                          ),
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            height: 1.5,
                                            color: AppColors.authBody,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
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
        },
      ),
    );
  }

  Widget _tabs(AuthMode mode) => Container(
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.authDivider)),
    ),
    child: Row(
      children: [
        for (final tab in AuthMode.values)
          Expanded(
            child: Semantics(
              selected: tab == mode,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: tab == mode
                          ? AppColors.authLink
                          : Colors.transparent,
                      width: 1.5,
                    ),
                  ),
                ),
                child: TextButton(
                  onPressed: _controller.busy ? null : () => _selectMode(tab),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: tab == mode
                        ? AppColors.authLink
                        : AppColors.authBody,
                    shape: const RoundedRectangleBorder(),
                  ),
                  child: Text(
                    tab.isRegister ? 'Register' : 'Sign In',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  TextSpan _legal(String title) => TextSpan(
    text: title,
    style: const TextStyle(
      color: AppColors.authLink,
      fontWeight: FontWeight.w600,
    ),
    recognizer: _legalLinks[title],
  );

  Widget _consent() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            height: 48,
            child: OverflowBox(
              maxWidth: 48,
              child: Checkbox(
                value: _controller.acceptedTerms,
                onChanged: _controller.busy
                    ? null
                    : (value) => _controller.acceptTerms(value ?? false),
                semanticLabel:
                    'Agree to Terms of Service, Privacy Policy, and Eco Pledge',
                activeColor: AppColors.brandGreen,
                side: const BorderSide(color: AppColors.authBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'I agree to the '),
                    _legal('Terms of Service'),
                    const TextSpan(text: ', '),
                    _legal('Privacy Policy'),
                    const TextSpan(text: ', and GreenRider Community '),
                    _legal('Eco Pledge'),
                    const TextSpan(text: '.'),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: AppColors.authBody,
                ),
              ),
            ),
          ),
        ],
      ),
      if (_controller.showTermsError)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Semantics(
            liveRegion: true,
            child: const Text(
              'Please agree to continue.',
              style: TextStyle(fontSize: 12, color: AppColors.authError),
            ),
          ),
        ),
    ],
  );

  Widget _visibilityButton({
    required bool obscured,
    required VoidCallback onPressed,
  }) => IconButton(
    onPressed: onPressed,
    tooltip: obscured ? 'Show password' : 'Hide password',
    icon: Icon(
      obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
      size: 20,
      color: AppColors.authHint,
    ),
  );

  Widget _socialSignIn(AuthMode mode) => Column(
    children: [
      Row(
        children: [
          const Expanded(child: Divider(color: AppColors.authDivider)),
          Flexible(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  mode.isRegister ? 'or sign up with' : 'or continue with',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.authBody,
                  ),
                ),
              ),
            ),
          ),
          const Expanded(child: Divider(color: AppColors.authDivider)),
        ],
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(child: _socialButton('Google', const _GoogleMark())),
          const SizedBox(width: 16),
          Expanded(child: _socialButton('Apple', const _AppleMark())),
        ],
      ),
    ],
  );

  Widget _socialButton(String label, Widget mark) => OutlinedButton(
    onPressed: _controller.busy
        ? null
        : () => _unavailable('$label sign-in is not available yet.'),
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: AppColors.authBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      foregroundColor: AppColors.authHeading,
      padding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        mark,
        const SizedBox(width: 10),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _field({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    required FormFieldValidator<String> validator,
    required Iterable<String> autofillHints,
    bool obscure = false,
    bool isLast = false,
    TextInputType? keyboardType,
    TextCapitalization capitalization = TextCapitalization.none,
    Widget? trailing,
    Widget? suffixIcon,
  }) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(6)),
      borderSide: BorderSide(color: AppColors.authBorder),
    );
    final apiField = switch (label) {
      'Full Name' => 'name',
      'Email Address' => 'email',
      'Password' => 'password',
      _ => 'password_confirmation',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.authHeading,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextFormField(
            key: ValueKey(label),
            controller: controller,
            readOnly: _controller.busy,
            onChanged: (_) => _controller.clearFieldError(apiField),
            validator: validator,
            obscureText: obscure,
            autocorrect: !obscure && capitalization == TextCapitalization.words,
            enableSuggestions: !obscure,
            keyboardType: keyboardType,
            textCapitalization: capitalization,
            autofillHints: autofillHints,
            textInputAction: isLast
                ? TextInputAction.done
                : TextInputAction.next,
            onFieldSubmitted: isLast ? (_) => _submit() : null,
            style: const TextStyle(fontSize: 14, color: AppColors.authHeading),
            decoration: InputDecoration(
              errorText: _controller.fieldErrors[apiField]?.join('\n'),
              hintText: hint,
              prefixIcon: Icon(icon, size: 20, color: AppColors.authBody),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 30,
                minHeight: 48,
              ),
              suffixIcon: suffixIcon,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 48,
              ),
              hintStyle: const TextStyle(
                fontSize: 14,
                color: AppColors.authHint,
              ),
              filled: true,
              fillColor: AppColors.authField,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 12,
              ),
              isDense: true,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AppColors.brandGreen,
                  width: 1.5,
                ),
              ),
              errorBorder: border.copyWith(
                borderSide: const BorderSide(color: AppColors.authError),
              ),
              errorMaxLines: 3,
            ),
          ),
        ),
      ],
    );
  }
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({required this.mode});
  final AuthMode mode;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 340;
      final horizontal = compact ? 16.0 : 18.0;
      return Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/auth_background.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.photoScrim.withValues(alpha: .58),
                AppColors.photoScrim.withValues(alpha: .18),
              ],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              horizontal,
              MediaQuery.paddingOf(context).top + (compact ? 32 : 44),
              horizontal,
              compact ? 18 : 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GreenRide',
                  style: TextStyle(
                    fontSize: compact ? 20 : 23,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onBrand,
                  ),
                ),
                SizedBox(height: compact ? 12 : 14),
                Text(
                  mode.heading,
                  style: TextStyle(
                    fontSize: compact ? 30 : 34,
                    height: 1.1,
                    letterSpacing: -.8,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onBrand,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  mode.description,
                  style: TextStyle(
                    fontSize: 15.5,
                    height: 1.4,
                    letterSpacing: .1,
                    color: AppColors.onBrand.withValues(alpha: .92),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 22,
    height: 22,
    child: CustomPaint(painter: _GoogleMarkPainter()),
  );
}

class _GoogleMarkPainter extends CustomPainter {
  const _GoogleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final segments = <(Color, double, double)>[
      (const Color(0xFF4285F4), -math.pi / 4, math.pi / 2),
      (const Color(0xFF34A853), math.pi / 4, math.pi / 2),
      (const Color(0xFFFBBC05), 3 * math.pi / 4, math.pi / 2),
      (const Color(0xFFEA4335), 5 * math.pi / 4, math.pi / 2),
    ];
    for (final (color, start, sweep) in segments) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5;
      canvas.drawArc(rect, start, sweep, false, paint);
    }
    final bar = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.square;
    canvas.drawLine(
      Offset(size.width / 2, size.height / 2),
      Offset(size.width - 2, size.height / 2),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AppleMark extends StatelessWidget {
  const _AppleMark();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 20,
    height: 22,
    child: CustomPaint(painter: _AppleMarkPainter()),
  );
}

class _AppleMarkPainter extends CustomPainter {
  const _AppleMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    final body = Path()
      ..moveTo(10, 20)
      ..cubicTo(5.5, 20, 3, 15.7, 3, 11.5)
      ..cubicTo(3, 7.5, 6, 5.4, 9, 5.4)
      ..cubicTo(11, 5.4, 12.3, 6.7, 14, 6.7)
      ..cubicTo(15.7, 6.7, 17.2, 5.4, 19, 5.4)
      ..cubicTo(19.4, 5.4, 19.8, 5.4, 20, 5.5)
      ..cubicTo(16.6, 7.4, 16.2, 12.1, 19.5, 14.2)
      ..cubicTo(18.8, 16.2, 17.7, 18.2, 16, 19.6)
      ..cubicTo(14.3, 21, 12.8, 20.2, 10, 20)
      ..close();
    canvas.drawPath(body, paint);
    final leaf = Path()
      ..moveTo(13, 4.8)
      ..cubicTo(13.2, 2.3, 15, .8, 17.4, .4)
      ..cubicTo(17.5, 2.7, 16, 4.5, 13, 4.8)
      ..close();
    canvas.drawPath(leaf, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
