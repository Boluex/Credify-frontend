import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';
import 'verification_model.dart';

class IdentityFormScreen extends StatefulWidget {
  const IdentityFormScreen({
    super.key,
    required this.options,
    this.gateway = const UnconnectedVerificationGateway(),
  });
  final IdentityFormOptions options;
  final VerificationGateway gateway;
  @override
  State<IdentityFormScreen> createState() => _IdentityFormScreenState();
}

class _IdentityFormScreenState extends State<IdentityFormScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _dob = TextEditingController();
  bool _visible = false;
  bool _consent = false;
  bool _consentError = false;
  bool _submitting = false;
  bool _prefilledName = false;
  String? _error;
  WalletAccount? _activatedWallet;

  IdentityKind get kind => widget.options.kind;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilledName && !widget.options.preview) {
      final user = AppScope.of(context).user;
      if (user != null) {
        _prefilledName = true;
        final parts = user.fullName.trim().split(RegExp(r'\s+'));
        if (parts.isNotEmpty) _firstName.text = parts.first;
        if (parts.length > 1) _lastName.text = parts.sublist(1).join(' ');
      }
    }
  }

  @override
  void dispose() {
    _identifier.clear();
    _identifier.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _dob.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    setState(() {
      _consentError = !_consent;
      _error = null;
    });
    if (!_form.currentState!.validate() || !_consent) {
      return;
    }
    FocusScope.of(context).unfocus();

    final state = AppScope.of(context);
    final isLive = !widget.options.preview && state.isAuthenticated;

    if (!isLive) {
      // Do not send, log, persist or pass identity information in preview mode.
      _identifier.clear();
      _firstName.clear();
      _lastName.clear();
      _dob.clear();
      if (!widget.gateway.isAvailable) {
        context.go(
          '/verification/status',
          VerificationView(kind, VerificationStage.unavailable),
        );
      }
      return;
    }

    final rawIdentifier = _identifier.text.trim();
    final legalName = '${_firstName.text.trim()} ${_lastName.text.trim()}'
        .trim();
    final dobParts = _dob.text.trim().split('/');
    final dobIso = '${dobParts[2]}-${dobParts[1]}-${dobParts[0]}';

    // Clear sensitive input immediately from controllers.
    _identifier.clear();

    setState(() => _submitting = true);
    try {
      final wallet = await state.submitKycAndProvision(
        kind: kind == IdentityKind.bvn ? 'bvn' : 'nin',
        identifier: rawIdentifier,
        legalName: legalName,
        dateOfBirthIso: dobIso,
      );
      if (!mounted) return;
      setState(() => _activatedWallet = wallet ?? state.wallet);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not complete verification. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_activatedWallet != null) {
      final acct = _activatedWallet!.accountNumber;
      return Screen(
        title: '${kind.label} verified',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ActionButton(
              'Fund my wallet',
              onPressed: () => context.go('/fund'),
            ),
            const SizedBox(height: 8),
            ActionButton(
              'Go to home',
              outline: true,
              onPressed: () => Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/', (_) => false),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: context.tint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 40,
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Heading(
              'Your Credify wallet is live!',
              subtitle:
                  'Your synthetic ${kind.label} was approved and your NGN wallet has been activated on Apache Fineract.',
            ),
            if (acct != null)
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your 10-digit account number',
                      style: context.text.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            acct,
                            style: context.text.headlineMedium?.copyWith(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy account number',
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: acct));
                            if (context.mounted) {
                              context.message('Account number copied.');
                            }
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const StatusChip('Active · Credify NGN'),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    final isLive =
        !widget.options.preview && AppScope.of(context).isAuthenticated;

    return Screen(
      title: '${kind.label} verification',
      preview: widget.options.preview,
      bottom: ActionButton(
        isLive ? 'Verify & activate wallet' : 'Continue securely',
        busy: _submitting,
        onPressed: _submitting ? null : _continue,
        icon: Icons.lock_outline_rounded,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusChip(
                  isLive
                      ? 'Tier ${kind == IdentityKind.bvn ? 1 : 2}'
                      : 'Tier ${kind.tier}',
                ),
                Text(
                  kind == IdentityKind.bvn
                      ? 'Identity check'
                      : 'Enhanced identity check',
                  style: context.text.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Heading(
              'Verify your ${kind.label}',
              subtitle: isLive
                  ? 'Enter an 11-digit synthetic ${kind.label} to unlock your Credify NGN wallet and 10-digit account number.'
                  : 'Use the details on your ${kind == IdentityKind.bvn ? 'bank' : 'national identity'} record so we can match your identity.',
            ),
            Panel(
              child: Column(
                children: [
                  LabeledField(
                    kind.fullName,
                    controller: _identifier,
                    hint: 'Enter your 11-digit ${kind.label}',
                    prefixIcon: Icons.badge_outlined,
                    obscure: !_visible,
                    keyboardType: TextInputType.number,
                    formatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                    ],
                    validator: (value) => validateIdentifier(value, kind),
                    suffix: IconButton(
                      tooltip: _visible
                          ? 'Hide ${kind.label}'
                          : 'Show ${kind.label}',
                      onPressed: () => setState(() => _visible = !_visible),
                      icon: Icon(
                        _visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  LabeledField(
                    'First name',
                    controller: _firstName,
                    hint: 'As shown on your identity record',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: validateLegalName,
                  ),
                  LabeledField(
                    'Last name',
                    controller: _lastName,
                    hint: 'As shown on your identity record',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: validateLegalName,
                  ),
                  LabeledField(
                    'Date of birth',
                    controller: _dob,
                    hint: 'DD/MM/YYYY',
                    keyboardType: TextInputType.datetime,
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9/]')),
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: validateBirthDate,
                    suffix: const Icon(Icons.calendar_today_outlined, size: 20),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Notice(_error!, icon: Icons.error_outline_rounded, error: true),
            ],
            const SizedBox(height: 16),
            Notice(
              isLive
                  ? 'Demo sandbox mode: use synthetic test details (do not enter real government IDs). Your submission is encrypted at rest and immediately unlocks your demo wallet.'
                  : 'Your identity number stays masked. This preview does not send or save your details. Do not enter real identity information.',
              icon: Icons.shield_outlined,
            ),
            const SizedBox(height: 16),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _consent,
              onChanged: (v) => setState(() {
                _consent = v ?? false;
                _consentError = false;
              }),
              title: Text(
                'I consent to using my ${kind.label} and personal details for this identity check.',
                style: context.text.bodyMedium,
              ),
            ),
            if (_consentError)
              Text(
                'Consent is required to continue.',
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.error,
                ),
              ),
            TextButton(
              onPressed: () => context.go('/privacy'),
              child: const Text('How your information is handled'),
            ),
          ],
        ),
      ),
    );
  }
}
