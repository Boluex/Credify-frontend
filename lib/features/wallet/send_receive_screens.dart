import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';
import 'funding_screen.dart';

class PaymentDraft {
  const PaymentDraft({
    required this.beneficiaryId,
    required this.recipientUserId,
    required this.amount,
  });

  final String beneficiaryId;
  final String recipientUserId;
  final String amount;
}

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});
  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _form = GlobalKey<FormState>();
  final _recipientUserId = TextEditingController();
  final _amount = TextEditingController();
  String? _beneficiaryId;
  bool _loadedForSignedInUser = false;
  bool _addingBeneficiary = false;
  String? _addError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.isAuthenticated && !_loadedForSignedInUser) {
      _loadedForSignedInUser = true;
      state.loadBeneficiaries();
    }
    if (!state.isAuthenticated) {
      _loadedForSignedInUser = false;
    }
  }

  @override
  void dispose() {
    _recipientUserId.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _addBeneficiary() async {
    if (!_uuidPattern.hasMatch(_recipientUserId.text.trim())) {
      setState(() => _addError = 'Enter a valid Credify user UUID.');
      return;
    }
    setState(() {
      _addingBeneficiary = true;
      _addError = null;
    });
    try {
      final created = await AppScope.of(
        context,
      ).addBeneficiary(_recipientUserId.text.trim());
      if (!mounted) return;
      setState(() => _beneficiaryId = created.id);
      _recipientUserId.clear();
      context.message('Beneficiary saved.');
    } on ApiException catch (error) {
      if (mounted) setState(() => _addError = _beneficiaryError(error.code));
    } catch (_) {
      if (mounted) {
        setState(() => _addError = 'The beneficiary could not be saved.');
      }
    } finally {
      if (mounted) setState(() => _addingBeneficiary = false);
    }
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Send money',
    bottom: ActionButton(
      'Review transfer request',
      busy: AppScope.of(context).transfersLoading,
      onPressed: () {
        final state = AppScope.of(context);
        if (!state.isAuthenticated) {
          context.go('/login');
          return;
        }
        if (!_form.currentState!.validate() || _beneficiaryId == null) {
          return;
        }
        String? recipientUserId;
        for (final beneficiary in state.beneficiaries) {
          if (beneficiary.id == _beneficiaryId) {
            recipientUserId = beneficiary.recipientUserId;
            break;
          }
        }
        if (recipientUserId == null) {
          setState(() => _beneficiaryId = null);
          return;
        }
        FocusScope.of(context).unfocus();
        context.go(
          '/payment/review',
          PaymentDraft(
            beneficiaryId: _beneficiaryId!,
            recipientUserId: recipientUserId,
            amount: _amount.text.trim(),
          ),
        );
      },
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Who are you paying?',
            subtitle: 'Choose a saved Credify beneficiary.',
          ),
          if (!AppScope.of(context).isAuthenticated)
            EmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to continue',
              description:
                  'Transfer requests are tied to your Credify account.',
              action: ActionButton(
                'Log in',
                onPressed: () => context.go('/login'),
              ),
            )
          else ...[
            _SavedBeneficiaryPicker(
              selectedId: _beneficiaryId,
              onChanged: (value) => setState(() => _beneficiaryId = value),
              onRefresh: AppScope.of(context).loadBeneficiaries,
            ),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Add a beneficiary by Credify user UUID'),
              subtitle: const Text('Email and phone search are not available.'),
              children: [
                LabeledField(
                  'Credify user UUID',
                  controller: _recipientUserId,
                  hint: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx',
                  keyboardType: TextInputType.visiblePassword,
                  validator: (value) =>
                      value == null || !_uuidPattern.hasMatch(value.trim())
                      ? 'Enter a valid Credify user UUID.'
                      : null,
                ),
                if (_addError != null) _InlineError(message: _addError!),
                ActionButton(
                  'Save beneficiary',
                  busy: _addingBeneficiary,
                  onPressed: _addingBeneficiary ? null : _addBeneficiary,
                ),
              ],
            ),
          ],
          LabeledField(
            'Amount (NGN)',
            controller: _amount,
            hint: '0.00',
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
            validator: validateAmount,
          ),
          const Notice(
            'This creates a transfer request only. It does not send money. External bank transfers are not supported.',
            icon: Icons.info_outline_rounded,
          ),
        ],
      ),
    ),
  );
}

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

class _SavedBeneficiaryPicker extends StatelessWidget {
  const _SavedBeneficiaryPicker({
    required this.selectedId,
    required this.onChanged,
    required this.onRefresh,
  });

  final String? selectedId;
  final ValueChanged<String?> onChanged;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final beneficiaries = state.beneficiaries;
    if (state.beneficiariesLoading && state.beneficiaries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.beneficiariesErrorCode != null && state.beneficiaries.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InlineError(
            message: _beneficiaryError(state.beneficiariesErrorCode!),
          ),
          TextButton(onPressed: onRefresh, child: const Text('Try again')),
        ],
      );
    }
    if (beneficiaries.isEmpty) {
      return const Notice(
        'No saved beneficiaries yet. Add one with their Credify user UUID. Adding beneficiaries may be unavailable until demo eligibility is configured.',
        icon: Icons.people_outline_rounded,
      );
    }
    return DropdownButtonFormField<String>(
      initialValue: beneficiaries.any((item) => item.id == selectedId)
          ? selectedId
          : null,
      decoration: const InputDecoration(
        labelText: 'Saved beneficiary',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final beneficiary in beneficiaries)
          DropdownMenuItem(
            value: beneficiary.id,
            child: Text(
              'Credify user ${beneficiary.recipientUserId.substring(0, 8)}…',
            ),
          ),
      ],
      onChanged: onChanged,
      validator: (value) =>
          value == null ? 'Select a saved beneficiary.' : null,
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      message,
      style: context.text.bodyMedium?.copyWith(color: context.colors.error),
    ),
  );
}

String _beneficiaryError(String code) => switch (code) {
  'demo_limits_disabled' =>
    'Beneficiary changes are disabled in this environment.',
  'tier_ineligible' => 'Your account is not eligible to add a beneficiary yet.',
  'account_not_ready' => 'A Credify account is not ready for this request.',
  'beneficiary_unavailable' =>
    'That Credify user is not available as a beneficiary.',
  'invalid_recipient' => 'Enter a valid Credify user UUID.',
  'unauthenticated' => 'Your session expired. Log in again.',
  'network_unavailable' =>
    'Could not reach Credify. Check your connection and retry.',
  _ => 'The beneficiary request could not be completed.',
};

class ReviewPaymentScreen extends StatefulWidget {
  const ReviewPaymentScreen({super.key, required this.draft});
  final PaymentDraft draft;

  @override
  State<ReviewPaymentScreen> createState() => _ReviewPaymentScreenState();
}

class _ReviewPaymentScreenState extends State<ReviewPaymentScreen> {
  final String _idempotencyKey = _newUuidV4();
  bool _submitting = false;
  String? _error;
  TransferRecord? _created;

  Future<void> _createRequest() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final transfer = await AppScope.of(context).createTransferIntent(
        beneficiaryId: widget.draft.beneficiaryId,
        amount: widget.draft.amount,
        idempotencyKey: _idempotencyKey,
      );
      if (mounted) setState(() => _created = transfer);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = _transferError(error.code));
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not create the request. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Screen(
      title: 'Review transfer request',
      bottom: _created == null
          ? ActionButton(
              'Create transfer request',
              busy: _submitting || state.busy,
              onPressed: _submitting || state.busy ? null : _createRequest,
            )
          : ActionButton(
              'Back to wallet',
              onPressed: () => context.go('/home'),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(
            _created == null ? 'Check the request.' : 'Request recorded.',
            subtitle: _created == null
                ? 'Creating a request does not send money.'
                : 'The request is recorded. No money has been sent.',
          ),
          Text('₦${widget.draft.amount}', style: context.text.headlineLarge),
          const SizedBox(height: 24),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Credify transfer', style: context.text.titleMedium),
                const SizedBox(height: 12),
                Text('Recipient UUID: ${widget.draft.recipientUserId}'),
                const SizedBox(height: 12),
                if (_created != null) ...[
                  const Divider(),
                  Text('Request ID: ${_created!.id}'),
                  const SizedBox(height: 8),
                  Text('Status: ${_created!.state}'),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (_error != null) _InlineError(message: _error!),
          const Notice(
            'This step records a transfer intent only. It does not debit or credit an account. Do not treat it as a completed payment.',
            icon: Icons.info_outline_rounded,
          ),
        ],
      ),
    );
  }
}

String _transferError(String code) => switch (code) {
  'demo_limits_disabled' =>
    'Transfer requests are disabled in this environment.',
  'tier_ineligible' =>
    'Your account is not eligible to create this transfer request.',
  'account_not_ready' => 'A Credify account is not ready for this request.',
  'beneficiary_unavailable' => 'This beneficiary is no longer available.',
  'transfer_limit_exceeded' || 'daily_limit_exceeded' =>
    'This request exceeds the currently configured demo limit.',
  'idempotency_conflict' =>
    'This request key was already used with different details. Start a new request.',
  'unauthenticated' => 'Your session expired. Log in again.',
  'network_unavailable' =>
    'Could not reach Credify. Retry this request safely.',
  _ => 'The transfer request could not be created.',
};

String _newUuidV4() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class PinScreen extends StatefulWidget {
  const PinScreen({super.key, this.draft});
  final PaymentDraft? draft;
  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  final _pin = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _pin.clear();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: widget.draft == null ? 'Transaction PIN preview' : 'Payment preview',
    bottom: ActionButton(
      widget.draft == null ? 'Preview PIN setup' : 'Preview payment',
      onPressed: () {
        if (!_form.currentState!.validate()) {
          return;
        }
        _pin.clear();
        unavailable(
          context,
          title: widget.draft == null
              ? 'PIN service not connected'
              : 'Payment not submitted',
          detail:
              'No PIN was saved or checked. No money was moved. Connect the secure authentication and payment services to enable this action.',
        );
      },
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(
            widget.draft == null ? 'Protect every payment.' : 'Payment preview',
            subtitle: widget.draft == null
                ? 'Your transaction PIN confirms payments from your wallet.'
                : '₦${widget.draft!.amount} · Credify user ${widget.draft!.recipientUserId}',
          ),
          LabeledField(
            '4-digit transaction PIN',
            controller: _pin,
            hint: 'Do not enter your real PIN',
            obscure: true,
            keyboardType: TextInputType.number,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            validator: (v) =>
                (v ?? '').length == 4 ? null : 'Enter a 4-digit PIN.',
          ),
          const Notice('Interface preview. Your PIN is not stored or sent.'),
          TextButton(
            onPressed: () => context.go('/help'),
            child: const Text('Forgot PIN?'),
          ),
        ],
      ),
    ),
  );
}

class ReceiveScreen extends StatelessWidget {
  const ReceiveScreen({super.key, this.preview = false});
  final bool preview;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Receive money',
    preview: preview,
    bottom: ActionButton(
      preview ? 'Preview request' : 'Set up your account',
      onPressed: () => preview
          ? unavailable(
              context,
              title: 'Sample payment request',
              detail:
                  'No request was created. Sign in to a connected account to request money.',
            )
          : context.go('/signup'),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Money, straight to you.',
          subtitle: 'Receive with your Credify ID or a personal QR code.',
        ),
        if (preview) ...[
          const Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sample Credify ID'),
                SizedBox(height: 8),
                Text(
                  '@israel · sample',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Semantics(
                label:
                    'Sample QR code. Encodes a design preview, not a payment request.',
                child: QrImageView(
                  data: 'CREDIFY-DESIGN-PREVIEW-NOT-A-PAYMENT',
                  size: 220,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Sample QR · Not a payment request',
              style: context.text.bodyMedium,
            ),
          ),
          const SizedBox(height: 24),
          ActionButton(
            'Copy sample ID',
            outline: true,
            icon: Icons.copy_outlined,
            onPressed: () async {
              await Clipboard.setData(
                const ClipboardData(text: 'SAMPLE @israel'),
              );
              if (context.mounted) {
                context.message('Sample ID copied.');
              }
            },
          ),
          TextButton(
            onPressed: () => unavailable(
              context,
              title: 'Sample QR only',
              detail: 'There is no live receive link to share.',
            ),
            child: const Text('Share'),
          ),
        ] else
          const EmptyState(
            icon: Icons.qr_code_2_rounded,
            title: 'Your receive details belong here',
            description:
                'Create and verify your account to get your Credify ID and QR code when the service is connected.',
          ),
      ],
    ),
  );
}
