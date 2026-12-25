import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});

  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  static const _catalog = <String, List<(String, String, int, String)>>{
    'jamb': [
      ('jamb_utme', 'UTME e-PIN (With Mock)', 7700, 'Profile code required'),
      (
        'jamb_utme_nomock',
        'UTME e-PIN (No Mock)',
        6200,
        'Profile code required',
      ),
      ('jamb_de', 'Direct Entry e-PIN', 5700, 'Profile code required'),
    ],
    'waec': [
      (
        'waec_result',
        'WAEC Result Checker PIN',
        3500,
        'Instant PIN + serial number',
      ),
      (
        'waec_gce',
        'WAEC GCE Registration PIN',
        27000,
        'Private candidates registration',
      ),
    ],
    'neco': [('neco_token', 'NECO Result Token', 1200, 'Instant result token')],
    'nabteb': [
      (
        'nabteb_result',
        'NABTEB Result Checker',
        1000,
        'Instant PIN + serial number',
      ),
    ],
  };

  final _form = GlobalKey<FormState>();
  final _refController = TextEditingController();
  String _body = 'jamb';
  late String _productCode = _catalog['jamb']!.first.$1;
  int _quantity = 1;
  bool _verifying = false;
  bool _paying = false;
  BillVerifyResult? _verified;
  BillPaymentReceipt? _receipt;
  String? _error;

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  (String, String, int, String) get _selectedPlan {
    final plans = _catalog[_body]!;
    return plans.firstWhere(
      (p) => p.$1 == _productCode,
      orElse: () => plans.first,
    );
  }

  Future<void> _verifyCandidate() async {
    final ref = _refController.text.trim();
    if (!RegExp(r'^[A-Za-z0-9]{10,16}$').hasMatch(ref)) {
      setState(
        () => _error = 'Enter a valid 10-digit profile code or phone number.',
      );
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
        category: 'education',
        providerCode: _body,
        productCode: _selectedPlan.$1,
        recipientRef: ref,
      );
      if (!mounted) return;
      setState(() => _verified = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not verify candidate.');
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
      final result = await state.api.payBill(
        category: 'education',
        providerCode: _body,
        productCode: _selectedPlan.$1,
        recipientRef: _refController.text.trim(),
        recipientName: _verified?.customerName,
        quantity: _quantity,
        idempotencyKey: newTransferIdempotencyKey(),
      );
      await Future.wait([state.loadWallet(), state.loadActivity()]);
      if (!mounted) return;
      setState(() => _receipt = result);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not buy exam PIN.');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final plan = _selectedPlan;
    final total = plan.$3 * _quantity;

    if (_receipt != null) {
      return Screen(
        title: 'Exam e-PIN receipt',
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
                Icons.school_rounded,
                size: 38,
                color: context.colors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text('Exam e-PIN ready!', style: context.text.headlineSmall),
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
                    Text('e-PIN / Token', style: context.text.bodySmall),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            _receipt!.tokenOrPin!,
                            style: context.text.headlineSmall?.copyWith(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              color: context.colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy PIN',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: _receipt!.tokenOrPin!),
                            );
                            if (context.mounted) {
                              context.message('PIN copied to clipboard.');
                            }
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            color: context.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (_receipt!.serialNumber != null) ...[
                      const SizedBox(height: 6),
                      StatusChip('Serial: ${_receipt!.serialNumber}'),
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
                  Text('Exam body · ${_receipt!.providerName}'),
                  const Divider(height: 24),
                  Text('Product · ${_receipt!.productName}'),
                  const Divider(height: 24),
                  Text('Candidate ref · ${_receipt!.recipientRef}'),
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
      title: 'Education & Exams',
      bottom: ActionButton(
        state.isAuthenticated
            ? 'Pay ${formatMoney('NGN', '$total.00')}'
            : 'Log in to buy',
        busy: _paying,
        onPressed: _paying ? null : _pay,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'JAMB, WAEC, NECO & NABTEB.',
              subtitle:
                  'Purchase official exam registration e-PINs and result checker tokens directly from your Credify wallet.',
            ),
            const SectionLabel('Examination body'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (code, label) in [
                  ('jamb', 'JAMB'),
                  ('waec', 'WAEC'),
                  ('neco', 'NECO'),
                  ('nabteb', 'NABTEB'),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: _body == code,
                    onSelected: (_) => setState(() {
                      _body = code;
                      _productCode = _catalog[code]!.first.$1;
                      _verified = null;
                    }),
                  ),
              ],
            ),
            const SectionLabel('Choose exam plan'),
            for (final (code, name, price, subtitle) in _catalog[_body]!)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () => setState(() => _productCode = code),
                  borderRadius: BorderRadius.circular(18),
                  child: Panel(
                    padding: const EdgeInsets.all(16),
                    color: _productCode == code
                        ? context.tint
                        : context.colors.surface,
                    borderColor: _productCode == code
                        ? context.colors.primary
                        : null,
                    child: Row(
                      children: [
                        Icon(
                          _productCode == code
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _productCode == code
                              ? context.colors.primary
                              : context.colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: context.text.labelLarge),
                              const SizedBox(height: 2),
                              Text(subtitle, style: context.text.bodySmall),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatMoney('NGN', '$price'),
                          style: context.text.titleMedium?.copyWith(
                            fontFamily: 'Outfit',
                            fontFamilyFallback: const ['Inter'],
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledField(
                    _body == 'jamb'
                        ? 'JAMB 10-digit profile code'
                        : 'Candidate phone or registration ref',
                    controller: _refController,
                    hint: _body == 'jamb' ? 'e.g. 1234567890' : '08030000000',
                    prefixIcon: Icons.badge_outlined,
                    keyboardType: TextInputType.text,
                    validator: (v) =>
                        RegExp(
                          r'^[A-Za-z0-9]{10,16}$',
                        ).hasMatch((v ?? '').trim())
                        ? null
                        : 'Enter a valid 10-digit profile code or phone number.',
                  ),
                  ActionButton(
                    'Verify candidate',
                    outline: true,
                    busy: _verifying,
                    onPressed: _verifying ? null : _verifyCandidate,
                  ),
                  if (_verified != null) ...[
                    const SizedBox(height: 12),
                    Notice(
                      'Verified: ${_verified!.customerName} (${_verified!.addressOrDetail})',
                      icon: Icons.verified_rounded,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Quantity', style: context.text.labelLarge),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Decrease quantity',
                            onPressed: _quantity > 1
                                ? () => setState(() => _quantity--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$_quantity', style: context.text.titleMedium),
                          IconButton(
                            tooltip: 'Increase quantity',
                            onPressed: _quantity < 5
                                ? () => setState(() => _quantity++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                    ],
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
