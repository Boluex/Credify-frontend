import 'package:flutter/material.dart';

import '../../core/app_state.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/celebrations.dart';
import '../../data/credify_api.dart';

class CelebrationScreen extends StatefulWidget {
  const CelebrationScreen({super.key, this.onboarding = false});

  final bool onboarding;

  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen> {
  late Map<String, bool> _events;
  bool _saving = false;
  String? _error;
  int? _birthdayMonth;
  int? _birthdayDay;
  bool _birthdayEdited = false;

  @override
  void initState() {
    super.initState();
    _events = Map.of(CelebrationPreferences.defaults);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final state = AppScope.of(context);
      if (state.celebrations != null) {
        setState(() => _applyPreferences(state.celebrations!));
      } else if (state.isAuthenticated) {
        try {
          final value = await state.refreshCelebrations();
          if (mounted) setState(() => _applyPreferences(value));
        } catch (_) {
          // Saving will show an actionable error if service is unavailable.
        }
      }
    });
  }

  void _applyPreferences(CelebrationPreferences value) {
    _events = Map.of(value.events);
    if (!_birthdayEdited) {
      _birthdayMonth = value.birthdayMonth;
      _birthdayDay = value.birthdayDay;
    }
  }

  Future<void> _save({bool skip = false}) async {
    if (_saving) return;
    final state = AppScope.of(context);
    if (!state.isAuthenticated) {
      context.go('/login');
      return;
    }
    if (!skip &&
        _birthdayEdited &&
        ((_birthdayMonth == null) != (_birthdayDay == null))) {
      setState(
        () => _error = 'Choose both a month and day, or clear the date.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final events = skip
          ? {for (final key in CelebrationPreferences.eventKeys) key: false}
          : _events;
      await state.saveCelebrations(
        events,
        birthdayDateChanged: !skip && _birthdayEdited,
        birthdayMonth: _birthdayMonth,
        birthdayDay: _birthdayDay,
      );
      if (!mounted) return;
      if (widget.onboarding) {
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      } else {
        Navigator.of(context).pop();
      }
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save your choices. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Screen(
    title: widget.onboarding ? 'Welcome to Credify' : 'Celebration reminders',
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ActionButton(
          widget.onboarding ? 'Save and continue' : 'Save changes',
          busy: _saving,
          onPressed: _saving ? null : _save,
        ),
        if (widget.onboarding)
          TextButton(
            onPressed: _saving ? null : () => _save(skip: true),
            child: const Text('Skip celebrations for now'),
          ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          height: 190,
          decoration: BoxDecoration(
            color: context.tint,
            borderRadius: BorderRadius.circular(24),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/images/celebrations/birthday.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.celebration_rounded,
                size: 88,
                color: Brand.deep,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          widget.onboarding
              ? 'Make room for moments worth celebrating.'
              : 'Choose your celebrations.',
          style: context.text.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          'Choose the days you’d like Credify to remember with you. You can change these anytime.',
          style: context.text.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        for (final event in _eventDetails) _eventTile(event),
        if (_events['birthday'] == true) _birthdayPicker(context),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: context.colors.error)),
        ],
        const SizedBox(height: 12),
        Text(
          'The birthday date here is only for celebrations. It does not verify your identity.',
          style: context.text.bodySmall,
        ),
      ],
    ),
  );

  Widget _eventTile(_EventDetail event) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Panel(
      padding: EdgeInsets.zero,
      child: CheckboxListTile(
        key: Key('celebration_${event.key}'),
        contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        value: _events[event.key] ?? false,
        onChanged: _saving
            ? null
            : (value) => setState(() => _events[event.key] = value ?? false),
        secondary: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.asset(
            'assets/images/celebrations/${event.asset}.png',
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(event.icon, color: Brand.deep),
          ),
        ),
        title: Text(event.title),
        subtitle: Text(event.subtitle),
        controlAffinity: ListTileControlAffinity.trailing,
      ),
    ),
  );

  Widget _birthdayPicker(BuildContext context) {
    final maxDay = _birthdayMonth == null
        ? 31
        : DateTime(2000, _birthdayMonth! + 1, 0).day;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Panel(
        color: context.tint,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your birthday', style: context.text.titleMedium),
            const SizedBox(height: 4),
            const Text(
              'Add the month and day to show your birthday celebration card.',
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButton<int>(
                    key: const Key('birthday_month'),
                    isExpanded: true,
                    hint: const Text('Month'),
                    value: _birthdayMonth,
                    items: [
                      for (var month = 1; month <= 12; month++)
                        DropdownMenuItem(
                          value: month,
                          child: Text(_monthNames[month - 1]),
                        ),
                    ],
                    onChanged: (value) => setState(() {
                      _birthdayMonth = value;
                      if (_birthdayDay != null &&
                          _birthdayDay! > DateTime(2000, value! + 1, 0).day) {
                        _birthdayDay = null;
                      }
                      _birthdayEdited = true;
                    }),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButton<int>(
                    key: const Key('birthday_day'),
                    isExpanded: true,
                    hint: const Text('Day'),
                    value: _birthdayDay,
                    items: [
                      for (var day = 1; day <= maxDay; day++)
                        DropdownMenuItem(value: day, child: Text('$day')),
                    ],
                    onChanged: _birthdayMonth == null
                        ? null
                        : (value) => setState(() {
                            _birthdayDay = value;
                            _birthdayEdited = true;
                          }),
                  ),
                ),
              ],
            ),
            if (_birthdayMonth != null || _birthdayDay != null)
              TextButton(
                onPressed: () => setState(() {
                  _birthdayMonth = null;
                  _birthdayDay = null;
                  _birthdayEdited = true;
                }),
                child: const Text('Clear birthday date'),
              ),
          ],
        ),
      ),
    );
  }
}

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

class CelebrationGalleryScreen extends StatefulWidget {
  const CelebrationGalleryScreen({super.key});

  @override
  State<CelebrationGalleryScreen> createState() =>
      _CelebrationGalleryScreenState();
}

class _CelebrationGalleryScreenState extends State<CelebrationGalleryScreen> {
  int _page = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final state = AppScope.of(context);
      if (state.isAuthenticated) {
        try {
          await state.refreshUpcomingCelebrations();
        } catch (_) {
          // Keep already loaded cards available while offline.
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final selected = state.upcomingCelebrations;
    return Screen(
      title: 'Your celebrations',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Heading(
            'Good moments deserve a little joy.',
            subtitle: 'Here are the celebrations you chose to remember.',
          ),
          if (selected.isEmpty)
            EmptyState(
              icon: Icons.celebration_outlined,
              title: 'Your celebration cards will appear here.',
              description:
                  'Choose your occasions in settings. Your birthday card appears after your date of birth is added during account verification.',
              action: ActionButton(
                'Choose celebrations',
                onPressed: () => context.go('/celebrations'),
              ),
            )
          else ...[
            SizedBox(
              height: 430,
              child: PageView.builder(
                itemCount: selected.length,
                onPageChanged: (value) => setState(() => _page = value),
                itemBuilder: (context, index) {
                  final item = selected[index];
                  final event = _eventDetails.firstWhere(
                    (e) => e.key == item.event,
                  );
                  final dateLabel = item.date == null
                      ? 'Date pending confirmation'
                      : item.today
                      ? 'Today'
                      : 'Coming ${MaterialLocalizations.of(context).formatMediumDate(item.date!)}';
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Panel(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Expanded(
                            child: Image.asset(
                              'assets/images/celebrations/${event.asset}.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) =>
                                  Icon(event.icon, size: 96, color: Brand.deep),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            dateLabel,
                            style: context.text.labelLarge?.copyWith(
                              color: context.colors.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(event.title, style: context.text.headlineSmall),
                          const SizedBox(height: 8),
                          Text(
                            item.today
                                ? event.message
                                : item.date == null
                                ? 'We’ll show the date after the observance is confirmed.'
                                : 'A little joy is on the way. Your celebration card will be ready on this day.',
                            textAlign: TextAlign.center,
                            style: context.text.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Center(child: Text('${_page + 1} of ${selected.length}')),
            const SizedBox(height: 20),
            ActionButton(
              'Edit my celebrations',
              outline: true,
              onPressed: () => context.go('/celebrations'),
            ),
          ],
        ],
      ),
    );
  }
}

class _EventDetail {
  const _EventDetail(
    this.key,
    this.title,
    this.subtitle,
    this.icon,
    this.message, {
    String? asset,
  }) : asset = asset ?? key;
  final String key;
  final String title;
  final String subtitle;
  final IconData icon;
  final String message;
  final String asset;
}

const _eventDetails = [
  _EventDetail(
    'mothers_day',
    'Mother’s Day',
    'Celebrate the mothers in your life',
    Icons.favorite_outline,
    'To every mother and mother figure: your care makes everyday moments brighter.',
  ),
  _EventDetail(
    'fathers_day',
    'Father’s Day',
    'Celebrate the fathers in your life',
    Icons.favorite_outline,
    'To every father and father figure: thank you for the love and support you give.',
  ),
  _EventDetail(
    'workers_day',
    'Workers’ Day',
    'Celebrate effort and achievement',
    Icons.work_outline,
    'Here’s to the work you do and the goals you’re building toward.',
  ),
  _EventDetail(
    'christmas',
    'Christmas',
    'A festive season, if you celebrate it',
    Icons.star_outline,
    'Wishing you warmth and joy this Christmas season.',
  ),
  _EventDetail(
    'eid_al_adha',
    'Eid al-Adha',
    'A festive season, if you celebrate it',
    Icons.nights_stay_outlined,
    'Wishing you and your loved ones a peaceful Eid al-Adha.',
    asset: 'eid',
  ),
  _EventDetail(
    'new_year',
    'New Year',
    'Welcome the year ahead',
    Icons.auto_awesome_outlined,
    'A new year, fresh hope, and more moments to make your own.',
  ),
  _EventDetail(
    'birthday',
    'Birthday',
    'A day that’s yours',
    Icons.cake_outlined,
    'Happy birthday! We hope today brings you joy and a reason to celebrate.',
  ),
];
