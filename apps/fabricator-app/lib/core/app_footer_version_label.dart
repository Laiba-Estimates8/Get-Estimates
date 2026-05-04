/// Profile footer release train: `Get Estimates V major.minor.dd.mm`.
///
/// Bump **[releaseMinor]** (1–9) each release you ship. When the next bump would
/// go past **9**, increment **[releaseMajor]** and set **releaseMinor** back to **1**.
///
/// **dd** / **mm** are the current calendar **day** and **month** (two digits each)
/// when the footer is built — they change with the date automatically.
class AppFooterVersionLabel {
  AppFooterVersionLabel._();

  /// Digit before `.` in the train (e.g. `1` in `V 1.3…`).
  static const int releaseMajor = 1;

  /// Digit after `.`, must stay in **1…9** per your versioning rule.
  static const int releaseMinor = 1;

  static String line(DateTime now) {
    assert(
      releaseMinor >= 1 && releaseMinor <= 9,
      'releaseMinor must be 1–9; then bump releaseMajor and reset to 1.',
    );
    final dd = now.day.toString().padLeft(2, '0');
    final mm = now.month.toString().padLeft(2, '0');
    return 'Get Estimates V $releaseMajor.$releaseMinor.$dd.$mm';
  }
}
