import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:credify/data/credify_api.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _pulse;
  Timer? _minimumDisplay;
  bool _readyToNavigate = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _minimumDisplay = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _readyToNavigate = true);
    });
  }

  @override
  void dispose() {
    _minimumDisplay?.cancel();
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _navigateWhenReady(AppState state) {
    if (!_readyToNavigate || state.restoringSession || _navigating) return;
    _navigating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        !state.isAuthenticated
            ? '/login'
            : state.celebrations?.onboardingCompleted == false
            ? '/celebrations/welcome'
            : '/home',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    _navigateWhenReady(AppScope.of(context));
    final motionDisabled = MediaQuery.disableAnimationsOf(context);
    final glowScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
      ),
    );
    final logoOpacity = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.15, 0.55, curve: Curves.easeOut),
    );
    final logoScale = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.15, 0.7, curve: Curves.easeOutBack),
      ),
    );
    final logoSlide =
        Tween<Offset>(begin: const Offset(0, 14), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _intro,
            curve: const Interval(0.15, 0.7, curve: Curves.easeOutCubic),
          ),
        );
    final dotsOpacity = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.5, 0.9, curve: Curves.easeOut),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Brand.deep,
        body: SafeArea(
          child: Semantics(
            label: 'Credify is loading',
            child: Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_intro, _pulse]),
                    builder: (context, _) {
                      final glowFactor = motionDisabled ? 1.0 : glowScale.value;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          Transform.scale(
                            scale: glowFactor,
                            child: Container(
                              width: 420,
                              height: 420,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    Brand.emerald.withValues(alpha: 0.55),
                                    Brand.emerald.withValues(alpha: 0.0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (!motionDisabled)
                            for (final offset in [0.0, 0.5])
                              _PulseRing(t: (_pulse.value + offset) % 1.0),
                        ],
                      );
                    },
                  ),
                ),
                Center(
                  child: motionDisabled
                      ? const BrandLogo(width: 210, white: true)
                      : AnimatedBuilder(
                          animation: _intro,
                          builder: (context, child) => Opacity(
                            opacity: logoOpacity.value,
                            child: Transform.translate(
                              offset: logoSlide.value,
                              child: Transform.scale(
                                scale: logoScale.value,
                                child: child,
                              ),
                            ),
                          ),
                          child: const BrandLogo(width: 210, white: true),
                        ),
                ),
                Positioned(
                  bottom: 56,
                  left: 0,
                  right: 0,
                  child: ExcludeSemantics(
                    child: Center(
                      child: motionDisabled
                          ? const _ThreeDotLoader(phase: 0, animate: false)
                          : FadeTransition(
                              opacity: dotsOpacity,
                              child: AnimatedBuilder(
                                animation: _pulse,
                                builder: (context, _) => _ThreeDotLoader(
                                  phase: _pulse.value,
                                  animate: true,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseRing extends StatelessWidget {
  const _PulseRing({required this.t});
  final double t;

  @override
  Widget build(BuildContext context) {
    final diameter = 150.0 + 170.0 * t;
    final alpha = 0.22 * (1.0 - t);
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: alpha),
          width: 1.5,
        ),
      ),
    );
  }
}

class _ThreeDotLoader extends StatelessWidget {
  const _ThreeDotLoader({required this.phase, required this.animate});
  final double phase;
  final bool animate;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final offset in [0.0, 0.2, 0.4])
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Builder(
            builder: (context) {
              if (!animate) {
                return Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.72),
                    shape: BoxShape.circle,
                  ),
                );
              }
              final wave =
                  (math.sin(((phase - offset) % 1.0) * math.pi * 2) + 1) / 2;
              final scale = 0.72 + 0.42 * wave;
              final alpha = 0.38 + 0.62 * wave;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: alpha),
                    shape: BoxShape.circle,
                  ),
                ),
              );
            },
          ),
        ),
    ],
  );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, this.login = false});
  final bool login;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _contact = TextEditingController(),
      _password = TextEditingController();
  bool _visible = false;
  String? _errorMessage;
  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    _password.clear();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState appState) async {
    if (appState.busy || !_form.currentState!.validate()) return;
    setState(() => _errorMessage = null);

    final fullName = _name.text.trim();
    final contact = _contact.text.trim();
    final password = _password.text;
    _password.clear();

    try {
      if (widget.login) {
        await appState.login(contact: contact, password: password);
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(
            appState.celebrations?.onboardingCompleted == false
                ? '/celebrations/welcome'
                : '/home',
            (_) => false,
          );
        }
      } else {
        await appState.register(
          fullName: fullName,
          contact: contact,
          password: password,
        );
        if (!mounted) return;
        context.go('/login');
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.message('Account created. Sign in to continue.');
        });
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'We could not complete that request. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppScope.of(context);
    return Screen(
      title: widget.login ? 'Log in' : 'Create account',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ActionButton(
            widget.login ? 'Log in' : 'Create account',
            onPressed: () => _submit(appState),
            busy: appState.busy,
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: appState.busy
                ? null
                : () => context.go(widget.login ? '/signup' : '/login'),
            child: Text(
              widget.login
                  ? 'New here? Create an account'
                  : 'Already have an account? Log in',
            ),
          ),
        ],
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            const BrandLogo(width: 132),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.login ? 'Welcome back.' : 'Let’s get you started.',
                    style: context.text.headlineSmall?.copyWith(
                      fontSize: 28,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.login
                        ? 'Log in to your Credify account.'
                        : 'Your basic account starts with a few details.',
                    style: context.text.bodyLarge?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (!widget.login)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: LabeledField(
                  'Full name',
                  controller: _name,
                  hint: 'Your legal name',
                  prefixIcon: Icons.person_outline_rounded,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      (v ?? '').trim().split(RegExp(r'\s+')).length < 2
                      ? 'Enter your first and last name.'
                      : null,
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: LabeledField(
                'Email or phone number',
                controller: _contact,
                hint: 'you@example.com or 080…',
                prefixIcon: Icons.alternate_email_rounded,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v ?? '') ||
                        RegExp(r'^(\+234|0)[789]\d{9}$').hasMatch(v ?? '')
                    ? null
                    : 'Enter a valid email or Nigerian phone number.',
              ),
            ),
            LabeledField(
              'Password',
              controller: _password,
              hint: widget.login ? 'Your password' : 'At least 15 characters',
              prefixIcon: Icons.lock_outline_rounded,
              obscure: !_visible,
              formatters: [LengthLimitingTextInputFormatter(128)],
              validator: (value) {
                final password = value ?? '';
                if (widget.login) {
                  return password.isEmpty ? 'Enter your password.' : null;
                }
                if (password.length < 15) {
                  return 'Use at least 15 characters.';
                }
                if (password.length > 128 || password.contains('\u0000')) {
                  return 'Use no more than 128 characters.';
                }
                return null;
              },
              suffix: IconButton(
                tooltip: _visible ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _visible = !_visible),
                icon: Icon(
                  _visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Notice(
                  _errorMessage!,
                  icon: Icons.error_outline_rounded,
                  error: true,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'By continuing, you agree to our',
                  style: context.text.bodySmall,
                ),
                TextButton(
                  onPressed: () => context.go('/terms'),
                  child: const Text('Terms'),
                ),
                Text('and', style: context.text.bodySmall),
                TextButton(
                  onPressed: () => context.go('/privacy'),
                  child: const Text('Privacy information'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PhoneCodeScreen extends StatefulWidget {
  const PhoneCodeScreen({super.key});
  @override
  State<PhoneCodeScreen> createState() => _PhoneCodeScreenState();
}

class _PhoneCodeScreenState extends State<PhoneCodeScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  @override
  void dispose() {
    _code.clear();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Phone verification',
    preview: true,
    bottom: ActionButton(
      'Verify phone number',
      onPressed: () {
        if (!_form.currentState!.validate()) {
          return;
        }
        _code.clear();
        unavailable(
          context,
          title: 'Phone verification not connected',
          detail:
              'No code was sent or verified. A phone verification service is required.',
        );
      },
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Enter the code',
            subtitle:
                'A 6-digit code will be sent to your phone when phone verification is connected.',
          ),
          Panel(
            child: LabeledField(
              'Verification code',
              controller: _code,
              hint: '6-digit code',
              prefixIcon: Icons.sms_outlined,
              keyboardType: TextInputType.number,
              obscure: true,
              formatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              validator: (v) =>
                  (v ?? '').length == 6 ? null : 'Enter all 6 digits.',
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => unavailable(
              context,
              title: 'No code sent',
              detail: 'Phone verification is not connected in this UI build.',
            ),
            child: const Text('Resend code'),
          ),
          TextButton(
            onPressed: () => context.go('/signup'),
            child: const Text('Change phone number'),
          ),
        ],
      ),
    ),
  );
}
