import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';

class SampleTransaction {
  const SampleTransaction(
    this.title,
    this.subtitle,
    this.amount,
    this.status, {
    this.incoming = false,
  });
  final String title, subtitle, amount, status;
  final bool incoming;
}

const sampleTransactions = [
  SampleTransaction('Alex Morgan', 'Oct 1, 2026 · 10:24', '−₦40.00', 'Sent'),
  SampleTransaction(
    'Wallet funded',
    'Bank ending 4417',
    '+₦500.00',
    'Received',
    incoming: true,
  ),
  SampleTransaction('Sam Kim', 'Oct 1, 2026 · 08:02', '−₦18.50', 'Pending'),
  SampleTransaction('Ada O.', 'Bank payment unsuccessful', '−₦75.00', 'Failed'),
];

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, this.preview = false});
  final bool preview;
  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  String _filter = 'All';
  bool? _lastAuthenticated;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.preview) return;
    final appState = AppScope.of(context);
    if (_lastAuthenticated != appState.isAuthenticated) {
      _lastAuthenticated = appState.isAuthenticated;
      if (appState.isAuthenticated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) appState.loadActivity();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.preview ? null : AppScope.of(context);
    final records = appState?.activity ?? const <ActivityRecord>[];
    final filteredLive = records.where((item) {
      return switch (_filter) {
        'Transfers' => item.kind == 'transfer',
        'Bills' => item.kind == 'bill',
        'Events' => item.kind == 'ticket',
        'Funding' => item.kind == 'funding',
        _ => true,
      };
    }).toList();

    final filteredSamples = sampleTransactions
        .where((t) => _filter == 'All' || t.status == _filter)
        .toList();

    return RefreshIndicator(
      onRefresh: () async {
        if (!widget.preview && appState!.isAuthenticated) {
          await Future.wait([appState.loadActivity(), appState.loadWallet()]);
        }
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (widget.preview) const BackButton(),
                Text('Activity', style: context.text.headlineSmall),
              ],
            ),
            const SizedBox(height: 16),
            if (widget.preview) ...[
              const PreviewNotice(),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['All', 'Sent', 'Received', 'Pending']
                    .map(
                      (label) => ChoiceChip(
                        label: Text(label),
                        selected: _filter == label,
                        onSelected: (_) => setState(() => _filter = label),
                      ),
                    )
                    .toList(),
              ),
            ],
            if (!widget.preview && !appState!.isAuthenticated)
              Panel(
                child: EmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'Sign in to view activity',
                  description:
                      'Your account activity will appear here after sign-in.',
                  action: ActionButton(
                    'Sign in',
                    onPressed: () => context.go('/welcome'),
                  ),
                ),
              ),
            if (!widget.preview && appState!.isAuthenticated) ...[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['All', 'Transfers', 'Bills', 'Events', 'Funding']
                    .map(
                      (label) => ChoiceChip(
                        label: Text(label),
                        selected: _filter == label,
                        onSelected: (_) => setState(() => _filter = label),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
              if (appState.activityErrorCode != null && records.isNotEmpty) ...[
                const Notice(
                  'Some activity could not be refreshed. Pull down to retry.',
                  error: true,
                ),
                const SizedBox(height: 16),
              ],
              if (appState.activityLoading && records.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (appState.activityErrorCode != null && records.isEmpty)
                Panel(
                  child: EmptyState(
                    icon: Icons.cloud_off_outlined,
                    title: 'Activity is unavailable',
                    description:
                        'We could not load your activity. Try again shortly.',
                    action: ActionButton(
                      'Try again',
                      busy: appState.activityLoading,
                      onPressed: appState.activityLoading
                          ? null
                          : appState.loadActivity,
                    ),
                  ),
                )
              else if (filteredLive.isEmpty)
                Panel(
                  child: EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: _filter == 'All'
                        ? 'No activity yet'
                        : 'No $_filter yet',
                    description:
                        'Transfers, funding, electricity tokens, exam PINs, and event tickets appear here.',
                  ),
                )
              else
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (var i = 0; i < filteredLive.length; i++) ...[
                        if (i > 0) const Divider(indent: 52),
                        ActivityRecordRow(
                          record: filteredLive[i],
                          onTap: () => showActivityReceiptSheet(
                            context,
                            filteredLive[i],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
            if (widget.preview) ...[
              const SectionLabel('Sample activity'),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (var i = 0; i < filteredSamples.length; i++) ...[
                      if (i > 0) const Divider(indent: 52),
                      TransactionRow(transaction: filteredSamples[i]),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ActivityRecordRow extends StatelessWidget {
  const ActivityRecordRow({super.key, required this.record, this.onTap});
  final ActivityRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final failed = record.status == 'REJECTED' || record.status == 'FAILED';
    final pending =
        record.status == 'SUBMITTING' ||
        record.status == 'OUTCOME_UNKNOWN' ||
        record.status == 'CREATED';
    final icon = switch (record.kind) {
      'funding' => Icons.add_circle_outline_rounded,
      'bill' => switch (record.metadata['category']) {
        'electricity' => Icons.bolt_rounded,
        'education' => Icons.school_rounded,
        'data' => Icons.wifi_rounded,
        _ => Icons.phone_android_rounded,
      },
      'ticket' => Icons.confirmation_num_outlined,
      _ =>
        record.isIncoming
            ? Icons.south_west_rounded
            : Icons.arrow_outward_rounded,
    };
    final sign = record.isIncoming ? '+' : '−';
    final date = record.createdAt.toLocal();
    final dateLabel = MaterialLocalizations.of(context).formatMediumDate(date);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: failed ? context.colors.errorContainer : context.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: failed ? context.colors.error : context.colors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${record.subtitle} · $dateLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign${formatMoney(record.currency, record.amount)}',
                  style: context.text.titleMedium?.copyWith(
                    fontFamily: 'Outfit',
                    fontFamilyFallback: const ['Inter'],
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: record.isIncoming ? context.colors.primary : null,
                  ),
                ),
                const SizedBox(height: 4),
                StatusChip(
                  record.status == 'SUCCEEDED'
                      ? 'Completed'
                      : record.status.replaceAll('_', ' '),
                  warning: pending,
                  error: failed,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showActivityReceiptSheet(
  BuildContext context,
  ActivityRecord record,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) {
    final tokenOrPin = record.metadata['token_or_pin'] as String?;
    final serialNumber = record.metadata['serial_number'] as String?;
    final units = record.metadata['units'] as String?;
    final ticketCode = record.metadata['ticket_code'] as String?;
    final date = record.createdAt.toLocal();
    final dateStr = MaterialLocalizations.of(sheetContext).formatFullDate(date);
    final sign = record.isIncoming ? '+' : '−';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Text(record.title, style: sheetContext.text.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    '$sign${formatMoney(record.currency, record.amount)}',
                    style: sheetContext.text.headlineLarge?.copyWith(
                      color: record.isIncoming
                          ? sheetContext.colors.primary
                          : null,
                    ),
                  ),
                  const SizedBox(height: 8),
                  StatusChip(
                    record.status == 'SUCCEEDED' ? 'Completed' : record.status,
                  ),
                  const SizedBox(height: 6),
                  Text(dateStr, style: sheetContext.text.bodySmall),
                ],
              ),
            ),
            if (tokenOrPin != null && tokenOrPin.isNotEmpty) ...[
              const SizedBox(height: 20),
              Panel(
                color: sheetContext.tint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.metadata['category'] == 'electricity'
                          ? '20-digit STS meter token'
                          : 'Exam e-PIN',
                      style: sheetContext.text.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            tokenOrPin,
                            style: sheetContext.text.titleLarge?.copyWith(
                              fontFamily: 'Outfit',
                              fontWeight: FontWeight.w700,
                              color: sheetContext.colors.primary,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy token',
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: tokenOrPin),
                            );
                            if (sheetContext.mounted) {
                              sheetContext.message('Copied to clipboard.');
                            }
                          },
                          icon: Icon(
                            Icons.copy_rounded,
                            color: sheetContext.colors.primary,
                          ),
                        ),
                      ],
                    ),
                    if (units != null) ...[
                      const SizedBox(height: 4),
                      Text('Units: $units', style: sheetContext.text.bodySmall),
                    ],
                    if (serialNumber != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Serial: $serialNumber',
                        style: sheetContext.text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (ticketCode != null && ticketCode.isNotEmpty) ...[
              const SizedBox(height: 20),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: QrImageView(
                    data: 'credify:ticket:$ticketCode',
                    size: 168,
                    backgroundColor: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  ticketCode,
                  style: sheetContext.text.titleMedium?.copyWith(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 18),
            Panel(
              child: Column(
                children: [
                  _Detail('Details', record.subtitle),
                  if (record.reference != null) ...[
                    const Divider(),
                    _Detail('Reference', record.reference!),
                  ],
                  const Divider(),
                  _Detail('Settlement', 'Credify Instant NGN'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ActionButton('Done', onPressed: () => Navigator.pop(sheetContext)),
          ],
        ),
      ),
    );
  },
);

class TransactionRow extends StatelessWidget {
  const TransactionRow({super.key, required this.transaction});
  final SampleTransaction transaction;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => context.go('/transaction', transaction),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: transaction.status == 'Failed'
                  ? context.colors.errorContainer
                  : context.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              transaction.incoming
                  ? Icons.south_west_rounded
                  : Icons.arrow_outward_rounded,
              size: 20,
              color: transaction.status == 'Failed'
                  ? context.colors.error
                  : context.colors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.title, style: context.text.labelLarge),
                const SizedBox(height: 2),
                Text(transaction.subtitle, style: context.text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                transaction.amount,
                style: context.text.titleMedium?.copyWith(
                  fontFamily: 'Outfit',
                  fontFamilyFallback: const ['Inter'],
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: transaction.incoming ? context.colors.primary : null,
                ),
              ),
              const SizedBox(height: 4),
              StatusChip(
                transaction.status,
                warning: transaction.status == 'Pending',
                error: transaction.status == 'Failed',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key, required this.transaction});
  final SampleTransaction transaction;
  @override
  Widget build(BuildContext context) => Screen(
    title: 'Transaction',
    preview: true,
    bottom: ActionButton('Send again', onPressed: () => context.go('/send')),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 12),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: transaction.status == 'Failed'
                ? context.colors.errorContainer
                : context.tint,
            shape: BoxShape.circle,
          ),
          child: Icon(
            transaction.incoming
                ? Icons.south_west_rounded
                : Icons.arrow_outward_rounded,
            size: 28,
            color: transaction.status == 'Failed'
                ? context.colors.error
                : context.colors.primary,
          ),
        ),
        const SizedBox(height: 16),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            transaction.amount,
            style: context.text.headlineLarge?.copyWith(
              color: transaction.incoming ? context.colors.primary : null,
            ),
          ),
        ),
        const SizedBox(height: 10),
        StatusChip(
          transaction.status,
          warning: transaction.status == 'Pending',
          error: transaction.status == 'Failed',
        ),
        const SizedBox(height: 10),
        Text('Oct 1, 2026 · 10:24 AM', style: context.text.bodyMedium),
        const SizedBox(height: 24),
        Panel(
          child: Column(
            children: [
              _Detail('To / from', transaction.title),
              const Divider(),
              const _Detail('Source', 'Bank ending 4417'),
              const Divider(),
              const _Detail('Fee', '₦0.00 · sample'),
              const Divider(),
              const _Detail('Reference', 'SAMPLE-88421'),
              const Divider(),
              const _Detail('Note', 'Lunch'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ActionButton(
          'Share sample receipt',
          outline: true,
          onPressed: () => unavailable(
            context,
            title: 'Sample receipt',
            detail:
                'This transaction is a design example. There is no live payment receipt to share.',
          ),
        ),
        TextButton(
          onPressed: () => context.go('/help'),
          child: const Text('Report a problem'),
        ),
      ],
    ),
  );
}

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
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
