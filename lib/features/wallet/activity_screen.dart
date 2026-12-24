import 'package:flutter/material.dart';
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
          if (mounted) appState.loadTransferHistory();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = widget.preview ? null : AppScope.of(context);
    final history = appState?.transferHistory;
    final filteredSamples = sampleTransactions
        .where((t) => _filter == 'All' || t.status == _filter)
        .toList();
    return SingleChildScrollView(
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
            if (appState.transfersErrorCode != null && history != null) ...[
              const Notice(
                'Some activity could not be refreshed. The records shown may be out of date.',
                error: true,
              ),
              const SizedBox(height: 16),
            ],
            if (appState.transfersLoading && history == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (appState.transfersErrorCode != null && history == null)
              Panel(
                child: EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: 'Activity is unavailable',
                  description:
                      'We could not load your activity. Try again shortly.',
                  action: ActionButton(
                    'Try again',
                    busy: appState.transfersLoading,
                    onPressed: appState.transfersLoading
                        ? null
                        : appState.loadTransferHistory,
                  ),
                ),
              )
            else if (history == null || history.items.isEmpty)
              const Panel(
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No activity yet',
                  description: 'Saved transfer records will appear here.',
                ),
              )
            else ...[
              const SectionLabel('Transfers'),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    for (var i = 0; i < history.items.length; i++) ...[
                      if (i > 0) const Divider(indent: 52),
                      _TransferRow(transfer: history.items[i]),
                    ],
                  ],
                ),
              ),
              if (history.nextCursor != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: ActionButton(
                    'Load more',
                    outline: true,
                    busy: appState.transfersLoading,
                    onPressed: appState.transfersLoading
                        ? null
                        : () => appState.loadTransferHistory(
                            cursor: history.nextCursor,
                          ),
                  ),
                ),
            ],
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
    );
  }
}

class _TransferRow extends StatelessWidget {
  const _TransferRow({required this.transfer});
  final TransferRecord transfer;

  @override
  Widget build(BuildContext context) {
    final date = transfer.createdAt.toLocal();
    final dateLabel = MaterialLocalizations.of(context).formatMediumDate(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: context.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.arrow_outward_rounded,
              size: 20,
              color: context.colors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Transfer', style: context.text.labelLarge),
                const SizedBox(height: 2),
                Text(dateLabel, style: context.text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatMoney(transfer.currency, transfer.amount),
                style: context.text.titleMedium?.copyWith(
                  fontFamily: 'Outfit',
                  fontFamilyFallback: const ['Inter'],
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              StatusChip(
                transfer.state.replaceAll('_', ' '),
                warning:
                    transfer.state == 'SUBMITTING' ||
                    transfer.state == 'OUTCOME_UNKNOWN' ||
                    transfer.state == 'CREATED',
                error: transfer.state == 'REJECTED',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
