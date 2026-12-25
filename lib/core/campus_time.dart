import 'package:intl/intl.dart';

/// Forecasts are generated in each campus's local time. These are the only
/// campus timezones used in the project and neither observes DST, so a fixed
/// offset is exact and avoids carrying a timezone database in the app.
///
/// "Campus wall time" values are represented as UTC-tagged DateTimes whose
/// fields (year/month/day/hour/minute) equal the campus clock reading. This
/// keeps them independent of the device timezone.
Duration campusUtcOffset(String? timezone) => switch (timezone) {
      'Asia/Tokyo' => const Duration(hours: 9),
      'Asia/Jakarta' => const Duration(hours: 7),
      _ => DateTime.now().timeZoneOffset,
    };

String campusTimezoneAbbr(String? timezone) => switch (timezone) {
      'Asia/Tokyo' => 'JST',
      'Asia/Jakarta' => 'WIB',
      _ => 'local',
    };

DateTime _asWallClock(DateTime value) =>
    DateTime.utc(value.year, value.month, value.day, value.hour, value.minute);

/// Current wall-clock date/time at the campus.
DateTime nowAtCampus(String? timezone) =>
    _asWallClock(DateTime.now().toUtc().add(campusUtcOffset(timezone)));

/// Build the UTC instant for a campus-local date and forecast slot (HH:MM).
/// The API stores prediction times as campus-local wall times and converts the
/// requested instant back into the campus timezone, so sending this UTC instant
/// lands exactly on the requested slot.
DateTime arrivalFromCampusSlot(
  DateTime campusDate,
  String slot,
  String? timezone,
) {
  final parts = slot.split(':');
  final wallAsUtc = DateTime.utc(
    campusDate.year,
    campusDate.month,
    campusDate.day,
    int.parse(parts[0]),
    int.parse(parts[1]),
  );
  return wallAsUtc.subtract(campusUtcOffset(timezone));
}

/// Campus clock reading for a UTC instant, again tagged as wall-clock fields.
DateTime campusLocalTime(DateTime instantUtc, String? timezone) =>
    _asWallClock(instantUtc.toUtc().add(campusUtcOffset(timezone)));

String formatCampusDate(DateTime campusDate) =>
    DateFormat('EEE, MMM d').format(campusDate);
