class CelebrationPreferences {
  const CelebrationPreferences({
    required this.events,
    required this.onboardingCompleted,
    this.birthdayMonth,
    this.birthdayDay,
    this.birthdaySource,
  });

  static const eventKeys = [
    'mothers_day',
    'fathers_day',
    'workers_day',
    'christmas',
    'eid_al_adha',
    'new_year',
    'birthday',
  ];

  static const defaults = {
    'mothers_day': true,
    'fathers_day': true,
    'workers_day': true,
    'christmas': false,
    'eid_al_adha': false,
    'new_year': true,
    'birthday': true,
  };

  final Map<String, bool> events;
  final bool onboardingCompleted;
  final int? birthdayMonth;
  final int? birthdayDay;
  final String? birthdaySource;

  factory CelebrationPreferences.fromJson(Map<String, dynamic> json) {
    final raw = json['events'];
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid celebration preferences.');
    }
    final events = <String, bool>{};
    for (final key in eventKeys) {
      if (raw[key] is! bool) {
        throw const FormatException('Invalid celebration event.');
      }
      events[key] = raw[key] as bool;
    }
    if (json['onboarding_completed'] is! bool) {
      throw const FormatException('Invalid celebration setup state.');
    }
    return CelebrationPreferences(
      events: Map.unmodifiable(events),
      onboardingCompleted: json['onboarding_completed'] as bool,
      birthdayMonth: json['birthday_month'] as int?,
      birthdayDay: json['birthday_day'] as int?,
      birthdaySource: json['birthday_source'] as String?,
    );
  }
}

class UpcomingCelebration {
  const UpcomingCelebration({
    required this.event,
    required this.date,
    required this.dateStatus,
    required this.today,
  });

  final String event;
  final DateTime? date;
  final String dateStatus;
  final bool today;

  factory UpcomingCelebration.fromJson(Map<String, dynamic> json) {
    final event = json['event'];
    final date = json['date'];
    final status = json['date_status'];
    final today = json['today'];
    if (event is! String ||
        !CelebrationPreferences.eventKeys.contains(event) ||
        (date != null && date is! String) ||
        status is! String ||
        today is! bool) {
      throw const FormatException('Invalid upcoming celebration.');
    }
    return UpcomingCelebration(
      event: event,
      date: date == null ? null : DateTime.parse(date),
      dateStatus: status,
      today: today,
    );
  }
}
