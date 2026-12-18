import 'dart:async';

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
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  Timer? _minimumDisplay;
  bool _readyToNavigate = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _minimumDisplay = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      setState(() => _readyToNavigate = true);
    });
  }

  @override
  void dispose() {
    _minimumDisplay?.cancel();
    _animation.dispose();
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
    final fade = CurvedAnimation(parent: _animation, curve: Curves.easeOut);
    final scale = Tween<double>(
      begin: 0.82,
      end: 1,
    ).animate(CurvedAnimation(parent: _animation, curve: Curves.easeOutBack));
    return Scaffold(
      backgroundColor: const Color(0xFFF6FAF8),
      body: SafeArea(
        child: Center(
          child: Semantics(
            label: 'Credify is loading',
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      for (final diameter in [260.0, 214.0])
                        Container(
                          width: diameter,
                          height: diameter,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Brand.deep.withValues(alpha: 0.08),
                              width: 1.5,
                            ),
                          ),
                        ),
                      motionDisabled
                          ? const BrandLogo(width: 192)
                          : FadeTransition(
                              opacity: fade,
                              child: ScaleTransition(
                                scale: scale,
                                child: const BrandLogo(width: 192),
                              ),
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 72,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(4),
                    backgroundColor: Brand.deep.withValues(alpha: 0.12),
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
            const BrandLogo(),
            const SizedBox(height: 32),
            Heading(
              widget.login ? 'Welcome back.' : 'Let’s get you started.',
              subtitle: widget.login
                  ? 'Log in to your Credify account.'
                  : 'Your basic account starts with a few details.',
            ),
            if (!widget.login)
              LabeledField(
                'Full name',
                controller: _name,
                hint: 'Your legal name',
                autofillHints: const [AutofillHints.name],
                validator: (v) =>
                    (v ?? '').trim().split(RegExp(r'\s+')).length < 2
                    ? 'Enter your first and last name.'
                    : null,
              ),
            LabeledField(
              'Email or phone number',
              controller: _contact,
              hint: 'you@example.com or 080…',
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v ?? '') ||
                      RegExp(r'^(\+234|0)[789]\d{9}$').hasMatch(v ?? '')
                  ? null
                  : 'Enter a valid email or Nigerian phone number.',
            ),
            LabeledField(
              'Password',
              controller: _password,
              hint: widget.login ? 'Your password' : 'At least 15 characters',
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
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('By continuing, you agree to our'),
                TextButton(
                  onPressed: () => context.go('/terms'),
                  child: const Text('Terms'),
                ),
                const Text('and'),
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
          LabeledField(
            'Verification code',
            controller: _code,
            hint: '6-digit code',
            keyboardType: TextInputType.number,
            obscure: true,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            validator: (v) =>
                (v ?? '').length == 6 ? null : 'Enter all 6 digits.',
          ),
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
