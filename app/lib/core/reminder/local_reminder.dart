import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:kiyo/core/reminder/reminder.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// What [LocalReminder] needs from the phone, behind a seam so its logic runs in unit tests.
abstract interface class ReminderPlatform {
  /// Loads the time zones and the notifications plugin; the phone's time zone.
  Future<tz.Location> init();

  /// Asks for the notification permission where Android wants it (13 and later); true when notifications may show.
  Future<bool> requestPermission();

  /// Shows [title] and [body] at [first], then every day at that local time.
  Future<void> scheduleDaily(tz.TZDateTime first, {required String title, required String body});

  Future<void> cancel();
}

/// The daily reminder as a local notification. The plugin sets it again after a restart or an app update.
class LocalReminder implements Reminder {
  LocalReminder({ReminderPlatform? platform, DateTime Function()? clock})
    : _platform = platform ?? NotificationsPlatform(),
      _clock = clock ?? DateTime.now;

  final ReminderPlatform _platform;
  final DateTime Function() _clock;
  Future<tz.Location>? _zone;

  /// [title] also names the reminder in the phone's notification settings.
  @override
  Future<bool> schedule(int minutes, {required String title, required String body}) async {
    final zone = await _ready();
    if (!await _platform.requestPermission()) {
      // An older reminder would otherwise come back if the learner allowed notifications later.
      await _platform.cancel();
      return false;
    }
    final first = nextReminder(tz.TZDateTime.from(_clock(), zone), minutes);
    await _platform.scheduleDaily(first, title: title, body: body);
    return true;
  }

  @override
  Future<void> cancel() async {
    await _ready();
    await _platform.cancel();
  }

  Future<tz.Location> _ready() async {
    try {
      return await (_zone ??= _platform.init());
    } catch (_) {
      // Tried again on the next call rather than kept.
      _zone = null;
      rethrow;
    }
  }
}

/// The first reminder after [now] at [minutes] past midnight in [now]'s zone: today while that is ahead, else
/// tomorrow.
tz.TZDateTime nextReminder(tz.TZDateTime now, int minutes) {
  tz.TZDateTime on(int day) => tz.TZDateTime(now.location, now.year, now.month, day, minutes ~/ 60, minutes % 60);
  final today = on(now.day);
  return today.isAfter(now) ? today : on(now.day + 1);
}

/// The zone called [name]; when the trimmed database lacks it (an old alias), the first zone whose offsets match the
/// phone's at [probes], so the reminder keeps its local time through summer time.
tz.Location reminderZone(String? name, List<DateTime> probes) {
  final zones = tz.timeZoneDatabase.locations;
  if (zones[name] case final zone?) return zone;
  bool matches(tz.Location zone) =>
      probes.every((probe) => zone.timeZone(probe.millisecondsSinceEpoch).offset == probe.timeZoneOffset);
  return zones.values.firstWhere(matches, orElse: () => tz.UTC);
}

/// [ReminderPlatform] on flutter_local_notifications, with the zone from flutter_timezone.
class NotificationsPlatform implements ReminderPlatform {
  final _plugin = FlutterLocalNotificationsPlugin();

  static const _id = 1;

  @override
  Future<tz.Location> init() async {
    tzdata.initializeTimeZones();
    String? name;
    try {
      name = (await FlutterTimezone.getLocalTimezone()).identifier;
    } on Exception {
      // Matched by its offsets instead.
    }
    // The launcher icon's monochrome layer: white on clear, as the status bar wants.
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher_monochrome')),
    );
    final year = DateTime.now().year;
    return reminderZone(name, [DateTime(year), DateTime(year, 7)]);
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> scheduleDaily(tz.TZDateTime first, {required String title, required String body}) =>
      _plugin.zonedSchedule(
        id: _id,
        scheduledDate: first,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'reminder',
            title,
            // Renames the channel when the learner switches language.
            channelAction: AndroidNotificationChannelAction.update,
            category: AndroidNotificationCategory.reminder,
          ),
        ),
        // Inexact, so no exact-alarm permission; Android may shift it a little to save battery.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );

  @override
  Future<void> cancel() => _plugin.cancel(id: _id);
}
