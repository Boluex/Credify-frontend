import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';
import '../verification/verification_model.dart';
import 'funding_screen.dart';

class PaymentDraft {
  const PaymentDraft({
    required this.beneficiaryId,
    required this.recipientUserId,
    required this.amount,
    this.recipientName,
    this.recipientAccountNumber,
    this.removeBeneficiaryAfterSend = false,
  });

  final String beneficiaryId;
  final String recipientUserId;
  final String amount;
  final String? recipientName;
  final String? recipientAccountNumber;
  final bool removeBeneficiaryAfterSend;
}

class SendScreen extends StatefulWidget {
  const SendScreen({super.key, this.initialRecipientQuery});
  final String? initialRecipientQuery;
  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final _form = GlobalKey<FormState>();
  final _lookupController = TextEditingController();
  final _amount = TextEditingController();
  String? _beneficiaryId;
  AccountLookupResult? _lookedUp;
  bool _saveToBeneficiaries = true;
  bool _alreadySaved = false;
  bool _loadedForSignedInUser = false;
  bool _handledInitialQuery = false;
  bool _lookingUp = false;
  bool _savingBen = false;
  bool _continuing = false;
  String? _lookupError;

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipientQuery != null &&
        widget.initialRecipientQuery!.isNotEmpty) {
      _lookupController.text = widget.initialRecipientQuery!;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.isAuthenticated && !_loadedForSignedInUser) {
      _loadedForSignedInUser = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await Future.wait([state.loadBeneficiaries(), state.loadWallet()]);
        if (mounted &&
            !_handledInitialQuery &&
            widget.initialRecipientQuery != null &&
            widget.initialRecipientQuery!.isNotEmpty) {
          _handledInitialQuery = true;
          _lookupRecipient();
        }
      });
    }
    if (!state.isAuthenticated) {
      _loadedForSignedInUser = false;
    }
  }

  @override
  void dispose() {
    _lookupController.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _scanQr() async {
    final scanned = await Navigator.of(context).pushNamed('/scan-qr');
    if (scanned is String && scanned.isNotEmpty && mounted) {
      _lookupController.text = scanned;
      await _lookupRecipient();
    }
  }

  Future<void> _lookupRecipient() async {
    final query = _lookupController.text.trim();
    if (query.length < 3) {
      setState(
        () =>
            _lookupError = 'Enter a 10-digit account number, email, or phone.',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _lookingUp = true;
      _lookupError = null;
    });
    final state = AppScope.of(context);
    try {
      final match = await state.lookupAccount(query);
      if (!mounted) return;
      final existing = state.beneficiaries
          .where((b) => b.recipientUserId == match.userId)
          .firstOrNull;
      setState(() {
        _lookedUp = match;
        _beneficiaryId = existing?.id;
        _alreadySaved = existing != null;
        _saveToBeneficiaries = true;
      });
      context.message('Verified ${match.fullName} (${match.accountNumber}).');
    } on ApiException catch (error) {
      if (mounted) setState(() => _lookupError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _lookupError = 'Could not look up that Credify account.',
        );
      }
    } finally {
      if (mounted) setState(() => _lookingUp = false);
    }
  }

  Future<void> _saveCurrentBeneficiary() async {
    final match = _lookedUp;
    if (match == null || _savingBen) return;
    setState(() => _savingBen = true);
    try {
      final created = await AppScope.of(context).addBeneficiary(match.userId);
      if (!mounted) return;
      setState(() {
        _beneficiaryId = created.id;
        _alreadySaved = true;
        _saveToBeneficiaries = true;
      });
      context.message('${match.fullName} saved to your beneficiaries.');
    } on ApiException catch (error) {
      if (mounted) setState(() => _lookupError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _lookupError = 'Could not save beneficiary right now.');
      }
    } finally {
      if (mounted) setState(() => _savingBen = false);
    }
  }

  Future<void> _continueToReview() async {
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      context.go('/login');
      return;
    }
    if (!_form.currentState!.validate()) return;

    String? beneficiaryId = _beneficiaryId;
    String? recipientUserId;
    String? recipientName;
    String? recipientAccount;
    bool removeAfterSend = false;

    if (_lookedUp != null) {
      recipientUserId = _lookedUp!.userId;
      recipientName = _lookedUp!.fullName;
      recipientAccount = _lookedUp!.accountNumber;
      if (beneficiaryId == null) {
        setState(() {
          _continuing = true;
          _lookupError = null;
        });
        try {
          final created = await state.addBeneficiary(_lookedUp!.userId);
          beneficiaryId = created.id;
          removeAfterSend = !_saveToBeneficiaries && !_alreadySaved;
        } on ApiException catch (error) {
          if (mounted) setState(() => _lookupError = error.message);
          return;
        } catch (_) {
          if (mounted) {
            setState(() => _lookupError = 'Could not prepare recipient.');
          }
          return;
        } finally {
          if (mounted) setState(() => _continuing = false);
        }
      }
    } else if (beneficiaryId != null) {
      final saved = state.savedBeneficiaries
          .where((b) => b.id == beneficiaryId)
          .firstOrNull;
      final basic = state.beneficiaries
          .where((b) => b.id == beneficiaryId)
          .firstOrNull;
      if (saved != null) {
        recipientUserId = saved.recipientUserId;
        recipientName = saved.fullName;
        recipientAccount = saved.accountNumber;
      } else if (basic != null) {
        recipientUserId = basic.recipientUserId;
        final known = state.knownRecipients[basic.recipientUserId];
        recipientName = known?.fullName;
        recipientAccount = known?.accountNumber;
      }
    }

    if (beneficiaryId == null || recipientUserId == null) {
      setState(
        () => _lookupError =
            'Verify a recipient account or select a saved beneficiary.',
      );
      return;
    }

    final rawAmt = _amount.text.trim();
    final canonicalAmt = rawAmt.contains('.') ? rawAmt : '$rawAmt.00';
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    context.go(
      '/payment/review',
      PaymentDraft(
        beneficiaryId: beneficiaryId,
        recipientUserId: recipientUserId,
        amount: canonicalAmt,
        recipientName: recipientName,
        recipientAccountNumber: recipientAccount,
        removeBeneficiaryAfterSend: removeAfterSend,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final wallet = state.wallet;
    return Screen(
      title: 'Send money',
      actions: [
        if (state.isAuthenticated)
          IconButton(
            tooltip: 'Scan QR code',
            onPressed: _scanQr,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
      ],
      bottom: ActionButton(
        'Continue to transfer',
        busy: _continuing || state.transfersLoading,
        onPressed: _continuing || state.transfersLoading
            ? null
            : _continueToReview,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Send to a Credify account',
              subtitle:
                  'Enter a 10-digit account number, email, phone, or scan a friend’s Receive QR code.',
            ),
            if (!state.isAuthenticated)
              Panel(
                child: EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'Sign in to continue',
                  description:
                      'Instant P2P transfers require a signed-in Credify account.',
                  action: ActionButton(
                    'Log in',
                    onPressed: () => context.go('/login'),
                  ),
                ),
              )
            else ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LabeledField(
                      'Recipient account, email, or phone',
                      controller: _lookupController,
                      hint: 'e.g. 8100000010 or friend@example.com',
                      prefixIcon: Icons.search_rounded,
                      suffix: IconButton(
                        tooltip: 'Scan QR code',
                        onPressed: _scanQr,
                        icon: Icon(
                          Icons.qr_code_scanner_rounded,
                          color: context.colors.primary,
                        ),
                      ),
                    ),
                    ActionButton(
                      'Verify recipient',
                      outline: true,
                      busy: _lookingUp,
                      onPressed: _lookingUp ? null : _lookupRecipient,
                    ),
                    if (_lookupError != null) ...[
                      const SizedBox(height: 12),
                      _InlineError(message: _lookupError!),
                    ],
                    if (_lookedUp != null) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.tint,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: context.colors.primary,
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                AvatarInitials(
                                  name: _lookedUp!.fullName,
                                  size: 40,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _lookedUp!.fullName,
                                        style: context.text.labelLarge,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Credify · ${_lookedUp!.accountNumber}',
                                        style: context.text.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.verified_rounded,
                                  color: context.colors.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Divider(height: 1),
                            if (_alreadySaved)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.bookmark_added_rounded,
                                      size: 18,
                                      color: context.colors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Saved in your beneficiaries',
                                      style: context.text.bodySmall?.copyWith(
                                        color: context.colors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Expanded(
                                    child: SwitchListTile.adaptive(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        'Save to beneficiaries',
                                        style: context.text.labelMedium,
                                      ),
                                      value: _saveToBeneficiaries,
                                      onChanged: (v) => setState(
                                        () => _saveToBeneficiaries = v,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _savingBen
                                        ? null
                                        : _saveCurrentBeneficiary,
                                    child: Text(
                                      _savingBen ? 'Saving…' : 'Save now',
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (state.beneficiaries.isNotEmpty ||
                  state.savedBeneficiaries.isNotEmpty) ...[
                const SectionLabel('Saved beneficiaries'),
                Panel(
                  child: _SavedBeneficiaryPicker(
                    selectedId: _beneficiaryId,
                    onChanged: (id, lookup) => setState(() {
                      _beneficiaryId = id;
                      _lookedUp = lookup;
                      _alreadySaved = true;
                      _saveToBeneficiaries = true;
                      _lookupError = null;
                      if (lookup != null) {
                        _lookupController.text = lookup.accountNumber;
                      }
                    }),
                    onDelete: (id) async {
                      await state.deleteBeneficiary(id);
                      if (!context.mounted) return;
                      if (_beneficiaryId == id) {
                        setState(() {
                          _beneficiaryId = null;
                          _alreadySaved = false;
                        });
                      }
                      context.message('Beneficiary removed.');
                    },
                    onRefresh: state.loadBeneficiaries,
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (wallet != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Available balance',
                          style: context.text.bodySmall,
                        ),
                        Text(
                          formatMoney(wallet.currency, wallet.balance),
                          style: context.text.labelLarge?.copyWith(
                            color: context.colors.primary,
                            fontFamily: 'Outfit',
                            fontFamilyFallback: const ['Inter'],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  LabeledField(
                    'Amount (NGN)',
                    controller: _amount,
                    hint: '0.00',
                    prefixText: '₦ ',
                    textStyle: context.text.headlineMedium?.copyWith(
                      fontSize: 28,
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    formatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    validator: validateAmount,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [500, 1000, 5000, 10000, 25000]
                        .map(
                          (v) => ActionChip(
                            label: Text(formatMoney('NGN', '$v')),
                            onPressed: () =>
                                setState(() => _amount.text = '$v'),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedBeneficiaryPicker extends StatelessWidget {
  const _SavedBeneficiaryPicker({
    required this.selectedId,
    required this.onChanged,
    required this.onDelete,
    required this.onRefresh,
  });

  final String? selectedId;
  final void Function(String id, AccountLookupResult? lookup) onChanged;
  final Future<void> Function(String id) onDelete;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final directory = state.savedBeneficiaries;
    final raw = state.beneficiaries;
    if (state.beneficiariesLoading && directory.isEmpty && raw.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final items = directory.isNotEmpty
        ? directory
        : raw
              .map((b) {
                final known = state.knownRecipients[b.recipientUserId];
                return SavedBeneficiaryDirectoryItem(
                  id: b.id,
                  recipientUserId: b.recipientUserId,
                  fullName:
                      known?.fullName ??
                      'Credify user ${b.recipientUserId.substring(0, 8)}…',
                  accountNumber: known?.accountNumber,
                  createdAt: b.createdAt,
                );
              })
              .toList(growable: false);

    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Builder(
            builder: (context) {
              final item = items[i];
              final selected = item.id == selectedId;
              return InkWell(
                onTap: () => onChanged(
                  item.id,
                  item.accountNumber != null
                      ? AccountLookupResult(
                          userId: item.recipientUserId,
                          fullName: item.fullName,
                          accountNumber: item.accountNumber!,
                        )
                      : null,
                ),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? context.tint
                        : context.theme.inputDecorationTheme.fillColor,
                    borderRadius: BorderRadius.circular(14),
                    border: selected
                        ? Border.all(color: context.colors.primary, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      AvatarInitials(name: item.fullName, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.fullName, style: context.text.labelLarge),
                            Text(
                              item.accountNumber != null
                                  ? 'Account ${item.accountNumber}'
                                  : 'Saved Credify recipient',
                              style: context.text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove beneficiary',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => onDelete(item.id),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: context.colors.onSurfaceVariant,
                        ),
                      ),
                      Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? context.colors.primary
                            : context.colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ],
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

class ReviewPaymentScreen extends StatefulWidget {
  const ReviewPaymentScreen({super.key, required this.draft});
  final PaymentDraft draft;

  @override
  State<ReviewPaymentScreen> createState() => _ReviewPaymentScreenState();
}

class _ReviewPaymentScreenState extends State<ReviewPaymentScreen> {
  final String _idempotencyKey = newTransferIdempotencyKey();
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _submitting = false;
  String? _error;
  TransferRecord? _completed;

  @override
  void dispose() {
    _password.clear();
    _password.dispose();
    super.dispose();
  }

  Future<void> _sendNow() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final pwd = _password.text;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final state = AppScope.of(context);
    try {
      final intent = await state.createTransferIntent(
        beneficiaryId: widget.draft.beneficiaryId,
        amount: widget.draft.amount,
        idempotencyKey: _idempotencyKey,
      );
      final executed = await state.executeTransfer(
        workflowId: intent.id,
        password: pwd,
      );
      if (widget.draft.removeBeneficiaryAfterSend) {
        try {
          await state.deleteBeneficiary(widget.draft.beneficiaryId);
        } catch (_) {}
      }
      _password.clear();
      if (!mounted) return;
      if (executed.state == 'SUCCEEDED') {
        setState(() => _completed = executed);
      } else {
        setState(
          () => _error =
              'Transfer status: ${executed.state.replaceAll('_', ' ')}. Check Activity for updates.',
        );
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Could not complete transfer. Check your connection and retry.',
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final recipientLabel =
        widget.draft.recipientName ??
        'Credify user ${widget.draft.recipientUserId.substring(0, 8)}…';

    if (_completed != null) {
      return Screen(
        title: 'Transfer receipt',
        bottom: ActionButton(
          'Done',
          onPressed: () =>
              Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),
            Container(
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
            const SizedBox(height: 20),
            Text('Transfer successful', style: context.text.headlineSmall),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(_completed!.currency, _completed!.amount),
                style: context.text.headlineLarge?.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const StatusChip('Instant transfer · Completed'),
            const SizedBox(height: 24),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RowPair('Recipient', recipientLabel),
                  if (widget.draft.recipientAccountNumber != null) ...[
                    const Divider(),
                    _RowPair(
                      'Account number',
                      widget.draft.recipientAccountNumber!,
                    ),
                  ],
                  const Divider(),
                  _RowPair(
                    'Reference',
                    _completed!.id.substring(0, 12).toUpperCase(),
                  ),
                  const Divider(),
                  const _RowPair('Fee', '₦0.00'),
                  if (state.wallet != null) ...[
                    const Divider(),
                    _RowPair(
                      'New balance',
                      formatMoney(
                        state.wallet!.currency,
                        state.wallet!.balance,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Screen(
      title: 'Confirm transfer',
      bottom: ActionButton(
        'Send ${formatMoney('NGN', widget.draft.amount)}',
        busy: _submitting || state.busy,
        onPressed: _submitting || state.busy ? null : _sendNow,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Review and authorize.',
              subtitle:
                  'Enter your account password to debit your Credify NGN wallet and credit the recipient immediately.',
            ),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              child: Center(
                child: Column(
                  children: [
                    Text('Transfer amount', style: context.text.bodyMedium),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatMoney('NGN', widget.draft.amount),
                        style: context.text.headlineLarge,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RowPair('Recipient', recipientLabel),
                  if (widget.draft.recipientAccountNumber != null) ...[
                    const Divider(),
                    _RowPair(
                      'Account number',
                      widget.draft.recipientAccountNumber!,
                    ),
                  ],
                  const Divider(),
                  const _RowPair('Transfer fee', '₦0.00'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Panel(
              child: LabeledField(
                'Confirm your password',
                controller: _password,
                hint: 'Enter your Credify login password',
                prefixIcon: Icons.lock_outline_rounded,
                obscure: !_showPassword,
                validator: (v) => (v ?? '').isEmpty
                    ? 'Enter your password to authorize.'
                    : null,
                suffix: IconButton(
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                  icon: Icon(
                    _showPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Notice(_error!, icon: Icons.error_outline_rounded, error: true),
            ],
          ],
        ),
      ),
    );
  }
}

class _RowPair extends StatelessWidget {
  const _RowPair(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Expanded(child: Text(label, style: context.text.bodyMedium)),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: context.text.labelLarge,
          ),
        ),
      ],
    ),
  );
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
                : '${formatMoney('NGN', widget.draft!.amount)} · Credify user ${widget.draft!.recipientUserId}',
          ),
          Panel(
            child: LabeledField(
              '4-digit transaction PIN',
              controller: _pin,
              hint: 'Do not enter your real PIN',
              prefixIcon: Icons.pin_outlined,
              obscure: true,
              keyboardType: TextInputType.number,
              formatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              validator: (v) =>
                  (v ?? '').length == 4 ? null : 'Enter a 4-digit PIN.',
            ),
          ),
          const SizedBox(height: 16),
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
  Widget build(BuildContext context) {
    final state = preview ? null : AppScope.of(context);
    final wallet = state?.wallet;
    final user = state?.user;
    final hasLiveWallet =
        !preview &&
        (state?.isAuthenticated ?? false) &&
        wallet?.accountNumber != null;

    return Screen(
      title: 'Receive money',
      preview: preview,
      bottom: ActionButton(
        preview
            ? 'Preview request'
            : hasLiveWallet
            ? 'Copy account number'
            : state!.isAuthenticated
            ? 'Verify BVN to get account'
            : 'Set up your account',
        icon: hasLiveWallet ? Icons.copy_rounded : null,
        onPressed: () async {
          if (preview) {
            await unavailable(
              context,
              title: 'Sample payment request',
              detail:
                  'No request was created. Sign in to a connected account to request money.',
            );
          } else if (hasLiveWallet) {
            await Clipboard.setData(
              ClipboardData(text: wallet!.accountNumber!),
            );
            if (context.mounted) {
              context.message('Account ${wallet.accountNumber} copied.');
            }
          } else if (state!.isAuthenticated) {
            context.go(
              '/verification/identity',
              const IdentityFormOptions(IdentityKind.bvn, preview: false),
            );
          } else {
            context.go('/signup');
          }
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Money, straight to you.',
            subtitle:
                'Share your 10-digit Credify account number or personal QR code.',
          ),
          if (preview) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sample Credify ID', style: context.text.bodyMedium),
                  const SizedBox(height: 8),
                  const Text(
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
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: context.cardShadow,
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
            Center(
              child: TextButton(
                onPressed: () => unavailable(
                  context,
                  title: 'Sample QR only',
                  detail: 'There is no live receive link to share.',
                ),
                child: const Text('Share'),
              ),
            ),
          ] else if (hasLiveWallet) ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your 10-digit Credify account',
                    style: context.text.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    wallet!.accountNumber!,
                    style: context.text.headlineMedium?.copyWith(
                      fontFamily: 'Outfit',
                      fontWeight: FontWeight.w700,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${user!.fullName} · Credify MFB',
                    style: context.text.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: context.cardShadow,
                ),
                child: QrImageView(
                  data: 'credify://pay?account=${wallet.accountNumber}',
                  size: 210,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Center(
              child: Text(
                'Scan with a phone camera (deep link) or tap Scan QR inside Credify Send to pay ${wallet.accountNumber}.',
                textAlign: TextAlign.center,
                style: context.text.bodyMedium,
              ),
            ),
            const SizedBox(height: 20),
            ActionButton(
              'Copy full details',
              outline: true,
              icon: Icons.share_outlined,
              onPressed: () async {
                final text =
                    'Credify Account\nName: ${user.fullName}\nAccount Number: ${wallet.accountNumber}\nPay link: credify://pay?account=${wallet.accountNumber}';
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) {
                  context.message('Full receive details copied.');
                }
              },
            ),
          ] else
            Panel(
              child: EmptyState(
                icon: Icons.qr_code_2_rounded,
                title: 'Your receive details belong here',
                description: state!.isAuthenticated
                    ? 'Verify your BVN to activate your 10-digit Credify account number and QR code.'
                    : 'Create and verify your account to get your 10-digit Credify account number and QR code.',
              ),
            ),
        ],
      ),
    );
  }
}
