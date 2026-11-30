/// Recurrence schedules for repeating tasks.
enum RecurrenceRule {
  none('none'),
  daily('daily'),
  weekdays('weekdays'),
  weekly('weekly'),
  biweekly('biweekly'),
  monthly('monthly'),
  yearly('yearly');

  const RecurrenceRule(this.storageKey);

  final String storageKey;

  static RecurrenceRule fromKey(String? key) {
    return RecurrenceRule.values.firstWhere(
      (r) => r.storageKey == key,
      orElse: () => RecurrenceRule.none,
    );
  }

  String get label {
    switch (this) {
      case RecurrenceRule.none:
        return 'Never';
      case RecurrenceRule.daily:
        return 'Daily';
      case RecurrenceRule.weekdays:
        return 'Weekdays';
      case RecurrenceRule.weekly:
        return 'Weekly';
      case RecurrenceRule.biweekly:
        return 'Every 2 Weeks';
      case RecurrenceRule.monthly:
        return 'Monthly';
      case RecurrenceRule.yearly:
        return 'Yearly';
    }
  }

  String get shortLabel {
    switch (this) {
      case RecurrenceRule.none:
        return '';
      case RecurrenceRule.daily:
        return 'Daily';
      case RecurrenceRule.weekdays:
        return 'Weekdays';
      case RecurrenceRule.weekly:
        return 'Weekly';
      case RecurrenceRule.biweekly:
        return '2 Weeks';
      case RecurrenceRule.monthly:
        return 'Monthly';
      case RecurrenceRule.yearly:
        return 'Yearly';
    }
  }

  /// Computes the next occurrence date/time after completing a task.
  /// If [dueAt] was before today, advances from today while keeping time-of-day.
  DateTime? nextOccurrence(DateTime? dueAt, {DateTime? now}) {
    if (this == RecurrenceRule.none) return null;

    final clock = now ?? DateTime.now();
    final todayStart = DateTime(clock.year, clock.month, clock.day);

    final effectiveBase = dueAt == null
        ? todayStart
        : (dueAt.isBefore(todayStart)
              ? DateTime(
                  todayStart.year,
                  todayStart.month,
                  todayStart.day,
                  dueAt.hour,
                  dueAt.minute,
                )
              : dueAt);

    switch (this) {
      case RecurrenceRule.none:
        return null;
      case RecurrenceRule.daily:
        return DateTime(
          effectiveBase.year,
          effectiveBase.month,
          effectiveBase.day + 1,
          effectiveBase.hour,
          effectiveBase.minute,
        );
      case RecurrenceRule.weekdays:
        var candidate = DateTime(
          effectiveBase.year,
          effectiveBase.month,
          effectiveBase.day + 1,
          effectiveBase.hour,
          effectiveBase.minute,
        );
        while (candidate.weekday == DateTime.saturday ||
            candidate.weekday == DateTime.sunday) {
          candidate = DateTime(
            candidate.year,
            candidate.month,
            candidate.day + 1,
            candidate.hour,
            candidate.minute,
          );
        }
        return candidate;
      case RecurrenceRule.weekly:
        return DateTime(
          effectiveBase.year,
          effectiveBase.month,
          effectiveBase.day + 7,
          effectiveBase.hour,
          effectiveBase.minute,
        );
      case RecurrenceRule.biweekly:
        return DateTime(
          effectiveBase.year,
          effectiveBase.month,
          effectiveBase.day + 14,
          effectiveBase.hour,
          effectiveBase.minute,
        );
      case RecurrenceRule.monthly:
        return _addMonthsClamped(effectiveBase, 1);
      case RecurrenceRule.yearly:
        return _addYearsClamped(effectiveBase, 1);
    }
  }

  static DateTime _addMonthsClamped(DateTime date, int monthsToAdd) {
    final totalMonths = date.year * 12 + (date.month - 1) + monthsToAdd;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final targetDay = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;
    return DateTime(
      targetYear,
      targetMonth,
      targetDay,
      date.hour,
      date.minute,
    );
  }

  static DateTime _addYearsClamped(DateTime date, int yearsToAdd) {
    final targetYear = date.year + yearsToAdd;
    final lastDayOfMonth = DateTime(targetYear, date.month + 1, 0).day;
    final targetDay = date.day > lastDayOfMonth ? lastDayOfMonth : date.day;
    return DateTime(
      targetYear,
      date.month,
      targetDay,
      date.hour,
      date.minute,
    );
  }
}
