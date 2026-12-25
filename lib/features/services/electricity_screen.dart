import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';
import '../wallet/funding_screen.dart';

class ElectricityScreen extends StatefulWidget {
  const ElectricityScreen({super.key});

  @override
  State<ElectricityScreen> createState() => _ElectricityScreenState();
}

class _ElectricityScreenState extends State<ElectricityScreen> {
  static const _discos = [
    ('ikedc', 'IKEDC', 'Ikeja Electric'),
    ('ekedc', 'EKEDC', 'Eko Electric'),
    ('aedc', 'AEDC', 'Abuja Electric'),
    ('ibedc', 'IBEDC', 'Ibadan Electric'),
    ('phed', 'PHED', 'Port Harcourt Electric'),
    ('kedco', 'KEDCO', 'Kano Electric'),
    ('eedc', 'EEDC', 'Enugu Electric'),
    ('bedc', 'BEDC', 'Benin Electric'),
  ];

  final _form = GlobalKey<FormState>();
  final _meter = TextEditingController();
  final _amount = TextEditingController(text: '5000');

  String _disco = 'ikedc';
  String _meterType = 'prepaid';
  bool _verifying = false;
  bool _paying = false;
  BillVerifyResult? _verified;
  BillPaymentReceipt? _receipt;
  String? _error;

  @override
  void dispose() {
    _meter.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _verifyMeter() async {
    final meterNo = _meter.text.trim();
    if (!RegExp(r'^\d{11,13}$').hasMatch(meterNo)) {
      setState(() => _error = 'Enter a valid 11 to 13 digit meter number.');
      return;
    }
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      context.go('/login');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _verifying = true;
      _error = null;
      _verified = null;
    });
    try {
      final result = await state.api.verifyBill(
        category: 'electricity',
        providerCode: _disco,
        productCode: _meterType,
        recipientRef: meterNo,
      );
      if (!mounted) return;
      setState(() => _verified = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not verify meter right now.');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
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
      _paying = true;
      _error = null;
    });
    try {
      final raw = _amount.text.trim();
      final canonical = raw.contains('.') ? raw : '$raw.00';
      final result = await state.api.payBill(
        category: 'electricity',
        providerCode: _disco,
        productCode: _meterType,
        recipientRef: _meter.text.trim(),
        recipientName: _verified?.customerName,
        amount: canonical,
        idempotencyKey: newTransferIdempotencyKey(),
      );
      await Future.wait([state.loadWallet(), state.loadActivity()]);
      if (!mounted) return;
      setState(() => _receipt = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not process electricity payment.');
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final wallet = state.wallet;

    if (_receipt != null) {
      return Screen(
        title: 'Electricity receipt',
        bottom: ActionButton(
          'Done',
          onPressed: () =>
              Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.bolt_rounded,
                size: 40,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text('Electricity paid!', style: context.text.headlineSmall),
            const SizedBox(height: 8),
            Text(
              formatMoney(_receipt!.currency, _receipt!.amount),
              style: context.text.headlineLarge?.copyWith(
                color: context.colors.primary,
              ),
            ),
            if (_receipt!.tokenOrPin != null) ...[
              const SizedBox(height: 20),
              Panel(
                color: context.tint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your 20-digit STS meter token',
                      style: context.text.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            _receipt!.tokenOrPin!,
                            style: context.text.titleLarge?.copyWith(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy token',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _receipt!.tokenOrPin!),
                            );
                            if (context.mounted) {
                              context.message('Meter token copied.');
                            }
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (_receipt!.units != null) ...[
                      const SizedBox(height: 6),
                      StatusChip('Units: ${_receipt!.units}'),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Provider · ${_receipt!.providerName}'),
                  const Divider(height: 24),
                  Text('Meter · ${_receipt!.recipientRef}'),
                  if (_receipt!.recipientName != null) ...[
                    const Divider(height: 24),
                    Text('Customer · ${_receipt!.recipientName}'),
                  ],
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
      title: 'Electricity',
      bottom: ActionButton(
        state.isAuthenticated ? 'Pay electricity bill' : 'Log in to pay',
        busy: _paying,
        onPressed: _paying ? null : _pay,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Pay electricity bills.',
              subtitle:
                  'Select your distribution company, verify your meter, and receive an instant STS token.',
            ),
            const SectionLabel('Distribution company (DISCO)'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (code, short, _) in _discos)
                  ChoiceChip(
                    label: Text(short),
                    selected: _disco == code,
                    onSelected: (_) => setState(() {
                      _disco = code;
                      _verified = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _discos.firstWhere((d) => d.$1 == _disco).$3,
              style: context.text.bodySmall,
            ),
            const SectionLabel('Meter type'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (code, label) in [
                  ('prepaid', 'Prepaid meter'),
                  ('postpaid', 'Postpaid bill'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _meterType == code,
                    onSelected: (_) => setState(() {
                      _meterType = code;
                      _verified = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledField(
                    'Meter number',
                    controller: _meter,
                    hint: 'e.g. 45012345678',
                    prefixIcon: Icons.electric_meter_outlined,
                    keyboardType: TextInputType.number,
                    formatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(13),
                    ],
                    validator: (v) => RegExp(r'^\d{11,13}$').hasMatch(v ?? '')
                        ? null
                        : 'Enter a valid 11 to 13 digit meter number.',
                    onChanged: (_) {
                      if (_verified != null) setState(() => _verified = null);
                    },
                  ),
                  ActionButton(
                    'Verify meter',
                    outline: true,
                    busy: _verifying,
                    onPressed: _verifying ? null : _verifyMeter,
                  ),
                  if (_verified != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: context.tint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 18,
                                color: context.colors.primary,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _verified!.customerName,
                                  style: context.text.labelLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _verified!.addressOrDetail,
                            style: context.text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (wallet != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Wallet balance', style: context.text.bodySmall),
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
                    hint: '5000',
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
                    validator: (value) {
                      final base = validateAmount(value);
                      if (base != null) return base;
                      final num = double.tryParse(value ?? '') ?? 0;
                      return num < 500
                          ? 'Minimum electricity payment is ₦500.'
                          : null;
                    },
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [1000, 2000, 5000, 10000, 20000]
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
