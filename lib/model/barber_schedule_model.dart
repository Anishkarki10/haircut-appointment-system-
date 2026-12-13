/// A barber's working schedule: weekly opening hours, recurring breaks and
/// blocked days off. Stored publicly in Firestore at `schedules/{barberId}` so
/// the customer booking screen can offer only times the shop is open.
///
/// Times are minutes after midnight in Nepal time (e.g. 9:30 = 570), which
/// keeps slot maths simple and avoids time-zone conversion.
class BarberScheduleModel {
  BarberScheduleModel({
    required this.barberId,
    Map<String, DayHours?>? weeklyHours,
    List<ScheduleBreak>? breaks,
    List<String>? daysOff,
  })  : weeklyHours = weeklyHours ?? defaultWeeklyHours(),
        breaks = breaks ?? [],
        daysOff = daysOff ?? [];

  final String barberId;

  /// Hours for each day key in [weekdayKeys]. `null` means closed that day.
  final Map<String, DayHours?> weeklyHours;

  /// Breaks that repeat every week on a given day.
  final List<ScheduleBreak> breaks;

  /// Blocked dates as 'yyyy-MM-dd' (Nepal date), sorted oldest first.
  final List<String> daysOff;

  /// Monday first, matching how the Hours screen lists the week.
  static const weekdayKeys = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const weekdayNames = {
    'mon': 'Monday',
    'tue': 'Tuesday',
    'wed': 'Wednesday',
    'thu': 'Thursday',
    'fri': 'Friday',
    'sat': 'Saturday',
    'sun': 'Sunday',
  };

  /// Starting point for a barber who has never saved hours:
  /// Mon–Fri 09:00–18:00, Sat 09:00–16:00, Sun closed.
  static Map<String, DayHours?> defaultWeeklyHours() => {
        for (final key in ['mon', 'tue', 'wed', 'thu', 'fri']) key: const DayHours(9 * 60, 18 * 60),
        'sat': const DayHours(9 * 60, 16 * 60),
        'sun': null,
      };

  /// Day key for a date (`DateTime.weekday` is 1 = Monday ... 7 = Sunday).
  static String keyForDate(DateTime date) => weekdayKeys[date.weekday - 1];

  /// 'yyyy-MM-dd' for a date, the format used in [daysOff].
  static String dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  bool isClosedOn(String dayKey) => weeklyHours[dayKey] == null;

  bool isDayOff(DateTime date) => daysOff.contains(dateKey(date));

  /// Opening hours on a specific date, or null if closed or blocked.
  DayHours? hoursOn(DateTime date) => isDayOff(date) ? null : weeklyHours[keyForDate(date)];

  List<ScheduleBreak> breaksOn(String dayKey) => [
        for (final b in breaks)
          if (b.day == dayKey) b,
      ];

  BarberScheduleModel copyWith({
    Map<String, DayHours?>? weeklyHours,
    List<ScheduleBreak>? breaks,
    List<String>? daysOff,
  }) {
    return BarberScheduleModel(
      barberId: barberId,
      weeklyHours: weeklyHours ?? Map.of(this.weeklyHours),
      breaks: breaks ?? List.of(this.breaks),
      daysOff: daysOff ?? List.of(this.daysOff),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'barberId': barberId,
      // Every day is written, closed days as null, so readers never guess.
      'weeklyHours': {
        for (final key in weekdayKeys) key: weeklyHours[key]?.toMap(),
      },
      'breaks': [for (final b in breaks) b.toMap()],
      'daysOff': (List.of(daysOff)..sort()),
    };
  }

  factory BarberScheduleModel.fromMap(String barberId, Map<String, dynamic> map) {
    final hours = map['weeklyHours'];
    return BarberScheduleModel(
      barberId: barberId,
      weeklyHours: hours is Map
          ? {for (final key in weekdayKeys) key: DayHours.fromMap(hours[key])}
          : null, // older or missing data falls back to the defaults
      breaks: [
        for (final b in (map['breaks'] as List? ?? const []))
          if (ScheduleBreak.fromMap(b) case final ScheduleBreak parsed) parsed,
      ],
      daysOff: [
        for (final d in (map['daysOff'] as List? ?? const []))
          if (d is String) d,
      ]..sort(),
    );
  }
}

/// Opening and closing time on one day, in minutes after midnight.
class DayHours {
  const DayHours(this.open, this.close);
  final int open;
  final int close;

  /// Must open before it closes and stay within one day.
  bool get isValid => open >= 0 && close <= 24 * 60 && open < close;

  Map<String, dynamic> toMap() => {'open': open, 'close': close};

  /// Returns null for missing or invalid data, which counts as closed.
  static DayHours? fromMap(dynamic map) {
    if (map is! Map) return null;
    final open = map['open'], close = map['close'];
    if (open is! int || close is! int) return null;
    final hours = DayHours(open, close);
    return hours.isValid ? hours : null;
  }

  @override
  bool operator ==(Object other) => other is DayHours && other.open == open && other.close == close;

  @override
  int get hashCode => Object.hash(open, close);
}

/// A break that repeats every week, e.g. lunch on Monday 12:00–12:30.
class ScheduleBreak {
  const ScheduleBreak(this.day, this.start, this.end);
  final String day; // one of BarberScheduleModel.weekdayKeys
  final int start; // minutes after midnight
  final int end;

  Map<String, dynamic> toMap() => {'day': day, 'start': start, 'end': end};

  static ScheduleBreak? fromMap(dynamic map) {
    if (map is! Map) return null;
    final day = map['day'], start = map['start'], end = map['end'];
    if (day is! String || start is! int || end is! int) return null;
    if (!BarberScheduleModel.weekdayKeys.contains(day) || start >= end) return null;
    return ScheduleBreak(day, start, end);
  }

  @override
  bool operator ==(Object other) =>
      other is ScheduleBreak && other.day == day && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(day, start, end);
}

/// "09:30" style label for minutes after midnight.
String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
