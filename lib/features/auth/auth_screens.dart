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
    with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _bar;
  Timer? _minimumDisplay;
  bool _readyToNavigate = false;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _bar = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    _minimumDisplay = Timer(const Duration(milliseconds: 1450), () {
      if (!mounted) return;
      setState(() => _readyToNavigate = true);
    });
  }

  @override
  void dispose() {
    _minimumDisplay?.cancel();
    _intro.dispose();
    _bar.dispose();
    super.dispose();
  }

  void _navigateWhenReady(AppState state) {
    if (!_readyToNavigate || state.restoringSession || _navigating) return;
    _navigating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final target = state.isAuthenticated
          ? state.celebrations?.onboardingCompleted == false
                ? '/celebrations/welcome'
                : '/home'
          : state.onboardingSeen
          ? '/login'
          : '/onboarding';
      Navigator.of(context).pushReplacementNamed(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    _navigateWhenReady(AppScope.of(context));
    final motionDisabled = MediaQuery.disableAnimationsOf(context);
    final logoOpacity = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.05, 0.55, curve: Curves.easeOut),
    );
    final logoScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _intro,
        curve: const Interval(0.05, 0.65, curve: Curves.easeOutCubic),
      ),
    );
    final logoSlide =
        Tween<Offset>(begin: const Offset(0, 10), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _intro,
            curve: const Interval(0.05, 0.65, curve: Curves.easeOutCubic),
          ),
        );
    final taglineOpacity = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.4, 0.85, curve: Curves.easeOut),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Brand.deep, Brand.deeper],
            ),
          ),
          child: SafeArea(
            child: Semantics(
              label: 'Credify is loading',
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: CustomPaint(painter: _SubtleSheenPainter()),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          motionDisabled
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
                                  child: const BrandLogo(
                                    width: 210,
                                    white: true,
                                  ),
                                ),
                          const SizedBox(height: 16),
                          motionDisabled
                              ? Text(
                                  'Move money with confidence',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withValues(alpha: 0.84),
                                    letterSpacing: -0.1,
                                  ),
                                )
                              : FadeTransition(
                                  opacity: taglineOpacity,
                                  child: Text(
                                    'Move money with confidence',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w500,
                                      color: Colors.white.withValues(
                                        alpha: 0.84,
                                      ),
                                      letterSpacing: -0.1,
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 52,
                    left: 0,
                    right: 0,
                    child: ExcludeSemantics(
                      child: Center(
                        child: _HairlineShimmerBar(
                          controller: _bar,
                          animate: !motionDisabled,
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
    );
  }
}

class _SubtleSheenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.55));
    final path = Path()
      ..moveTo(size.width * 0.35, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.36)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HairlineShimmerBar extends StatelessWidget {
  const _HairlineShimmerBar({required this.controller, required this.animate});
  final AnimationController controller;
  final bool animate;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(999),
    child: Container(
      width: 112,
      height: 3.5,
      color: Colors.white.withValues(alpha: 0.22),
      child: animate
          ? AnimatedBuilder(
              animation: controller,
              builder: (context, _) {
                final x = -48 + 160 * controller.value;
                return Stack(
                  children: [
                    Positioned(
                      left: x,
                      top: 0,
                      bottom: 0,
                      width: 48,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.92),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            )
          : FractionallySizedBox(
              widthFactor: 0.45,
              alignment: Alignment.centerLeft,
              child: Container(color: Colors.white.withValues(alpha: 0.8)),
            ),
    ),
  );
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _finishTo(String route) async {
    await AppScope.of(context).markOnboardingSeen();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    final slides = [
      (
        'Your 10-digit account, ready in seconds',
        'Verify your BVN to activate your Credify NGN wallet, fund it anytime, and transfer to other Credify accounts instantly.',
        _WalletPreviewCard(),
      ),
      (
        'Electricity, JAMB, WAEC & daily bills',
        'Buy prepaid electricity tokens with instant kWh delivery, purchase JAMB & WAEC e-PINs, and recharge airtime or data.',
        _BillsPreviewCard(),
      ),
      (
        'Host events & sell tiered QR tickets',
        'Create events with Regular, Premium, and Exclusive passes. Guests pay straight to your wallet and check in with QR tickets.',
        _EventsPreviewCard(),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const BrandLogo(width: 112),
                  TextButton(
                    onPressed: () => _finishTo('/login'),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: slides.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final (title, subtitle, card) = slides[index];
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        card,
                        const SizedBox(height: 28),
                        Text(
                          title,
                          style: context.text.headlineSmall?.copyWith(
                            fontSize: 27,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          subtitle,
                          style: context.text.bodyLarge?.copyWith(
                            color: context.colors.onSurfaceVariant,
                            height: 1.48,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < slides.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _page == i ? 24 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _page == i
                                ? Brand.deep
                                : context.colors.outlineVariant,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_page < slides.length - 1) ...[
                    ActionButton(
                      'Continue',
                      onPressed: () => _pages.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                    const SizedBox(height: 4),
                    TextButton(
                      onPressed: () => _finishTo('/login'),
                      child: const Text('Already have an account? Log in'),
                    ),
                  ] else ...[
                    ActionButton(
                      'Create account',
                      onPressed: () => _finishTo('/signup'),
                    ),
                    const SizedBox(height: 10),
                    ActionButton(
                      'Log in',
                      outline: true,
                      onPressed: () => _finishTo('/login'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletPreviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Brand.deep, Brand.deeper],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'Credify NGN Wallet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              'Acct 8100000010',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '₦250,000.00',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontFamilyFallback: ['Inter'],
              fontSize: 34,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _GlassBadge(Icons.arrow_outward_rounded, 'Instant P2P'),
            _GlassBadge(Icons.qr_code_2_rounded, 'QR Receive'),
            _GlassBadge(Icons.verified_user_outlined, 'BVN Ready'),
          ],
        ),
      ],
    ),
  );
}

class _BillsPreviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(20),
    color: context.tint,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            _FeaturePill(Icons.bolt_rounded, 'Electricity', '20-digit token'),
            SizedBox(width: 10),
            _FeaturePill(Icons.school_rounded, 'JAMB & WAEC', 'Instant e-PIN'),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: context.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.bolt_rounded, color: context.colors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'IKEDC Prepaid · 36.5 kWh',
                      style: context.text.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Token delivered instantly',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const StatusChip('Paid'),
            ],
          ),
        ),
      ],
    ),
  );
}

class _EventsPreviewCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.all(20),
    color: context.tint,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const StatusChip('QR Ticket Pass'),
                  Text(
                    'Lagos · 500 guests',
                    style: context.text.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Credify Live Lagos Concert',
                style: context.text.titleLarge?.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusChip('Regular · ₦5,000'),
                  StatusChip('Premium · ₦12,000'),
                  StatusChip('Exclusive · ₦25,000'),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _GlassBadge extends StatelessWidget {
  const _GlassBadge(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: Colors.white),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.colors.primary, size: 22),
          const SizedBox(height: 10),
          Text(title, style: context.text.labelLarge),
          const SizedBox(height: 2),
          Text(subtitle, style: context.text.bodySmall),
        ],
      ),
    ),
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
