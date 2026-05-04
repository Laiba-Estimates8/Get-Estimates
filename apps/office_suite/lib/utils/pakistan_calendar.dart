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

  static bool isSunday(DateTime date) => date.weekday == DateTime.sunday;

  static bool isPakistanNationalHoliday(DateTime date) {
    final key =
        '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _fixedMonthDays.contains(key);
  }

  static bool isOfficialOffDay(DateTime date) =>
      isSunday(date) || isPakistanNationalHoliday(date);
}
