import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key, this.data = false});
  final bool data;
  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  String _network = 'MTN';
  int _amount = 500;
  String _plan = '1GB · 30 days';
  String _recipient = 'For me';
  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: widget.data ? 'Buy data' : 'Buy airtime',
    bottom: ActionButton(
      'Review sample purchase',
      onPressed: () {
        if (!_form.currentState!.validate()) {
          return;
        }
        unavailable(
          context,
          title: 'Sample purchase only',
          detail:
              'No airtime or data was ordered, and no money was moved. This payment preview is not connected yet.',
        );
      },
    ),
    child: Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Heading(widget.data ? 'Stay connected.' : 'A little airtime. Ready.'),
          Wrap(
            spacing: 8,
            children: ['For me', 'For someone else']
                .map(
                  (r) => ChoiceChip(
                    label: Text(r),
                    selected: _recipient == r,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _recipient = r),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 20),
          LabeledField(
            'Phone number',
            controller: _phone,
            hint: '0803 000 0000',
            keyboardType: TextInputType.phone,
            formatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(11),
            ],
            validator: (v) => RegExp(r'^0[789]\d{9}$').hasMatch(v ?? '')
                ? null
                : 'Enter a valid 11-digit Nigerian phone number.',
          ),
          if (widget.data)
            TextButton.icon(
              onPressed: () => context.go('/nearby'),
              icon: const Icon(Icons.radar_rounded),
              label: const Text('Buy for someone nearby'),
            ),
          const SectionLabel('Network'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['MTN', 'Airtel', 'Glo', '9mobile']
                .map(
                  (n) => ChoiceChip(
                    label: Text(n),
                    selected: _network == n,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _network = n),
                  ),
                )
                .toList(),
          ),
          SectionLabel(widget.data ? 'Sample plans' : 'Sample amounts'),
          if (widget.data) ...[
            for (final (plan, price) in [
              ('1GB · 30 days', 500),
              ('2GB · 30 days', 1000),
              ('5GB · 30 days', 2500),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  onTap: () => setState(() {
                    _plan = plan;
                    _amount = price;
                  }),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _plan == plan
                            ? context.colors.primary
                            : context.colors.outlineVariant,
                        width: _plan == plan ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _plan == plan
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _plan == plan
                              ? context.colors.primary
                              : context.colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(plan, style: context.text.labelLarge),
                        ),
                        Text('₦$price', style: context.text.titleMedium),
                      ],
                    ),
                  ),
                ),
              ),
          ] else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [100, 200, 500, 1000, 2000, 5000]
                  .map(
                    (a) => ChoiceChip(
                      label: Text('₦$a'),
                      selected: _amount == a,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _amount = a),
                    ),
                  )
                  .toList(),
            ),
          const SizedBox(height: 24),
          const Notice(
            'Sample prices from the supplied design. Live plans, fees, delivery and refund terms must be confirmed before payment.',
            icon: Icons.info_outline_rounded,
          ),
        ],
      ),
    ),
  );
}
