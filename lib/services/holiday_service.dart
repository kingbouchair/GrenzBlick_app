/// Feiertage für die Grenzregion: Aargau (CH) und Baden-Württemberg (DE).
class HolidayInfo {
  final DateTime date;
  final String? chName;
  final String? deName;

  const HolidayInfo({required this.date, this.chName, this.deName});
}

class HolidayService {
  static const List<String> _weekdays = [
    'Mo',
    'Di',
    'Mi',
    'Do',
    'Fr',
    'Sa',
    'So',
  ];

  static const List<String> monthShort = [
    'Jan',
    'Feb',
    'Mär',
    'Apr',
    'Mai',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Okt',
    'Nov',
    'Dez',
  ];

  static String weekdayShort(DateTime date) => _weekdays[date.weekday - 1];

  /// Österliches Datum (anonymer gregorianischer Algorithmus).
  static DateTime _easterSunday(int year) {
    final a = year % 19;
    final b = year ~/ 100;
    final c = year % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(year, month, day);
  }

  /// Alle Feiertage eines Jahres, nach Datum gruppiert.
  static List<HolidayInfo> forYear(int year) {
    final easter = _easterSunday(year);
    final map = <DateTime, Map<String, String>>{};

    void add(DateTime date, String country, String name) {
      final key = DateTime(date.year, date.month, date.day);
      map.putIfAbsent(key, () => {})[country] = name;
    }

    DateTime shift(DateTime base, int days) =>
        DateTime(base.year, base.month, base.day + days);

    // Schweiz – Kanton Aargau
    add(DateTime(year, 1, 1), 'CH', 'Neujahr');
    add(shift(easter, -2), 'CH', 'Karfreitag');
    add(shift(easter, 1), 'CH', 'Ostermontag');
    add(DateTime(year, 5, 1), 'CH', 'Tag der Arbeit');
    add(shift(easter, 39), 'CH', 'Auffahrt');
    add(shift(easter, 50), 'CH', 'Pfingstmontag');
    add(DateTime(year, 8, 1), 'CH', 'Bundesfeier');
    add(DateTime(year, 12, 25), 'CH', 'Weihnachten');
    add(DateTime(year, 12, 26), 'CH', 'Stephanstag');

    // Deutschland – Baden-Württemberg
    add(DateTime(year, 1, 1), 'DE', 'Neujahr');
    add(DateTime(year, 1, 6), 'DE', 'Heilige Drei Könige');
    add(shift(easter, -2), 'DE', 'Karfreitag');
    add(shift(easter, 1), 'DE', 'Ostermontag');
    add(DateTime(year, 5, 1), 'DE', 'Tag der Arbeit');
    add(shift(easter, 39), 'DE', 'Auffahrt');
    add(shift(easter, 50), 'DE', 'Pfingstmontag');
    add(shift(easter, 60), 'DE', 'Fronleichnam');
    add(DateTime(year, 10, 3), 'DE', 'Tag der Deutschen Einheit');
    add(DateTime(year, 11, 1), 'DE', 'Allerheiligen');
    add(DateTime(year, 12, 25), 'DE', 'Weihnachten');
    add(DateTime(year, 12, 26), 'DE', 'Zweiter Weihnachtstag');

    final dates = map.keys.toList()..sort();
    return dates
        .map((d) => HolidayInfo(date: d, chName: map[d]!['CH'], deName: map[d]!['DE']))
        .toList();
  }

  /// Die nächsten [count] Feiertage ab heute (inklusive heute).
  static List<HolidayInfo> upcoming(DateTime now, {int count = 8}) {
    final today = DateTime(now.year, now.month, now.day);
    final all = <HolidayInfo>[
      ...forYear(now.year),
      ...forYear(now.year + 1),
    ].where((h) => !h.date.isBefore(today)).toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return all.take(count).toList();
  }
}
