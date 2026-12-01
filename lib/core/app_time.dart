import 'package:intl/intl.dart';

/// Every clock the apps and the panel show is Indian Standard Time, on a
/// 12-hour clock.
///
/// The CRM runs in `Asia/Kolkata` (see the IST note in the panel's
/// `config/app.php`) and everyone using it is in India, so a stamp has to read
/// the same in the panel and on a handset — including a handset whose clock is
/// set to another zone. `.toLocal()` would not do that, so every server
/// instant goes through [ist] instead.
///
/// IST has no daylight saving and has not changed since 1945, so a fixed
/// +05:30 is exact and needs no timezone database on the device.
class AppTime {
  AppTime._();

  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  /// An instant from the server, as an IST wall clock. The result is a `DateTime`
  /// whose fields read as IST; only format it, never send it back.
  static DateTime ist(DateTime at) => at.toUtc().add(_istOffset);

  // The house formats. Named for what they label, not for their pattern, so
  // a change lands everywhere at once.
  static final DateFormat _clock = DateFormat('h:mm a');
  static final DateFormat _dayClock = DateFormat('d MMM, h:mm a');
  static final DateFormat _weekdayClock = DateFormat('EEE d MMM, h:mm a');
  static final DateFormat _stamp = DateFormat('d MMM y, h:mm a');
  static final DateFormat _day = DateFormat('d MMM');
  static final DateFormat _date = DateFormat('d MMM y');
  static final DateFormat _longDate = DateFormat('EEEE, d MMMM');
  static final DateFormat _wireDate = DateFormat('yyyy-MM-dd');

  /// `3:05 PM`
  static String clock(DateTime at) => _clock.format(ist(at));


  /// A wire clock — `HH:mm`, the shape the visit endpoints take in and hand
  /// back — as the 12-hour label the rest of the app shows. Null for anything
  /// that is not one, so a caller can fall back to its own dash.
  static String? clockLabel(String? wireClock) {
    final parts = (wireClock ?? '').split(':');
    if (parts.length < 2) return null;

    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;

    // The date is a carrier for the two fields that matter; only the clock
    // is ever read back out.
    return _clock.format(DateTime(2000, 1, 1, hour, minute));
  }

  /// `25 Nov, 3:05 PM`
  static String dayClock(DateTime at) => _dayClock.format(ist(at));

  /// `Wed 25 Nov, 3:05 PM`
  static String weekdayClock(DateTime at) => _weekdayClock.format(ist(at));

  /// `25 Nov 2026, 3:05 PM`
  static String stamp(DateTime at) => _stamp.format(ist(at));

  /// `25 Nov`
  static String day(DateTime at) => _day.format(ist(at));

  /// `25 Nov 2026`
  static String date(DateTime at) => _date.format(ist(at));

  /// `Wednesday, 25 November`
  static String longDate(DateTime at) => _longDate.format(ist(at));

  /// A date the user picked on this device, with no instant behind it — a
  /// filter bound, a visit date. The fields are already the ones they chose,
  /// so shifting them into IST would move the day.
  static String pickedDate(DateTime at) => _date.format(at);

  /// `Wed 25 Nov, 3:05 PM` for a time the user just picked here. Same reason
  /// as [pickedDate]: show back exactly what they set.
  static String pickedWeekdayClock(DateTime at) => _weekdayClock.format(at);

  /// `2026-11-25`, the query-string shape the API expects for a date filter.
  static String wireDate(DateTime at) => _wireDate.format(at);
}
