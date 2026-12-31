import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../screens/prompt_view_screen.dart';
import 'prompt_data_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static bool _initialized = false;
  static String? _pendingPayload;
  static List<Map<String, dynamic>>? _pendingPrompts;

  static const String _dailyChannelId = 'daily_prompt_channel';
  static const String _dailyChannelName = 'Daily Featured Prompt';
  static const String _reminderChannelId = 'trending_reminder_channel';
  static const String _reminderChannelName = 'Trending Reminders';

  /// Initializes local notifications and checks if app was launched from a notification.
  static Future<void> init(GlobalKey<NavigatorState> navigatorKey) async {
    _navigatorKey = navigatorKey;
    if (_initialized) return;

    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher_foreground');
    const initSettings = InitializationSettings(android: androidInit);

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        _handlePayload(response.payload);
      },
    );

    // Request Android 13+ notification permission non-blockingly
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    // Check cold-start launch from notification tap
    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp == true) {
      _pendingPayload = launchDetails?.notificationResponse?.payload;
    }

    _initialized = true;
    consumePendingNavigation();
    if (_pendingPrompts != null) {
      final list = _pendingPrompts!;
      _pendingPrompts = null;
      await resetAndSchedule(list);
    }
  }

  /// Processes any pending notification tap once Navigator is ready.
  static void consumePendingNavigation() {
    final payload = _pendingPayload;
    if (payload == null) return;
    if (_navigatorKey?.currentState == null) return;
    _pendingPayload = null;
    _handlePayload(payload);
  }

  static Future<void> _handlePayload(String? payload) async {
    if (payload == null || !payload.startsWith('prompt:')) return;
    final docId = payload.substring('prompt:'.length).trim();
    if (docId.isEmpty) return;

    final nav = _navigatorKey?.currentState;
    if (nav == null) {
      _pendingPayload = payload;
      return;
    }

    final list = PromptDataService.cachedPrompts ??
        await PromptDataService.fetchAllPrompts();
    Map<String, dynamic>? target;
    for (final item in list) {
      if (item['docId']?.toString() == docId) {
        target = item;
        break;
      }
    }
    if (target == null) return;

    final data = Map<String, dynamic>.from(target)..remove('docId');
    _navigatorKey?.currentState?.push(
      MaterialPageRoute(
        builder: (_) => PromptViewScreen(data: data, docId: docId),
      ),
    );
  }

  /// Resets existing schedule and schedules:
  /// 1. Up to 7 days of daily random prompt notifications (~7:00 PM local time).
  /// 2. Inactivity reminders (2 days & 5 days) if the user stops opening the app.
  static Future<void> resetAndSchedule(
    List<Map<String, dynamic>> prompts,
  ) async {
    if (prompts.isEmpty) return;
    if (!_initialized) {
      _pendingPrompts = prompts;
      return;
    }

    try {
      await _plugin.cancelAll();

      final now = DateTime.now();
      final rng = Random();
      final pool = List<Map<String, dynamic>>.from(prompts)..shuffle(rng);
      final daysCount = min(7, pool.length);

      const dailyDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          _dailyChannelId,
          _dailyChannelName,
          channelDescription: 'Daily random featured AI photo prompt',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      for (var i = 0; i < daysCount; i++) {
        final doc = pool[i];
        final docId = doc['docId']?.toString() ?? '';
        if (docId.isEmpty) continue;

        final category = (doc['category'] as String?)?.trim();
        final title = (doc['title'] as String?)?.trim();
        final notifTitle =
            (category != null && category.isNotEmpty)
                ? '✨ $category Prompt'
                : '✨ Today\'s Featured Prompt';
        final notifBody =
            (title != null && title.isNotEmpty && title != 'Untitled')
                ? '$title — Tap to try now!'
                : 'Tap to generate today\'s trending AI prompt!';

        // Random daytime hour (9 AM - 8 PM) & minute each day
        final randHour = 9 + rng.nextInt(12);
        final randMinute = rng.nextInt(60);
        var scheduledLocal = DateTime(
          now.year,
          now.month,
          now.day + i,
          randHour,
          randMinute,
        );
        if (!scheduledLocal.isAfter(now)) {
          scheduledLocal = DateTime(
            now.year,
            now.month,
            now.day + i + 1,
            randHour,
            randMinute,
          );
        }

        final tzTime = tz.TZDateTime.from(scheduledLocal, tz.UTC);
        await _plugin.zonedSchedule(
          101 + i,
          notifTitle,
          notifBody,
          tzTime,
          dailyDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          payload: 'prompt:$docId',
        );
      }

      // Inactivity reminders (reset on every app open, random daytime slot)
      const reminderDetails = NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannelId,
          _reminderChannelName,
          channelDescription: 'Reminders when new trending prompts are waiting',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

      final twoDaysLater = tz.TZDateTime.from(
        DateTime(now.year, now.month, now.day + 2, 9 + rng.nextInt(12), rng.nextInt(60)),
        tz.UTC,
      );
      await _plugin.zonedSchedule(
        201,
        '🔥 New trending prompts waiting!',
        'Fresh AI photo editing ideas are ready — tap to explore.',
        twoDaysLater,
        reminderDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'home',
      );

      final fiveDaysLater = tz.TZDateTime.from(
        DateTime(now.year, now.month, now.day + 5, 9 + rng.nextInt(12), rng.nextInt(60)),
        tz.UTC,
      );
      await _plugin.zonedSchedule(
        202,
        '✨ Trending prompts are waiting for you!',
        'Create stunning AI portraits in 1 tap — open Top Prompt.',
        fiveDaysLater,
        reminderDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: 'home',
      );
    } catch (_) {}
  }
}
