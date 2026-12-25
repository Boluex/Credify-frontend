import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';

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
  String _planCodeSuffix = '1gb';
  String _plan = '1GB · 30 days';
  String _recipient = 'For me';
  bool _busy = false;
  String? _error;
  BillPaymentReceipt? _receipt;

  static const _dataPlans = [
    ('500mb', '500MB · 7 days', 300),
    ('1gb', '1GB · 30 days', 500),
    ('2gb', '2GB · 30 days', 1000),
    ('5gb', '5GB · 30 days', 2500),
    ('10gb', '10GB · 30 days', 4500),
  ];

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      context.go('/login');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final providerCode = _network.toLowerCase();
    final productCode = widget.data
        ? '${providerCode}_$_planCodeSuffix'
        : 'airtime_vtu';
    try {
      final result = await state.api.payBill(
        category: widget.data ? 'data' : 'airtime',
        providerCode: providerCode,
        productCode: productCode,
        recipientRef: _phone.text.trim(),
        amount: widget.data ? null : '$_amount.00',
        idempotencyKey: newTransferIdempotencyKey(),
      );
      await Future.wait([state.loadWallet(), state.loadActivity()]);
      if (!mounted) return;
      setState(() => _receipt = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not complete purchase. Try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (_receipt != null) {
      return Screen(
        title: widget.data ? 'Data receipt' : 'Airtime receipt',
        bottom: ActionButton(
          'Done',
          onPressed: () =>
              Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
        ),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                size: 38,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.data ? 'Data delivered!' : 'Airtime sent!',
              style: context.text.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              formatMoney(_receipt!.currency, _receipt!.amount),
              style: context.text.headlineLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Network · ${_receipt!.providerName}'),
                  const Divider(height: 24),
                  Text('Plan · ${_receipt!.productName}'),
                  const Divider(height: 24),
                  Text('Phone · ${_receipt!.recipientRef}'),
                  const Divider(height: 24),
                  Text('Reference · ${_receipt!.reference}'),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Screen(
      title: widget.data ? 'Buy data' : 'Buy airtime',
      bottom: ActionButton(
        state.isAuthenticated
            ? 'Pay ${formatMoney('NGN', '$_amount.00')}'
            : 'Log in to buy',
        busy: _busy,
        onPressed: _busy ? null : _pay,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Heading(
              widget.data ? 'Stay connected.' : 'Instant airtime recharge.',
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['For me', 'For someone else']
                  .map(
                    (r) => ChoiceChip(
                      label: Text(r),
                      selected: _recipient == r,
                      onSelected: (_) => setState(() => _recipient = r),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
            Panel(
              child: LabeledField(
                'Phone number',
                controller: _phone,
                hint: '08030000000',
                prefixIcon: Icons.phone_android_outlined,
                keyboardType: TextInputType.phone,
                formatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                validator: (v) => RegExp(r'^0[789]\d{9}$').hasMatch(v ?? '')
                    ? null
                    : 'Enter a valid 11-digit Nigerian phone number.',
              ),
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
                      onSelected: (_) => setState(() => _network = n),
                    ),
                  )
                  .toList(),
            ),
            SectionLabel(widget.data ? 'Data plans' : 'Select amount'),
            if (widget.data) ...[
              for (final (suffix, plan, price) in _dataPlans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () => setState(() {
                      _planCodeSuffix = suffix;
                      _plan = plan;
                      _amount = price;
                    }),
                    borderRadius: BorderRadius.circular(18),
                    child: Panel(
                      padding: const EdgeInsets.all(16),
                      color: _plan == plan
                          ? context.tint
                          : context.colors.surface,
                      borderColor: _plan == plan
                          ? context.colors.primary
                          : null,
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
                          Text(
                            formatMoney('NGN', '$price'),
                            style: context.text.titleMedium?.copyWith(
                              fontFamily: 'Outfit',
                              fontFamilyFallback: const ['Inter'],
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ] else
              Panel(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [100, 200, 500, 1000, 2000, 5000]
                      .map(
                        (a) => ChoiceChip(
                          label: Text(formatMoney('NGN', '$a')),
                          selected: _amount == a,
                          onSelected: (_) => setState(() => _amount = a),
                        ),
                      )
                      .toList(),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Notice(_error!, icon: Icons.error_outline_rounded, error: true),
            ],
          ],
        ),
      ),
    );
  }
}
