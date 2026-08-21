class PakistanCalendar {
  PakistanCalendar._();

  // Fixed-date national/public holidays in Pakistan (Gregorian).
  static const Set<String> _fixedMonthDays = {
    '02-05', // Kashmir Day
    '03-23', // Pakistan Day
    '05-01', // Labour Day
    '08-14', // Independence Day
    '11-09', // Iqbal Day
    '12-25', // Quaid-e-Azam Day
  };

  // Islamic holidays move in the Gregorian calendar. Keep these dates
  // year-specific so a historical payroll month is not changed by a future
  // calendar update.
  static const Map<int, Set<String>> _yearSpecificPublicHolidays = {
    2026: {
      '08-15', // Extra Independence Day office holiday requested by HR
      '08-25', // Eid Milad-un-Nabi (12 Rabi ul Awwal 1448 AH)
      '08-26', // Additional office holiday requested by HR
      '12-26', // Day after Christmas (Christian employees)
    },
  };

  static bool isSunday(DateTime date) => date.weekday == DateTime.sunday;

  static bool isPakistanNationalHoliday(DateTime date) {
    final key =
        '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _fixedMonthDays.contains(key) ||
        (_yearSpecificPublicHolidays[date.year]?.contains(key) ?? false);
  }

  static String? publicHolidayName(DateTime date) {
    if (date.month == 8 && date.day == 14) return 'Independence Day';
    if (date.year == 2026 && date.month == 8 && date.day == 15) {
      return 'Independence Day public holiday';
    }
    if (date.year == 2026 && date.month == 8 && date.day == 25) {
      return 'Eid Milad-un-Nabi (12 Rabi ul Awwal)';
    }
    if (date.year == 2026 && date.month == 8 && date.day == 26) {
      return 'Additional office holiday';
    }
    if (date.year == 2026 && date.month == 12 && date.day == 26) {
      return 'Day after Christmas (Christian employees)';
    }
    return null;
  }

  static bool isOfficialOffDay(DateTime date) =>
      isSunday(date) || isPakistanNationalHoliday(date);
}
