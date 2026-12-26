import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_state.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/credify_api.dart';
import '../../data/models.dart';

const _expiryOptions = [
  ('2_weeks', '2 weeks'),
  ('3_weeks', '3 weeks'),
  ('1_month', '1 month'),
  ('2_months', '2 months (max)'),
];

String _expiryLabel(String code) => switch (code) {
  '2_weeks' => '2 weeks',
  '3_weeks' => '3 weeks',
  '1_month' => '1 month',
  '2_months' => '2 months',
  _ => '1 month',
};

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});

  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  int _tab = 0; // 0 = Explore, 1 = My Tickets, 2 = Hosting
  final _search = TextEditingController();
  List<EventRecord> _explore = const [];
  List<EventRecord> _hosting = const [];
  List<EventTicketRecord> _tickets = const [];
  bool _loading = false;
  bool _loadedOnce = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (state.isAuthenticated && !_loadedOnce) {
      _loadedOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final state = AppScope.of(context);
    if (!state.isAuthenticated) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        state.api.listEvents(query: _search.text.trim()),
        state.api.listMyTickets(),
        state.api.listEvents(mine: true),
      ]);
      if (!mounted) return;
      setState(() {
        _explore = results[0] as List<EventRecord>;
        _tickets = results[1] as List<EventTicketRecord>;
        _hosting = results[2] as List<EventRecord>;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load events right now.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);

    return Screen(
      title: 'Events & Tickets',
      actions: [
        IconButton(
          tooltip: 'Refresh events',
          onPressed: state.isAuthenticated && !_loading ? _refresh : null,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bottom: ActionButton(
        state.isAuthenticated ? 'Host an event' : 'Log in to explore events',
        icon: state.isAuthenticated ? Icons.add_rounded : Icons.login_rounded,
        onPressed: () async {
          if (!state.isAuthenticated) {
            context.go('/login');
            return;
          }
          await Navigator.of(context).pushNamed('/events/create');
          if (mounted) _refresh();
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Discover & host events.',
            subtitle:
                'Share tiered payment links (Regular, Premium, Exclusive) with friends, track sales in your event wallet, and withdraw anytime.',
          ),
          if (!state.isAuthenticated)
            Panel(
              child: EmptyState(
                icon: Icons.confirmation_num_outlined,
                title: 'Sign in for events & ticketing',
                description:
                    'Host events, share payment checkout links, track sales in your event wallet, and withdraw to your Credify balance.',
                action: ActionButton(
                  'Log in',
                  onPressed: () => context.go('/login'),
                ),
              ),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Explore (${_explore.length})'),
                  selected: _tab == 0,
                  onSelected: (_) => setState(() => _tab = 0),
                ),
                ChoiceChip(
                  label: Text('My Tickets (${_tickets.length})'),
                  selected: _tab == 1,
                  onSelected: (_) => setState(() => _tab = 1),
                ),
                ChoiceChip(
                  label: Text('Hosting (${_hosting.length})'),
                  selected: _tab == 2,
                  onSelected: (_) => setState(() => _tab = 2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Notice(_error!, icon: Icons.error_outline_rounded, error: true),
              const SizedBox(height: 14),
            ],
            if (_loading &&
                _explore.isEmpty &&
                _tickets.isEmpty &&
                _hosting.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_tab == 0) ...[
              TextField(
                controller: _search,
                onSubmitted: (_) => _refresh(),
                decoration: InputDecoration(
                  hintText: 'Search concerts, tech, venue, code…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: IconButton(
                    tooltip: 'Search',
                    onPressed: _refresh,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_explore.isEmpty)
                const Panel(
                  child: EmptyState(
                    icon: Icons.event_outlined,
                    title: 'No events yet',
                    description:
                        'Be the first to host an event and get shareable ticket payment links!',
                  ),
                )
              else
                for (final event in _explore)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _EventCard(
                      event: event,
                      onTap: () async {
                        await Navigator.of(
                          context,
                        ).pushNamed('/events/detail', arguments: event.id);
                        if (mounted) _refresh();
                      },
                    ),
                  ),
            ] else if (_tab == 1) ...[
              if (_tickets.isEmpty)
                const Panel(
                  child: EmptyState(
                    icon: Icons.qr_code_2_rounded,
                    title: 'No tickets purchased yet',
                    description:
                        'Tickets you buy will appear here as scannable QR passes.',
                  ),
                )
              else
                for (final ticket in _tickets)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TicketCard(
                      ticket: ticket,
                      onTap: () => showTicketQrSheet(context, ticket),
                    ),
                  ),
            ] else ...[
              if (_hosting.isEmpty)
                const Panel(
                  child: EmptyState(
                    icon: Icons.stadium_outlined,
                    title: 'Not hosting any events yet',
                    description:
                        'Tap Host an event below to set up Regular, Premium, and Exclusive tiers with your dedicated event wallet.',
                  ),
                )
              else
                for (final event in _hosting)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _EventCard(
                      event: event,
                      showSubwallet: true,
                      onTap: () async {
                        await Navigator.of(
                          context,
                        ).pushNamed('/events/detail', arguments: event.id);
                        if (mounted) _refresh();
                      },
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.onTap,
    this.showSubwallet = false,
  });
  final EventRecord event;
  final VoidCallback onTap;
  final bool showSubwallet;

  @override
  Widget build(BuildContext context) {
    final date = event.startsAt.toLocal();
    final dateStr = MaterialLocalizations.of(context).formatMediumDate(date);
    final lowestTier = event.tiers.isEmpty
        ? null
        : event.tiers.reduce(
            (a, b) =>
                (double.tryParse(a.price) ?? 0) <=
                    (double.tryParse(b.price) ?? 0)
                ? a
                : b,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusChip(event.category),
                if (event.isExpired)
                  const StatusChip('Expired', error: true)
                else
                  StatusChip(event.code),
                Text(
                  '$dateStr · ${event.expectedAttendance} expected',
                  style: context.text.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(event.title, style: context.text.titleLarge),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: context.colors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    event.venue,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tier in event.tiers.take(3))
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: context.tint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${tier.name} · ${formatMoney(tier.currency, tier.price)}',
                      style: context.text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: context.colors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    showSubwallet && event.subwalletBalance != null
                        ? 'Event wallet: ${formatMoney('NGN', event.subwalletBalance!)}'
                        : lowestTier != null
                        ? 'From ${formatMoney(lowestTier.currency, lowestTier.price)}'
                        : 'Free',
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleMedium?.copyWith(
                      fontFamily: 'Outfit',
                      fontFamilyFallback: const ['Inter'],
                      color: context.colors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${event.totalSold}/${event.totalCapacity} sold',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket, required this.onTap});
  final EventTicketRecord ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(20),
    child: Panel(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: context.tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.qr_code_2_rounded,
              size: 28,
              color: context.colors.primary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ticket.eventTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  '${ticket.tierName} · ${ticket.attendeeName}',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusChip(
                      ticket.isCheckedIn ? 'Checked in' : 'Valid pass',
                      warning: ticket.isCheckedIn,
                    ),
                    Text(
                      ticket.ticketCode,
                      style: context.text.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    ),
  );
}

Future<void> showTicketQrSheet(
  BuildContext context,
  EventTicketRecord ticket,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (sheetContext) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusChip(ticket.tierName),
          const SizedBox(height: 10),
          Text(
            ticket.eventTitle,
            textAlign: TextAlign.center,
            style: sheetContext.text.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            ticket.eventVenue,
            textAlign: TextAlign.center,
            style: sheetContext.text.bodyMedium,
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: sheetContext.cardShadow,
            ),
            child: QrImageView(
              data: 'credify:ticket:${ticket.ticketCode}',
              size: 200,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                ticket.ticketCode,
                style: sheetContext.text.titleLarge?.copyWith(
                  fontFamily: 'Outfit',
                  fontWeight: FontWeight.w700,
                  color: sheetContext.colors.primary,
                ),
              ),
              IconButton(
                tooltip: 'Copy ticket code',
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: ticket.ticketCode),
                  );
                  if (sheetContext.mounted) {
                    sheetContext.message('Ticket code copied.');
                  }
                },
                icon: Icon(
                  Icons.copy_rounded,
                  size: 20,
                  color: sheetContext.colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Attendee · ${ticket.attendeeName}'),
                const Divider(height: 22),
                Text('Paid · ${formatMoney(ticket.currency, ticket.amount)}'),
                const Divider(height: 22),
                Text(
                  'Status · ${ticket.isCheckedIn ? 'Checked in' : 'Valid for entry'}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ActionButton('Close', onPressed: () => Navigator.pop(sheetContext)),
        ],
      ),
    ),
  ),
);

class _TierDraft {
  _TierDraft({
    required String name,
    required String description,
    required String price,
    required String quantity,
  }) : name = TextEditingController(text: name),
       description = TextEditingController(text: description),
       price = TextEditingController(text: price),
       quantity = TextEditingController(text: quantity);

  final TextEditingController name;
  final TextEditingController description;
  final TextEditingController price;
  final TextEditingController quantity;

  void dispose() {
    name.dispose();
    description.dispose();
    price.dispose();
    quantity.dispose();
  }
}

class CreateEventScreen extends StatefulWidget {
  const CreateEventScreen({super.key});

  @override
  State<CreateEventScreen> createState() => _CreateEventScreenState();
}

class _CreateEventScreenState extends State<CreateEventScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _venue = TextEditingController();
  final _attendance = TextEditingController(text: '200');
  final _description = TextEditingController();
  String _category = 'Concert';
  String _expiryOption = '1_month';
  DateTime _startsAt = DateTime.now().add(const Duration(days: 7));
  bool _submitting = false;
  String? _error;

  late final List<_TierDraft> _tiers = [
    _TierDraft(
      name: 'Regular',
      description: 'Standard entry pass',
      price: '5000',
      quantity: '120',
    ),
    _TierDraft(
      name: 'Premium',
      description: 'VIP seating & priority access',
      price: '15000',
      quantity: '60',
    ),
    _TierDraft(
      name: 'Exclusive',
      description: 'Backstage & VIP table experience',
      price: '50000',
      quantity: '20',
    ),
  ];

  @override
  void dispose() {
    _title.dispose();
    _venue.dispose();
    _attendance.dispose();
    _description.dispose();
    for (final tier in _tiers) {
      tier.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startsAt,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null && mounted) {
      setState(() {
        _startsAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _startsAt.hour,
          _startsAt.minute,
        );
      });
    }
  }

  Future<void> _publish() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      context.go('/login');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final tiersPayload = _tiers.map((t) {
        final rawPrice = t.price.text.trim();
        final canonicalPrice = rawPrice.contains('.')
            ? rawPrice
            : '$rawPrice.00';
        return {
          'name': t.name.text.trim(),
          'description': t.description.text.trim(),
          'price': canonicalPrice,
          'quantity': int.parse(t.quantity.text.trim()),
        };
      }).toList();

      final created = await state.api.createEvent(
        title: _title.text.trim(),
        description: _description.text.trim(),
        venue: _venue.text.trim(),
        category: _category,
        startsAt: _startsAt,
        expectedAttendance: int.parse(_attendance.text.trim()),
        expiryOption: _expiryOption,
        tiers: tiersPayload,
      );
      if (!mounted) return;
      context.message(
        'Event published (${created.code})! Share your payment links.',
      );
      Navigator.of(
        context,
      ).pushReplacementNamed('/events/detail', arguments: created.id);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not publish event. Check details.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = MaterialLocalizations.of(
      context,
    ).formatMediumDate(_startsAt);
    return Screen(
      title: 'Host an event',
      bottom: ActionButton(
        'Publish event & generate links',
        busy: _submitting,
        onPressed: _submitting ? null : _publish,
      ),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Heading(
              'Create your event.',
              subtitle:
                  'Choose a fixed link duration (up to 2 months) and customize Regular, Premium, and Exclusive ticket tiers. Payments collect in your dedicated Event Wallet until you withdraw.',
            ),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledField(
                    'Event title',
                    controller: _title,
                    hint: 'e.g. Lagos Afrobeats & Tech Night',
                    prefixIcon: Icons.celebration_outlined,
                    validator: (v) => (v ?? '').trim().length < 3
                        ? 'Enter an event title.'
                        : null,
                  ),
                  LabeledField(
                    'Venue / location',
                    controller: _venue,
                    hint: 'e.g. Landmark Centre, Victoria Island',
                    prefixIcon: Icons.location_on_outlined,
                    validator: (v) => (v ?? '').trim().length < 3
                        ? 'Enter the event venue.'
                        : null,
                  ),
                  LabeledField(
                    'Expected attendance',
                    controller: _attendance,
                    hint: '200',
                    prefixIcon: Icons.groups_outlined,
                    keyboardType: TextInputType.number,
                    formatters: [FilteringTextInputFormatter.digitsOnly],
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n < 1
                          ? 'Enter expected number of guests.'
                          : null;
                    },
                  ),
                  LabeledField(
                    'Event description',
                    controller: _description,
                    hint: 'What should guests expect?',
                    prefixIcon: Icons.notes_rounded,
                    validator: (v) => (v ?? '').trim().length < 5
                        ? 'Enter a short description.'
                        : null,
                  ),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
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
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Event date: $dateLabel',
                              style: context.text.labelLarge,
                            ),
                          ),
                          Text(
                            'Change',
                            style: context.text.labelLarge?.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SectionLabel('Ticket link expiry (fixed presets)'),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose how long your event ticketing link stays active (2 months maximum):',
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (code, label) in _expiryOptions)
                        ChoiceChip(
                          label: Text(label),
                          selected: _expiryOption == code,
                          onSelected: (_) =>
                              setState(() => _expiryOption = code),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SectionLabel('Category'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children:
                  ['Concert', 'Tech', 'Conference', 'Party', 'Sports', 'Campus']
                      .map(
                        (cat) => ChoiceChip(
                          label: Text(cat),
                          selected: _category == cat,
                          onSelected: (_) => setState(() => _category = cat),
                        ),
                      )
                      .toList(),
            ),
            SectionLabel(
              'Ticket tiers (${_tiers.length})',
              action: _tiers.length < 6 ? 'Add tier' : null,
              onAction: _tiers.length < 6
                  ? () => setState(
                      () => _tiers.add(
                        _TierDraft(
                          name: 'VIP Table',
                          description: 'Special group pass',
                          price: '100000',
                          quantity: '10',
                        ),
                      ),
                    )
                  : null,
            ),
            for (var i = 0; i < _tiers.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          StatusChip('Tier ${i + 1}'),
                          if (_tiers.length > 1)
                            IconButton(
                              tooltip: 'Remove tier',
                              onPressed: () {
                                setState(() {
                                  final removed = _tiers.removeAt(i);
                                  removed.dispose();
                                });
                              },
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                color: context.colors.error,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LabeledField(
                        'Tier name',
                        controller: _tiers[i].name,
                        hint: 'Regular, Premium, Exclusive…',
                        validator: (v) => (v ?? '').trim().length < 2
                            ? 'Enter a tier name.'
                            : null,
                      ),
                      LabeledField(
                        'Perks / description',
                        controller: _tiers[i].description,
                        hint: 'What this ticket includes',
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: LabeledField(
                              'Price (NGN)',
                              controller: _tiers[i].price,
                              hint: '5000',
                              prefixText: '₦ ',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              formatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              validator: (v) {
                                final val = double.tryParse(v ?? '');
                                return val == null || val < 0
                                    ? 'Valid price'
                                    : null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: LabeledField(
                              'Seats',
                              controller: _tiers[i].quantity,
                              hint: '100',
                              keyboardType: TextInputType.number,
                              formatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              validator: (v) {
                                final q = int.tryParse(v ?? '');
                                return q == null || q < 1 ? 'At least 1' : null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_error != null) ...[
              Notice(_error!, icon: Icons.error_outline_rounded, error: true),
            ],
          ],
        ),
      ),
    );
  }
}

class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});
  final String eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  EventRecord? _event;
  bool _loading = true;
  bool _buying = false;
  bool _withdrawing = false;
  bool _checkingIn = false;
  String? _selectedTierId;
  int _quantity = 1;
  final _attendee = TextEditingController();
  final _checkInCode = TextEditingController();
  String? _error;
  String? _checkInResult;
  bool _prefilledAttendee = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = AppScope.of(context);
    if (!_prefilledAttendee && state.user != null) {
      _prefilledAttendee = true;
      _attendee.text = state.user!.fullName;
    }
    if (_event == null && _loading && state.isAuthenticated) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  @override
  void dispose() {
    _attendee.dispose();
    _checkInCode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ev = await AppScope.of(context).api.getEvent(widget.eventId);
      if (!mounted) return;
      setState(() {
        _event = ev;
        _selectedTierId ??= ev.tiers.isNotEmpty ? ev.tiers.first.id : null;
      });
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load event.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCheckoutUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) {
        context.message('Link copied! Paste in Chrome to open checkout.');
      }
    }
  }

  Future<void> _withdrawSubwallet() async {
    final ev = _event;
    if (ev == null || _withdrawing) return;
    setState(() {
      _withdrawing = true;
      _error = null;
    });
    try {
      final receipt = await AppScope.of(context).withdrawEventFunds(
        eventId: ev.id,
        idempotencyKey: newTransferIdempotencyKey(),
      );
      await _load();
      if (!mounted) return;
      context.message(
        'Withdrew ${formatMoney(receipt.currency, receipt.amount)} to your main Credify wallet!',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not withdraw event funds right now.');
      }
    } finally {
      if (mounted) setState(() => _withdrawing = false);
    }
  }

  Future<void> _buyTickets() async {
    final ev = _event;
    if (ev == null || _selectedTierId == null) return;
    if (_attendee.text.trim().length < 2) {
      setState(() => _error = 'Enter the attendee full name.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _buying = true;
      _error = null;
    });
    final state = AppScope.of(context);
    try {
      final purchased = await state.api.purchaseEventTickets(
        eventId: ev.id,
        tierId: _selectedTierId!,
        quantity: _quantity,
        attendeeName: _attendee.text.trim(),
        idempotencyKey: newTransferIdempotencyKey(),
      );
      await Future.wait([state.loadWallet(), state.loadActivity(), _load()]);
      if (!mounted) return;
      if (purchased.isNotEmpty) {
        context.message(
          'Purchased ${purchased.length} ticket(s)! QR pass ready.',
        );
        await showTicketQrSheet(context, purchased.first);
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not complete ticket purchase.');
      }
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  Future<void> _checkIn() async {
    final code = _checkInCode.text.trim().toUpperCase();
    if (code.length < 6) {
      setState(
        () => _checkInResult = 'Enter a valid ticket code (CRDTKT-...).',
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _checkingIn = true;
      _checkInResult = null;
    });
    try {
      final ticket = await AppScope.of(
        context,
      ).api.checkInTicket(eventId: widget.eventId, ticketCode: code);
      _checkInCode.clear();
      if (!mounted) return;
      setState(
        () => _checkInResult =
            'Checked in: ${ticket.attendeeName} (${ticket.tierName}) · ${ticket.ticketCode}',
      );
    } on ApiException catch (error) {
      if (mounted) setState(() => _checkInResult = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _checkInResult = 'Could not check in ticket.');
      }
    } finally {
      if (mounted) setState(() => _checkingIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ev = _event;
    if (_loading && ev == null) {
      return const Screen(
        title: 'Event details',
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    if (ev == null) {
      return Screen(
        title: 'Event details',
        child: EmptyState(
          icon: Icons.event_busy_outlined,
          title: 'Event unavailable',
          description: _error ?? 'This event could not be loaded.',
          action: ActionButton('Try again', onPressed: _load),
        ),
      );
    }

    final selectedTier = ev.tiers.firstWhere(
      (t) => t.id == _selectedTierId,
      orElse: () => ev.tiers.first,
    );
    final unitPrice = double.tryParse(selectedTier.price) ?? 0;
    final total = (unitPrice * _quantity).toStringAsFixed(2);
    final dateStr = MaterialLocalizations.of(
      context,
    ).formatFullDate(ev.startsAt.toLocal());
    final expiryDateStr = MaterialLocalizations.of(
      context,
    ).formatMediumDate(ev.expiresAt.toLocal());
    final subBal = double.tryParse(ev.subwalletBalance ?? '0') ?? 0;

    return Screen(
      title: ev.category,
      actions: [
        IconButton(
          tooltip: 'Refresh event',
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      bottom: ev.isOrganizer
          ? ActionButton(
              'Open payment checkout page',
              icon: Icons.open_in_new_rounded,
              onPressed: () => _openCheckoutUrl(ev.shareUrl),
            )
          : ActionButton(
              ev.isExpired
                  ? 'Event link expired'
                  : selectedTier.quantityRemaining < _quantity
                  ? 'Tier sold out'
                  : 'Buy $_quantity × ${selectedTier.name} · ${formatMoney('NGN', total)}',
              busy: _buying,
              onPressed:
                  _buying ||
                      ev.isExpired ||
                      selectedTier.quantityRemaining < _quantity
                  ? null
                  : _buyTickets,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Brand.deep, Brand.deeper],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroTag(ev.code),
                    _HeroTag(ev.category),
                    _HeroTag(
                      ev.isExpired
                          ? 'Expired'
                          : 'Valid ${_expiryLabel(ev.expiryOption)} · until $expiryDateStr',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  ev.title,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  dateStr,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${ev.venue} · Hosted by ${ev.organizerName}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.84),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Panel(child: Text(ev.description, style: context.text.bodyLarge)),
          const SectionLabel('Shareable event checkout link'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Share this link with friends. It carries your special event code (${ev.code}) and opens Credify Pay checkout with your event account number and tier pricing.',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: context.tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          ev.shareUrl,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy event link',
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: ev.shareUrl),
                          );
                          if (context.mounted) {
                            context.message('Event checkout link copied!');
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
                const SizedBox(height: 12),
                Text('Direct tier links', style: context.text.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final tier in ev.tiers)
                      ActionChip(
                        avatar: const Icon(Icons.link_rounded, size: 16),
                        label: Text(
                          '${tier.name} (${formatMoney(tier.currency, tier.price)})',
                        ),
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: tier.shareUrl),
                          );
                          if (context.mounted) {
                            context.message(
                              '${tier.name} payment link copied!',
                            );
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                ActionButton(
                  'Preview checkout page in browser',
                  outline: true,
                  icon: Icons.open_in_browser_rounded,
                  onPressed: () => _openCheckoutUrl(ev.shareUrl),
                ),
              ],
            ),
          ),
          if (ev.isOrganizer) ...[
            const SectionLabel('Event sub-wallet & payout'),
            Panel(
              color: context.tint,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Available in event wallet',
                        style: context.text.bodyMedium,
                      ),
                      if (ev.subwalletAccountNumber != null)
                        StatusChip('Acct ${ev.subwalletAccountNumber}'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatMoney('NGN', ev.subwalletBalance ?? '0.00'),
                    style: context.text.headlineMedium?.copyWith(
                      fontFamily: 'Outfit',
                      fontFamilyFallback: const ['Inter'],
                      fontWeight: FontWeight.w700,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total sales', style: context.text.bodySmall),
                            Text(
                              formatMoney('NGN', ev.totalRevenue ?? '0.00'),
                              style: context.text.labelLarge,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Withdrawn', style: context.text.bodySmall),
                            Text(
                              formatMoney('NGN', ev.totalWithdrawn ?? '0.00'),
                              style: context.text.labelLarge,
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Sold', style: context.text.bodySmall),
                            Text(
                              '${ev.totalSold}/${ev.totalCapacity}',
                              style: context.text.labelLarge,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ActionButton(
                    subBal > 0
                        ? 'Withdraw ${formatMoney('NGN', ev.subwalletBalance!)} to main wallet'
                        : 'No funds to withdraw yet',
                    icon: Icons.account_balance_wallet_outlined,
                    busy: _withdrawing,
                    onPressed: _withdrawing || subBal <= 0
                        ? null
                        : _withdrawSubwallet,
                  ),
                ],
              ),
            ),
            const SectionLabel('Guest check-in'),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LabeledField(
                    'Verify guest ticket code',
                    controller: _checkInCode,
                    hint: 'CRDTKT-XXXXXXXX',
                    prefixIcon: Icons.qr_code_scanner_rounded,
                  ),
                  ActionButton(
                    'Verify & check in guest',
                    outline: true,
                    busy: _checkingIn,
                    onPressed: _checkingIn ? null : _checkIn,
                  ),
                  if (_checkInResult != null) ...[
                    const SizedBox(height: 12),
                    Notice(_checkInResult!, icon: Icons.verified_outlined),
                  ],
                ],
              ),
            ),
          ],
          const SectionLabel('Ticket tiers'),
          for (final tier in ev.tiers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: tier.quantityRemaining > 0 && !ev.isExpired
                    ? () => setState(() => _selectedTierId = tier.id)
                    : null,
                borderRadius: BorderRadius.circular(18),
                child: Panel(
                  padding: const EdgeInsets.all(16),
                  color: _selectedTierId == tier.id && !ev.isOrganizer
                      ? context.tint
                      : context.colors.surface,
                  borderColor: _selectedTierId == tier.id && !ev.isOrganizer
                      ? context.colors.primary
                      : null,
                  child: Row(
                    children: [
                      if (!ev.isOrganizer) ...[
                        Icon(
                          _selectedTierId == tier.id
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _selectedTierId == tier.id
                              ? context.colors.primary
                              : context.colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tier.name, style: context.text.titleMedium),
                            if (tier.description.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                tier.description,
                                style: context.text.bodySmall,
                              ),
                            ],
                            const SizedBox(height: 4),
                            StatusChip(
                              tier.quantityRemaining > 0
                                  ? '${tier.quantityRemaining} left'
                                  : 'Sold out',
                              error: tier.quantityRemaining == 0,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        formatMoney(tier.currency, tier.price),
                        style: context.text.titleMedium?.copyWith(
                          fontFamily: 'Outfit',
                          fontFamilyFallback: const ['Inter'],
                          color: context.colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (!ev.isOrganizer && !ev.isExpired) ...[
            const SizedBox(height: 10),
            Panel(
              child: Column(
                children: [
                  LabeledField(
                    'Attendee full name',
                    controller: _attendee,
                    hint: 'Name shown on QR ticket',
                    prefixIcon: Icons.person_outline_rounded,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Number of tickets', style: context.text.labelLarge),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Decrease tickets',
                            onPressed: _quantity > 1
                                ? () => setState(() => _quantity--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('$_quantity', style: context.text.titleMedium),
                          IconButton(
                            tooltip: 'Increase tickets',
                            onPressed: _quantity < 10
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
          ],
          if (_error != null) ...[
            const SizedBox(height: 14),
            Notice(_error!, icon: Icons.error_outline_rounded, error: true),
          ],
        ],
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  const _HeroTag(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
