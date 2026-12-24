import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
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
  IdentityKind get kind => widget.options.kind;
  @override
  void dispose() {
    _identifier.clear();
    _identifier.dispose();
    _firstName.dispose();
    _lastName.dispose();
    _dob.dispose();
    super.dispose();
  }

  void _continue() {
    setState(() => _consentError = !_consent);
    if (!_form.currentState!.validate() || !_consent) {
      return;
    }
    FocusScope.of(context).unfocus();
    // Do not send, log, persist or pass identity information through navigation.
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
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: '${kind.label} verification',
    preview: widget.options.preview,
    bottom: ActionButton(
      'Continue securely',
      onPressed: _continue,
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
              StatusChip('Tier ${kind.tier}'),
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
            subtitle:
                'Use the details on your ${kind == IdentityKind.bvn ? 'bank' : 'national identity'} record so we can match your identity.',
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
          const SizedBox(height: 16),
          const Notice(
            'Your ${'identity number'} stays masked. This preview does not send or save your details. Do not enter real identity information.',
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
