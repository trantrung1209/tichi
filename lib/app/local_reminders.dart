/// Nhắc nhở bằng thông báo của điện thoại (flutter_local_notifications),
/// chạy trên cả Android và iPhone.
///
/// - Dùng lịch "không chính xác tuyệt đối" (inexactAllowWhileIdle) nên không
///   cần quyền báo thức chính xác; Android có thể trễ vài phút để tiết kiệm pin.
/// - Giờ nhắc tính theo giờ trên máy rồi đổi sang UTC. Việt Nam không đổi giờ
///   theo mùa nên giờ nhắc luôn đúng.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminders.dart';
import '../core/l10n.dart';

const int _reminderId = 1001;
const int _expenseReminderId = 1002;
const String savingsReminderPayload = 'savings_reminder';
const String expenseReminderPayload = 'expense_reminder';

/// Lần nhắc kế tiếp theo giờ trên máy, sau thời điểm [now].
///
/// [skipToday] (hằng ngày) hoặc [skipCurrentPeriod] (mọi mức): kỳ hiện tại đã
/// làm rồi nên không nhắc trong kỳ này. Kỳ = ngày, tuần (thứ Hai tới Chủ
/// nhật) hoặc tháng chứa [now].
DateTime nextReminderTime({
  required DateTime now,
  required ReminderRepeat repeat,
  required int hour,
  required int minute,
  int weekday = 7,
  int monthDay = 1,
  bool skipToday = false,
  bool skipCurrentPeriod = false,
}) {
  switch (repeat) {
    case ReminderRepeat.daily:
      var next = DateTime(now.year, now.month, now.day, hour, minute);
      if (skipToday || skipCurrentPeriod || !next.isAfter(now)) {
        next = DateTime(now.year, now.month, now.day + 1, hour, minute);
      }
      return next;
    case ReminderRepeat.weekly:
      final offset = (weekday - now.weekday) % 7;
      var next = DateTime(now.year, now.month, now.day + offset, hour, minute);
      if (!next.isAfter(now)) {
        next = DateTime(next.year, next.month, next.day + 7, hour, minute);
      }
      if (skipCurrentPeriod) {
        final weekEnd = DateTime(now.year, now.month, now.day + 8 - now.weekday);
        if (next.isBefore(weekEnd)) {
          next = DateTime(next.year, next.month, next.day + 7, hour, minute);
        }
      }
      return next;
    case ReminderRepeat.monthly:
      var next = DateTime(now.year, now.month, monthDay, hour, minute);
      if (!next.isAfter(now) || skipCurrentPeriod) {
        next = DateTime(now.year, now.month + 1, monthDay, hour, minute);
      }
      return next;
  }
}

/// [count] lần nhắc sắp tới, lần đầu là [nextReminderTime]. Dùng để đặt từng
/// thông báo một lần thay vì một thông báo lặp: thông báo lặp trên Android và
/// iOS luôn bắt đầu từ giờ khớp gần nhất, nên "bỏ qua hôm nay" bị mất.
List<DateTime> upcomingReminderTimes({
  required DateTime now,
  required ReminderRepeat repeat,
  required int hour,
  required int minute,
  int weekday = 7,
  int monthDay = 1,
  bool skipCurrentPeriod = false,
  required int count,
}) {
  final first = nextReminderTime(
      now: now,
      repeat: repeat,
      hour: hour,
      minute: minute,
      weekday: weekday,
      monthDay: monthDay,
      skipCurrentPeriod: skipCurrentPeriod);
  return [
    for (var i = 0; i < count; i++)
      switch (repeat) {
        ReminderRepeat.daily =>
          DateTime(first.year, first.month, first.day + i, hour, minute),
        ReminderRepeat.weekly =>
          DateTime(first.year, first.month, first.day + 7 * i, hour, minute),
        ReminderRepeat.monthly =>
          DateTime(first.year, first.month + i, monthDay, hour, minute),
      },
  ];
}

/// Mã thông báo: nhắc tiết kiệm 1010–1019, nhắc chi tiêu 1020–1029.
const int _savingsBase = 1010;
const int _expenseBase = 1020;
const int _slots = 7;

class LocalReminders implements Reminders {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  /// [onTap] được gọi với payload khi người dùng bấm vào thông báo lúc app
  /// đang mở.
  Future<void> init({void Function(String payload)? onTap}) async {
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher_foreground'),
      // iPhone: không xin quyền ngay khi mở app; chỉ xin khi người dùng bật
      // nhắc nhở (xem requestPermission).
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) onTap?.call(payload);
      },
    );
  }

  /// Payload của thông báo đã mở app, hoặc null nếu app mở bình thường.
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (!(details?.didNotificationLaunchApp ?? false)) return null;
    return details?.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      return await ios.requestPermissions(
              alert: true, badge: false, sound: true) ??
          false;
    }
    return true;
  }

  /// Xóa các thông báo trong một dải mã, gồm cả thông báo lặp của bản cũ.
  Future<void> _clear(int base, int legacyId) async {
    await _plugin.cancel(id: legacyId);
    for (var i = 0; i < _slots + 3; i++) {
      await _plugin.cancel(id: base + i);
    }
  }

  Future<void> _scheduleAll({
    required int base,
    required List<DateTime> times,
    required String title,
    required String body,
    required String payload,
    required AndroidNotificationDetails android,
  }) async {
    final now = DateTime.now();
    for (var i = 0; i < times.length; i++) {
      if (!times[i].isAfter(now)) continue;
      await _plugin.zonedSchedule(
        id: base + i,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(times[i], tz.UTC),
        notificationDetails: NotificationDetails(
          android: android,
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  @override
  Future<void> scheduleSavings({
    required ReminderRepeat repeat,
    required int hour,
    required int minute,
    int weekday = 7,
    int monthDay = 1,
    bool skipCurrentPeriod = false,
    required String title,
    required String body,
  }) async {
    await _clear(_savingsBase, _reminderId);
    await _scheduleAll(
      base: _savingsBase,
      times: upcomingReminderTimes(
          now: DateTime.now(),
          repeat: repeat,
          hour: hour,
          minute: minute,
          weekday: weekday,
          monthDay: monthDay,
          skipCurrentPeriod: skipCurrentPeriod,
          count: switch (repeat) {
            ReminderRepeat.daily => _slots,
            ReminderRepeat.weekly => 4,
            ReminderRepeat.monthly => 3,
          }),
      title: title,
      body: body,
      payload: savingsReminderPayload,
      android: AndroidNotificationDetails(
        'savings_reminder',
        tr('Nhắc tiết kiệm', 'Savings reminder'),
        channelDescription: tr('Nhắc tiết kiệm theo lịch bạn chọn',
            'Savings reminder on the schedule you choose'),
      ),
    );
  }

  @override
  Future<void> cancel() => _clear(_savingsBase, _reminderId);

  @override
  Future<void> scheduleExpenseCheck({
    required int hour,
    required int minute,
    required bool skipToday,
    required String title,
    required String body,
  }) async {
    await _clear(_expenseBase, _expenseReminderId);
    await _scheduleAll(
      base: _expenseBase,
      times: upcomingReminderTimes(
          now: DateTime.now(),
          repeat: ReminderRepeat.daily,
          hour: hour,
          minute: minute,
          skipCurrentPeriod: skipToday,
          count: _slots),
      title: title,
      body: body,
      payload: expenseReminderPayload,
      android: AndroidNotificationDetails(
        'expense_reminder',
        tr('Nhắc ghi chi tiêu', 'Expense reminder'),
        channelDescription: tr(
            'Nhắc lúc tối khi cả ngày chưa ghi khoản chi nào',
            'Evening reminder when no expense was logged today'),
      ),
    );
  }

  @override
  Future<void> cancelExpenseCheck() => _clear(_expenseBase, _expenseReminderId);
}
