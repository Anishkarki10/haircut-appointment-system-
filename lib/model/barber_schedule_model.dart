// Used by Barber and customer · Hours and Booking Time.
// Describes working hours, closures and salon staff used to calculate availability.
/// A salon's working schedule: weekly opening hours, recurring breaks,
/// blocked days off, and how many barbers (chairs) work each day — that many
/// customers can book the same 30-minute slot. Stored publicly in Firestore at `schedules/{barberId}` so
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
    this.teamSize = 1,
    Map<String, int>? dayBarbers,
    List<StaffChange>? staffChanges,
    List<SalonBarber>? barbers,
  })  : weeklyHours = weeklyHours ?? defaultWeeklyHours(),
        breaks = breaks ?? [],
        daysOff = daysOff ?? [],
        dayBarbers = dayBarbers ?? {},
        staffChanges = staffChanges ?? [],
        barbers = barbers ?? [];

  final String barberId;

  /// Hours for each day key in [weekdayKeys]. `null` means closed that day.
  final Map<String, DayHours?> weeklyHours;

  /// Breaks that repeat every week on a given day.
  final List<ScheduleBreak> breaks;

  /// Blocked dates as 'yyyy-MM-dd' (Nepal date), sorted oldest first.
  final List<String> daysOff;

  /// Barbers on a normal day ([minTeam]–[maxTeam]). Older schedules without
  /// this field count as 1, so they keep one booking per slot.
  final int teamSize;

  /// A different number of barbers on some weekdays, e.g. {'sat': 2}.
  /// Weekdays not listed use [teamSize].
  final Map<String, int> dayBarbers;

  /// Fewer barbers on specific dates (holiday, sick, training), oldest first.
  final List<StaffChange> staffChanges;

  /// Named barbers, each on their own chair, ordered by chair. When the salon
  /// has named barbers they decide who works each day, and [teamSize],
  /// [dayBarbers] and [staffChanges] are no longer used.
  final List<SalonBarber> barbers;

  bool get hasNamedBarbers => barbers.isNotEmpty;

  static const minTeam = 1;
  static const maxTeam = 10;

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

  /// How many customers can book the same slot on [date]: 0 when the salon
  /// is closed or the day is blocked, otherwise any staff change for that
  /// date, else the weekday's number, else [teamSize].
  int barbersOn(DateTime date) => chairsOn(date).length;

  /// The chairs customers can book on [date], lowest first. Named barbers
  /// work unless it is one of their days off; otherwise chairs 0 to
  /// [_countOn] - 1 work.
  List<int> chairsOn(DateTime date) {
    if (hoursOn(date) == null) return [];
    if (!hasNamedBarbers) return [for (var i = 0; i < _countOn(date); i++) i];
    return [
      for (final b in barbers)
        if (b.worksOn(date)) b.chair,
    ];
  }

  /// The named barber on [chair], or null.
  SalonBarber? barberOnChair(int chair) {
    for (final b in barbers) {
      if (b.chair == chair) return b;
    }
    return null;
  }

  /// The lowest chair no named barber uses yet, or null when all are taken.
  int? get freeChair {
    for (var chair = 0; chair < maxTeam; chair++) {
      if (barberOnChair(chair) == null) return chair;
    }
    return null;
  }

  int _countOn(DateTime date) {
    final key = dateKey(date);
    for (final change in staffChanges) {
      if (change.date == key) return change.barbers;
    }
    return dayBarbers[keyForDate(date)] ?? teamSize;
  }

  /// Barbers on a weekday when no date-specific change applies.
  int barbersOnWeekday(String dayKey) => hasNamedBarbers
      ? barbers.where((b) => !b.offDays.contains(dayKey)).length
      : dayBarbers[dayKey] ?? teamSize;

  List<ScheduleBreak> breaksOn(String dayKey) => [
        for (final b in breaks)
          if (b.day == dayKey) b,
      ];

  BarberScheduleModel copyWith({
    Map<String, DayHours?>? weeklyHours,
    List<ScheduleBreak>? breaks,
    List<String>? daysOff,
    int? teamSize,
    Map<String, int>? dayBarbers,
    List<StaffChange>? staffChanges,
    List<SalonBarber>? barbers,
  }) {
    return BarberScheduleModel(
      barberId: barberId,
      weeklyHours: weeklyHours ?? Map.of(this.weeklyHours),
      breaks: breaks ?? List.of(this.breaks),
      daysOff: daysOff ?? List.of(this.daysOff),
      teamSize: teamSize ?? this.teamSize,
      dayBarbers: dayBarbers ?? Map.of(this.dayBarbers),
      staffChanges: staffChanges ?? List.of(this.staffChanges),
      barbers: barbers ?? List.of(this.barbers),
    );
  }

  // One canonical list of blocked half-hour slots per weekday. A partial
  // break blocks the whole slot it touches, just like customer booking maths.
  Map<String, List<int>> blockedBlocksByDay() {
    final result = {for (final key in weekdayKeys) key: <int>{}};
    if (breaks.length > 35) throw StateError('Maximum 35 recurring breaks');
    for (final b in breaks) {
      if (!result.containsKey(b.day) || b.start < 0 || b.end > 1440 ||
          b.start >= b.end) {
        throw StateError('Invalid recurring break');
      }
      for (int block = b.start ~/ 30; block * 30 < b.end; block++) {
        result[b.day]!.add(block);
      }
    }
    return {for (final key in weekdayKeys) key: result[key]!.toList()..sort()};
  }

  // Reject legacy, malformed or inconsistent schedule snapshots in the
  // customer flow. The barber can load an old schedule and save it again.
  bool hasCurrentBookingBlocks(Map<String, dynamic> data) {
    final stored = data['blockedBlocks'];
    final rawBreaks = data['breaks'];
    if (stored is! Map || stored.length != weekdayKeys.length ||
        rawBreaks is! List || rawBreaks.length != breaks.length) return false;
    try {
      final expected = blockedBlocksByDay();
      for (final key in weekdayKeys) {
        final list = stored[key];
        final wanted = expected[key]!;
        if (list is! List || list.length != wanted.length ||
            list.any((value) => value is! int) ||
            list.toSet().length != list.length ||
            !wanted.every(list.contains)) return false;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'barberId': barberId,
      // Every day is written, closed days as null, so readers never guess.
      'weeklyHours': {
        for (final key in weekdayKeys) key: weeklyHours[key]?.toMap(),
      },
      'breaks': [for (final b in breaks) b.toMap()],
      'blockedBlocks': blockedBlocksByDay(),
      'daysOff': (List.of(daysOff)..sort()),
      'teamSize': teamSize,
      'dayBarbers': {
        for (final e in dayBarbers.entries)
          if (weekdayKeys.contains(e.key)) e.key: e.value,
      },
      // Keyed by date (not a list) so firestore.rules can look up one date
      // directly; rules cannot search inside a list.
      'staffChanges': {
        for (final c in staffChanges) c.date: c.toMap()..remove('date'),
      },
      // Left out when there are none; firestore.rules then skips the checks.
      if (barbers.isNotEmpty) 'staff': SalonBarber.toStaffMap(barbers),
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
      teamSize: _readTeam(map['teamSize']) ?? 1,
      dayBarbers: {
        if (map['dayBarbers'] case final Map days)
          for (final key in weekdayKeys)
            if (_readTeam(days[key]) case final int n) key: n,
      },
      staffChanges: [
        if (map['staffChanges'] case final Map changes)
          for (final e in changes.entries)
            if (e.value is Map)
              if (StaffChange.fromMap({...e.value as Map, 'date': e.key}) case final StaffChange parsed) parsed,
      ]..sort((a, b) => a.date.compareTo(b.date)),
      barbers: SalonBarber.readStaff(map['staff']),
    );
  }

  // A barber count in range, or null for missing or bad data.
  static int? _readTeam(dynamic value) =>
      value is int && value >= minTeam && value <= maxTeam ? value : null;
}

/// One named barber in the salon. Each barber has their own chair (0-9), so
/// the salon can take one booking per working barber in each time slot.
class SalonBarber {
  const SalonBarber({required this.chair, required this.name, this.offDays = const [], this.offDates = const []});

  final int chair; // never reused while the barber is listed
  final String name;
  final List<String> offDays; // weekday keys, e.g. ['sun']
  final List<String> offDates; // 'yyyy-MM-dd', e.g. a holiday

  static const maxName = 40;
  static const maxOffDates = 30;

  bool worksOn(DateTime date) =>
      !offDays.contains(BarberScheduleModel.keyForDate(date)) &&
      !offDates.contains(BarberScheduleModel.dateKey(date));

  SalonBarber copyWith({String? name, List<String>? offDays, List<String>? offDates}) => SalonBarber(
        chair: chair,
        name: name ?? this.name,
        offDays: offDays ?? this.offDays,
        offDates: offDates ?? this.offDates,
      );

  /// Saved as three maps keyed by chair, with text values, so
  /// firestore.rules can check all barbers with one pattern each:
  /// {names: {'0': 'Ram'}, offDays: {'0': 'sat,sun'}, offDates: {'0': '2026-12-25'}}.
  static Map<String, dynamic> toStaffMap(List<SalonBarber> barbers) => {
        'names': {for (final b in barbers) '${b.chair}': b.name},
        'offDays': {
          for (final b in barbers)
            '${b.chair}': BarberScheduleModel.weekdayKeys.where(b.offDays.contains).join(','),
        },
        'offDates': {for (final b in barbers) '${b.chair}': (List.of(b.offDates)..sort()).join(',')},
      };

  /// Barbers from the saved maps, ordered by chair. Bad entries are skipped.
  static List<SalonBarber> readStaff(dynamic staff) {
    if (staff is! Map) return [];
    final names = staff['names'], offDays = staff['offDays'], offDates = staff['offDates'];
    if (names is! Map) return [];
    final result = <SalonBarber>[];
    for (final e in names.entries) {
      final chair = int.tryParse('${e.key}');
      final name = e.value;
      if (chair == null || chair < 0 || chair >= BarberScheduleModel.maxTeam) continue;
      if (name is! String || name.trim().isEmpty) continue;
      final days = offDays is Map ? offDays[e.key] : null;
      final dates = offDates is Map ? offDates[e.key] : null;
      result.add(SalonBarber(
        chair: chair,
        name: name,
        offDays: [
          if (days is String)
            for (final d in days.split(','))
              if (BarberScheduleModel.weekdayKeys.contains(d)) d,
        ],
        offDates: [
          if (dates is String)
            for (final d in dates.split(','))
              if (DateTime.tryParse(d) != null) d,
        ],
      ));
    }
    result.sort((a, b) => a.chair.compareTo(b.chair));
    return result;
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

/// Fewer barbers on one date, e.g. 2 of 4 on 18 June because of a holiday.
/// [barbers] can be 0, which closes the salon that day.
class StaffChange {
  const StaffChange(this.date, this.barbers, {this.reason = ''});
  final String date; // 'yyyy-MM-dd', Nepal date
  final int barbers;
  final String reason; // optional: 'Holiday', 'Sick', 'Training' or free text

  Map<String, dynamic> toMap() => {'date': date, 'barbers': barbers, 'reason': reason};

  static StaffChange? fromMap(dynamic map) {
    if (map is! Map) return null;
    final date = map['date'], barbers = map['barbers'], reason = map['reason'];
    if (date is! String || DateTime.tryParse(date) == null) return null;
    if (barbers is! int || barbers < 0 || barbers > BarberScheduleModel.maxTeam) return null;
    return StaffChange(date, barbers, reason: reason is String ? reason : '');
  }

  @override
  bool operator ==(Object other) =>
      other is StaffChange && other.date == date && other.barbers == barbers && other.reason == reason;

  @override
  int get hashCode => Object.hash(date, barbers, reason);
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
