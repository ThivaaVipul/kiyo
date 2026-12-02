import 'package:flutter_test/flutter_test.dart';
import 'package:kiyo/core/reminder/local_reminder.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class FakePlatform implements ReminderPlatform {
  FakePlatform({this.allow = true});

  bool allow;
  bool failInit = false;
  int inits = 0;
  int asks = 0;
  int cancels = 0;
  final scheduled = <(tz.TZDateTime, String, String)>[];

  @override
  Future<tz.Location> init() async {
    inits++;
    if (failInit) throw Exception('no plugin');
    return tz.getLocation('Asia/Colombo');
  }

  @override
  Future<bool> requestPermission() async {
    asks++;
    return allow;
  }

  @override
  Future<void> scheduleDaily(tz.TZDateTime first, {required String title, required String body}) async =>
      scheduled.add((first, title, body));

  @override
  Future<void> cancel() async => cancels++;
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  group('nextReminder', () {
    late tz.Location colombo;
    setUp(() => colombo = tz.getLocation('Asia/Colombo'));

    tz.TZDateTime at(int year, int month, int day, int hour, [int minute = 0]) =>
        tz.TZDateTime(colombo, year, month, day, hour, minute);

    test('is later today while the time is ahead', () {
      expect(nextReminder(at(2026, 3, 2, 6), 7 * 60 + 30), at(2026, 3, 2, 7, 30));
    });

    test('is tomorrow once the time has come', () {
      expect(nextReminder(at(2026, 3, 2, 7, 30), 7 * 60 + 30), at(2026, 3, 3, 7, 30));
      expect(nextReminder(at(2026, 3, 2, 21), 7 * 60 + 30), at(2026, 3, 3, 7, 30));
    });

    test('rolls over the month and the year', () {
      expect(nextReminder(at(2026, 3, 31, 21), 20 * 60), at(2026, 4, 1, 20));
      expect(nextReminder(at(2026, 12, 31, 23, 59), 0), at(2027, 1, 1, 0));
    });

    test('keeps the local time across a change to summer time', () {
      final london = tz.getLocation('Europe/London');
      final first = nextReminder(tz.TZDateTime(london, 2026, 3, 28, 20), 7 * 60);
      expect([first.day, first.hour, first.minute], [29, 7, 0]);
      expect(first.timeZoneOffset, const Duration(hours: 1));
    });
  });

  group('reminderZone', () {
    List<DateTime> probesIn(String zone) {
      final location = tz.getLocation(zone);
      return [tz.TZDateTime(location, 2026), tz.TZDateTime(location, 2026, 7)];
    }

    test('finds the zone by name', () {
      expect(reminderZone('Asia/Colombo', probesIn('Asia/Colombo')).name, 'Asia/Colombo');
    });

    test('matches the offsets, summer time included, when the name is unknown', () {
      expect(reminderZone('Asia/Calcutta', probesIn('Asia/Colombo')).name, anyOf('Asia/Colombo', 'Asia/Kolkata'));
      final probes = probesIn('America/New_York');
      final zone = reminderZone('US/Eastern', probes);
      for (final probe in probes) {
        expect(zone.timeZone(probe.millisecondsSinceEpoch).offset, probe.timeZoneOffset);
      }
    });
  });

  group('LocalReminder', () {
    late FakePlatform platform;
    // 06:00 in Colombo.
    LocalReminder reminderFor(FakePlatform p) =>
        LocalReminder(platform: p, clock: () => DateTime.utc(2026, 3, 2, 0, 30));

    setUp(() => platform = FakePlatform());

    test('asks for the permission, then schedules the next one with the words', () async {
      final reminder = reminderFor(platform);

      expect(await reminder.schedule(7 * 60 + 30, title: 'Daily Sinhala', body: 'A few minutes?'), isTrue);

      expect(platform.asks, 1);
      final (first, title, body) = platform.scheduled.single;
      expect(first, tz.TZDateTime(tz.getLocation('Asia/Colombo'), 2026, 3, 2, 7, 30));
      expect((title, body), ('Daily Sinhala', 'A few minutes?'));
    });

    test('says no and clears the old one when the learner refuses', () async {
      platform.allow = false;

      expect(await reminderFor(platform).schedule(20 * 60, title: 't', body: 'b'), isFalse);

      expect(platform.scheduled, isEmpty);
      expect(platform.cancels, 1);
    });

    test('cancel clears it', () async {
      await reminderFor(platform).cancel();
      expect(platform.cancels, 1);
    });

    test('sets up the platform once, and again after a failure', () async {
      final reminder = reminderFor(platform);
      platform.failInit = true;
      await expectLater(reminder.cancel(), throwsException);

      platform.failInit = false;
      await reminder.schedule(60, title: 't', body: 'b');
      await reminder.schedule(120, title: 't', body: 'b');
      await reminder.cancel();

      expect(platform.inits, 2);
      expect(platform.scheduled, hasLength(2));
    });
  });
}
