import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class FundingScreen extends StatefulWidget {
  const FundingScreen({super.key});
  @override
  State<FundingScreen> createState() => _FundingScreenState();
}

class _FundingScreenState extends State<FundingScreen> {
  bool _linked = false;
  final _amount = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: 'Fund wallet',
    bottom: ActionButton(
      _linked ? 'Link a bank account' : 'Set up your account',
      onPressed: () => context.go(_linked ? '/banks/link' : '/verification'),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Heading(
          'Add money your way.',
          subtitle: 'Fund with a bank transfer or a linked bank account.',
        ),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: false, label: Text('Bank transfer')),
              ButtonSegment(value: true, label: Text('Linked bank')),
            ],
            selected: {_linked},
            onSelectionChanged: (v) => setState(() => _linked = v.first),
            style: ButtonStyle(
              minimumSize: WidgetStateProperty.all(const Size(48, 52)),
              textStyle: WidgetStateProperty.all(context.text.labelLarge),
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (!_linked) ...[
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.account_balance_outlined,
                  color: context.colors.primary,
                ),
                const SizedBox(height: 20),
                Text('Your dedicated account', style: context.text.titleMedium),
                const SizedBox(height: 8),
                Text('Not assigned yet', style: context.text.headlineSmall),
                const SizedBox(height: 12),
                const Text(
                  'Complete account setup to get your bank transfer details when the funding service is available.',
                ),
              ],
            ),
          ),
          const SectionLabel('How bank transfer funding works'),
          const _FundingStep(
            '1',
            'Get your account details',
            'Your account name, number and partner bank will appear here.',
          ),
          const _FundingStep(
            '2',
            'Open your bank app',
            'Send money to your dedicated account using a bank transfer.',
          ),
          const _FundingStep(
            '3',
            'Wait for confirmation',
            'Your wallet updates only after the transfer is confirmed.',
          ),
          const SizedBox(height: 24),
          const Notice(
            'Use only the account details shown in your signed-in Credify account. No account number has been generated in this preview.',
            icon: Icons.info_outline_rounded,
          ),
        ] else ...[
          Form(
            key: _form,
            child: LabeledField(
              'Amount (NGN)',
              controller: _amount,
              hint: '0.00',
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
            children: [1000, 2000, 5000, 10000]
                .map(
                  (v) => ActionChip(
                    label: Text('₦$v'),
                    onPressed: () => setState(() => _amount.text = '$v'),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 24),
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
          const SizedBox(height: 24),
          const Notice(
            'Any fees and authorization requirements will be shown before you confirm funding.',
          ),
        ],
      ],
    ),
  );
}

class _FundingStep extends StatelessWidget {
  const _FundingStep(this.number, this.title, this.description);
  final String number, title, description;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          child: Text(
            number,
            style: context.text.titleMedium?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ),
        const SizedBox(width: 8),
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
    child: Column(
      children: [
        EmptyState(
          icon: Icons.account_balance_outlined,
          title: 'Your banks, together.',
          description:
              'Link an external bank account to fund your Credify wallet.',
        ),
        const Notice(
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
          const SizedBox(height: 16),
          const Text(
            'Sample bank directory · Availability will be confirmed by the connection service.',
          ),
          const SizedBox(height: 12),
          if (banks.isEmpty)
            const EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matching banks',
              description: 'Try a different bank name.',
            ),
          RadioGroup<String>(
            groupValue: _selected,
            onChanged: (v) => setState(() => _selected = v),
            child: Column(
              children: [
                for (final bank in banks) ...[
                  RadioListTile<String>(
                    contentPadding: EdgeInsets.zero,
                    value: bank,
                    title: Text(bank, style: context.text.bodyLarge),
                  ),
                  const Divider(),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Notice(
            'Review the permissions before connecting. You can manage linked accounts from Profile.',
          ),
        ],
      ),
    );
  }
}
