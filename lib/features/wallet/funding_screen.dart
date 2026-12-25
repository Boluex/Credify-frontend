import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';
import '../verification/verification_model.dart';

class FundingScreen extends StatefulWidget {
  const FundingScreen({super.key});
  @override
  State<FundingScreen> createState() => _FundingScreenState();
}

class _FundingScreenState extends State<FundingScreen> {
  bool _linked = false;
  bool _funding = false;
  String? _fundError;
  DemoFundReceipt? _lastReceipt;
  final _amount = TextEditingController();
  final _demoAmount = TextEditingController(text: '25000');
  final _form = GlobalKey<FormState>();
  final _demoForm = GlobalKey<FormState>();

  @override
  void dispose() {
    _amount.dispose();
    _demoAmount.dispose();
    super.dispose();
  }

  Future<void> _submitDemoFund() async {
    if (!_demoForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _funding = true;
      _fundError = null;
    });
    try {
      final raw = _demoAmount.text.trim();
      final canonical = raw.contains('.') ? raw : '$raw.00';
      final receipt = await AppScope.of(context).demoFundWallet(
        amount: canonical,
        idempotencyKey: newTransferIdempotencyKey(),
      );
      if (!mounted) return;
      setState(() => _lastReceipt = receipt);
      context.message(
        'Funded ${formatMoney(receipt.currency, receipt.amount)}! New balance: ${formatMoney(receipt.currency, receipt.balance)}.',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _fundError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _fundError = 'Could not complete top-up. Check connection.',
        );
      }
    } finally {
      if (mounted) setState(() => _funding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppScope.of(context);
    final wallet = appState.wallet;
    final user = appState.user;
    final hasWallet = appState.isAuthenticated && wallet?.accountNumber != null;

    return Screen(
      title: 'Fund wallet',
      bottom: ActionButton(
        _linked
            ? 'Link a bank account'
            : hasWallet
            ? 'Top up wallet now'
            : 'Set up your account',
        busy: !_linked && hasWallet && _funding,
        onPressed: _linked
            ? () => context.go('/banks/link')
            : hasWallet
            ? (_funding ? null : _submitDemoFund)
            : () => context.go(
                appState.isAuthenticated
                    ? '/verification/identity'
                    : '/verification',
                appState.isAuthenticated
                    ? const IdentityFormOptions(
                        IdentityKind.bvn,
                        preview: false,
                      )
                    : null,
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Add money your way.',
            subtitle: 'Fund with a bank transfer or a linked bank account.',
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MethodOption(
                    label: 'Bank transfer',
                    icon: Icons.account_balance_outlined,
                    selected: !_linked,
                    onTap: () => setState(() => _linked = false),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MethodOption(
                    label: 'Linked bank',
                    icon: Icons.link_rounded,
                    selected: _linked,
                    onTap: () => setState(() => _linked = true),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (!_linked) ...[
            if (hasWallet) ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: context.tint,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.account_balance_outlined,
                            color: context.colors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your Credify account',
                                style: context.text.titleMedium,
                              ),
                              Text(
                                'Credify Sandbox MFB',
                                style: context.text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const StatusChip('Active'),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: context.tint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Account number',
                                  style: context.text.bodySmall,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  wallet!.accountNumber!,
                                  style: context.text.headlineSmall?.copyWith(
                                    fontFamily: 'Outfit',
                                    fontWeight: FontWeight.w700,
                                    color: context.colors.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user!.fullName,
                                  style: context.text.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Copy account number',
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: wallet.accountNumber!),
                              );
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
                    ),
                  ],
                ),
              ),
              const SectionLabel('Instant sandbox top-up'),
              Panel(
                child: Form(
                  key: _demoForm,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Credit synthetic NGN directly into your Fineract ledger to test transfers, bills, and event tickets.',
                        style: context.text.bodyMedium,
                      ),
                      const SizedBox(height: 14),
                      LabeledField(
                        'Top-up amount (NGN)',
                        controller: _demoAmount,
                        hint: '25000',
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
                        children: [5000, 10000, 25000, 50000, 100000]
                            .map(
                              (v) => ActionChip(
                                label: Text(formatMoney('NGN', '$v')),
                                onPressed: () =>
                                    setState(() => _demoAmount.text = '$v'),
                              ),
                            )
                            .toList(),
                      ),
                      if (_fundError != null) ...[
                        const SizedBox(height: 12),
                        Notice(
                          _fundError!,
                          icon: Icons.error_outline_rounded,
                          error: true,
                        ),
                      ],
                      if (_lastReceipt != null) ...[
                        const SizedBox(height: 14),
                        Notice(
                          'Added ${formatMoney(_lastReceipt!.currency, _lastReceipt!.amount)} · Ref ${_lastReceipt!.reference} · Balance ${formatMoney(_lastReceipt!.currency, _lastReceipt!.balance)}',
                          icon: Icons.check_circle_outline_rounded,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ] else ...[
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.tint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.account_balance_outlined,
                        color: context.colors.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Your dedicated account',
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text('Not assigned yet', style: context.text.headlineSmall),
                    const SizedBox(height: 10),
                    Text(
                      'Complete BVN verification to generate your 10-digit Credify account number and unlock instant wallet funding.',
                      style: context.text.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SectionLabel('How bank transfer funding works'),
              const Panel(
                child: Column(
                  children: [
                    _FundingStep(
                      '1',
                      'Verify your BVN',
                      'Your 10-digit Credify account number is generated immediately.',
                    ),
                    Divider(height: 20),
                    _FundingStep(
                      '2',
                      'Transfer or demo top-up',
                      'Send NGN from another Credify account or use sandbox top-up.',
                    ),
                    Divider(height: 20),
                    _FundingStep(
                      '3',
                      'Instant ledger settlement',
                      'Your Fineract balance updates immediately upon confirmation.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Notice(
                'Use only the account details shown in your signed-in Credify account.',
                icon: Icons.info_outline_rounded,
              ),
            ],
          ] else ...[
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Form(
                    key: _form,
                    child: LabeledField(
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
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [1000, 2000, 5000, 10000]
                        .map(
                          (v) => ActionChip(
                            label: Text('₦$v'),
                            onPressed: () =>
                                setState(() => _amount.text = '$v'),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No linked bank accounts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Connect a bank account in your name to fund your wallet.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Notice(
              'Any fees and authorization requirements will be shown before you confirm funding.',
            ),
          ],
        ],
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  const _MethodOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Panel(
      padding: const EdgeInsets.all(14),
      color: selected ? context.tint : context.colors.surface,
      borderColor: selected ? context.colors.primary : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: selected
                      ? context.colors.surface.withValues(
                          alpha: context.dark ? 0.25 : 0.85,
                        )
                      : context.tint,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: selected
                      ? context.colors.primary
                      : context.colors.onSurfaceVariant,
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected
                    ? context.colors.primary
                    : context.colors.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            label,
            style: context.text.labelLarge?.copyWith(
              color: selected
                  ? context.colors.primary
                  : context.colors.onSurface,
            ),
          ),
        ],
      ),
    ),
  );
}

class _FundingStep extends StatelessWidget {
  const _FundingStep(this.number, this.title, this.description);
  final String number, title, description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: context.tint,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: context.text.labelLarge?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.labelLarge),
              const SizedBox(height: 4),
              Text(description, style: context.text.bodyMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

String? validateAmount(String? value) {
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value ?? '')) {
    return 'Enter an amount with up to 2 decimal places.';
  }
  final amount = double.tryParse(value!);
  return amount == null || !amount.isFinite || amount <= 0
      ? 'Enter an amount greater than zero.'
      : null;
}

class BanksScreen extends StatelessWidget {
  const BanksScreen({super.key});
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Linked bank accounts',
    bottom: ActionButton(
      'Link a bank account',
      onPressed: () => context.go('/banks/link'),
    ),
    child: const Column(
      children: [
        Panel(
          child: EmptyState(
            icon: Icons.account_balance_outlined,
            title: 'Your banks, together.',
            description:
                'Link an external bank account to fund your Credify wallet.',
          ),
        ),
        SizedBox(height: 16),
        Notice(
          'Only connect accounts in your name. Credify will never ask you to share your bank password in a form.',
        ),
      ],
    ),
  );
}

class LinkBankScreen extends StatefulWidget {
  const LinkBankScreen({super.key});
  @override
  State<LinkBankScreen> createState() => _LinkBankScreenState();
}

class _LinkBankScreenState extends State<LinkBankScreen> {
  final _search = TextEditingController();
  String? _selected;
  static const _banks = [
    'Access Bank',
    'First Bank',
    'Guaranty Trust Bank',
    'United Bank for Africa',
    'Zenith Bank',
  ];
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banks = _banks
        .where((b) => b.toLowerCase().contains(_search.text.toLowerCase()))
        .toList();
    return Screen(
      title: 'Link a bank',
      bottom: ActionButton(
        'Link securely',
        onPressed: _selected == null
            ? null
            : () => unavailable(
                context,
                title: 'Bank linking not connected',
                detail:
                    'No bank was linked. An authorized bank connection service will open here once it is configured.',
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Connect your bank.',
            subtitle: 'Choose a bank to continue to secure authorization.',
          ),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Search banks',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Sample bank directory · Availability will be confirmed by the connection service.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: 14),
          if (banks.isEmpty)
            const Panel(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No matching banks',
                description: 'Try a different bank name.',
              ),
            )
          else
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: RadioGroup<String>(
                groupValue: _selected,
                onChanged: (v) => setState(() => _selected = v),
                child: Column(
                  children: [
                    for (var i = 0; i < banks.length; i++) ...[
                      if (i > 0) const Divider(indent: 52),
                      RadioListTile<String>(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        value: banks[i],
                        title: Text(banks[i], style: context.text.labelLarge),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 20),
          const Notice(
            'Review the permissions before connecting. You can manage linked accounts from Profile.',
          ),
        ],
      ),
    );
  }
}
