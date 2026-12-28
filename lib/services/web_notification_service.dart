import 'notification_service.dart';

/// The web build doesn't send reminders: a browser tab can't wake itself up
/// at a set time, so every request is quietly ignored.
class WebNotificationService implements NotificationService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    Set<int>? weekdays,
  }) async {}

  @override
  Future<void> cancelReminder(int id) async {}

  @override
  Future<void> scheduleReminderAt({
    required int id,
    required String title,
    required String body,
    required DateTime at,
  }) async {}

  @override
  Future<void> cancelExactReminder(int id) async {}
}
