import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/prenatal_checkup.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // 通知IDの名前空間を分離
  static const int MEAL_REMINDER_BASE = 1; // 食事リマインダー: 1-99
  static const int CHECKUP_REMINDER_BASE = 100000; // 健診予定リマインダー: 100000以上

  // リマインダー設定のキー
  static const String _prefsKey = 'reminder_settings';

  // リマインダー設定モデル
  static const Map<String, int> _defaultReminders = {
    'breakfast': 8,   // 朝食: 8時
    'lunch': 12,      // 昼食: 12時
    'dinner': 19,     // 夕食: 19時
    'snack': 15,      // おやつ: 15時
  };

  // 初期化
  Future<void> initialize() async {
    if (_isInitialized) return;

    // タイムゾーンの初期化
    tz.initializeTimeZones();
    
    // デバイスの現在のタイムゾーンを自動検出して設定
    try {
      final now = DateTime.now();
      final timeZoneOffset = now.timeZoneOffset;
      final offsetHours = timeZoneOffset.inHours;
      final timeZoneName = now.timeZoneName;
      
      if (kDebugMode) {
        debugPrint('タイムゾーン初期化: offsetHours=$offsetHours, timeZoneName=$timeZoneName');
      }
      
      // システムのタイムゾーン名から直接取得を試みる
      String? locationName = _getLocationFromSystemInfo(timeZoneName, offsetHours);
      
      // システム情報から取得できなかった場合は、オフセットから推定
      final finalLocationName = locationName ?? _getLocationFromOffset(offsetHours);
      
      if (kDebugMode) {
        debugPrint('設定するタイムゾーン: $finalLocationName');
      }
      
      try {
        final location = tz.getLocation(finalLocationName);
        tz.setLocalLocation(location);
        
        if (kDebugMode) {
          final testTime = tz.TZDateTime.now(tz.local);
          debugPrint('タイムゾーン設定完了: ${testTime.timeZoneName}, offset: ${testTime.timeZoneOffset}');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('タイムゾーン設定エラー: $e, フォールバック: UTC');
        }
        // タイムゾーンが見つからない場合はUTCを使用
        final location = tz.getLocation('UTC');
        tz.setLocalLocation(location);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('タイムゾーン初期化エラー: $e, フォールバック: UTC');
      }
      // エラーが発生した場合はUTCを使用
      final location = tz.getLocation('UTC');
      tz.setLocalLocation(location);
    }

    // Android初期化設定
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    // iOS初期化設定
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    // Android用の通知チャンネルを作成
    await _createNotificationChannel();

    _isInitialized = true;

    // 保存されているリマインダー設定を読み込んでスケジュール
    await _scheduleReminders();
  }

  // システム情報からタイムゾーン名を取得
  String? _getLocationFromSystemInfo(String timeZoneName, int offsetHours) {
    // タイムゾーン名のマッピング（大文字小文字を区別しない）
    final nameUpper = timeZoneName.toUpperCase();
    
    // 主要なタイムゾーン名のマッピング
    final timeZoneMap = {
      'JST': 'Asia/Tokyo',
      'JDT': 'Asia/Tokyo',
      'HST': 'Pacific/Honolulu',
      'HDT': 'Pacific/Honolulu',
      'PST': 'America/Los_Angeles',
      'PDT': 'America/Los_Angeles',
      'EST': 'America/New_York',
      'EDT': 'America/New_York',
      'CST': 'America/Chicago',
      'CDT': 'America/Chicago',
      'MST': 'America/Denver',
      'MDT': 'America/Denver',
      'GMT': 'Europe/London',
      'BST': 'Europe/London',
      'CET': 'Europe/Paris',
      'CEST': 'Europe/Paris',
      'UTC': 'UTC',
    };
    
    // タイムゾーン名から直接取得
    if (timeZoneMap.containsKey(nameUpper)) {
      return timeZoneMap[nameUpper];
    }
    
    // タイムゾーン名に部分一致するものを探す
    for (final entry in timeZoneMap.entries) {
      if (nameUpper.contains(entry.key)) {
        return entry.value;
      }
    }
    
    return null;
  }
  
  // オフセットからタイムゾーンを推定
  String _getLocationFromOffset(int offsetHours) {
    // オフセットから主要なタイムゾーンを推定
    switch (offsetHours) {
      case 9:
        return 'Asia/Tokyo'; // JST
      case 8:
        return 'Asia/Shanghai'; // CST
      case 1:
        return 'Europe/Paris'; // CET
      case 0:
        return 'Europe/London'; // GMT/BST
      case -5:
        return 'America/New_York'; // EST/EDT
      case -6:
        return 'America/Chicago'; // CST/CDT
      case -7:
        return 'America/Denver'; // MST/MDT
      case -8:
        return 'America/Los_Angeles'; // PST/PDT
      case -10:
        return 'Pacific/Honolulu'; // HST
      default:
        // オフセットが8-9時間の場合は日本時間として扱う
        if (offsetHours >= 8 && offsetHours <= 9) {
          return 'Asia/Tokyo';
        } else if (offsetHours == -10) {
          return 'Pacific/Honolulu';
        } else {
          // その他の場合はUTCを使用
          if (kDebugMode) {
            debugPrint('警告: 未知のオフセット $offsetHours のためUTCを使用します');
          }
          return 'UTC';
        }
    }
  }

  // 通知チャンネルを作成（Android用）
  Future<void> _createNotificationChannel() async {
    // 食事リマインダー用チャンネル
    const mealChannel = AndroidNotificationChannel(
      'meal_reminders',
      '食事リマインダー',
      description: '食事記録のリマインダー通知',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    // 健診予定リマインダー用チャンネル
    const checkupChannel = AndroidNotificationChannel(
      'checkup_reminders',
      '健診予定リマインダー',
      description: '妊婦健診の予定リマインダー通知',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImplementation?.createNotificationChannel(mealChannel);
    await androidImplementation?.createNotificationChannel(checkupChannel);
  }

  // 通知がタップされたときの処理
  void _onNotificationTapped(NotificationResponse response) {
    // 必要に応じてアプリ内の特定の画面に遷移する処理を追加
  }

  // リマインダー設定を取得
  Future<Map<String, bool>> getReminderSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final settingsJson = prefs.getString(_prefsKey);
    
    if (settingsJson != null) {
      final settings = jsonDecode(settingsJson) as Map<String, dynamic>;
      return {
        'breakfast': settings['breakfast'] ?? true,
        'lunch': settings['lunch'] ?? true,
        'dinner': settings['dinner'] ?? true,
        'snack': settings['snack'] ?? false,
      };
    }
    
    return {
      'breakfast': true,
      'lunch': true,
      'dinner': true,
      'snack': false,
    };
  }

  // リマインダー設定を保存
  Future<void> saveReminderSettings(Map<String, bool> settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(settings));
    
    // 設定を保存したら、リマインダーを再スケジュール
    await _scheduleReminders();
  }

  // リマインダーの時刻を取得（時刻と分を別々に）
  Future<Map<String, Map<String, int>>> getReminderTimes() async {
    final prefs = await SharedPreferences.getInstance();
    final timesJson = prefs.getString('${_prefsKey}_times');
    
    if (timesJson != null) {
      final times = jsonDecode(timesJson) as Map<String, dynamic>;
      return {
        'breakfast': {
          'hour': times['breakfast_hour'] ?? times['breakfast'] ?? _defaultReminders['breakfast']!,
          'minute': times['breakfast_minute'] ?? 0,
        },
        'lunch': {
          'hour': times['lunch_hour'] ?? times['lunch'] ?? _defaultReminders['lunch']!,
          'minute': times['lunch_minute'] ?? 0,
        },
        'dinner': {
          'hour': times['dinner_hour'] ?? times['dinner'] ?? _defaultReminders['dinner']!,
          'minute': times['dinner_minute'] ?? 0,
        },
        'snack': {
          'hour': times['snack_hour'] ?? times['snack'] ?? _defaultReminders['snack']!,
          'minute': times['snack_minute'] ?? 0,
        },
      };
    }
    
    return {
      'breakfast': {'hour': _defaultReminders['breakfast']!, 'minute': 0},
      'lunch': {'hour': _defaultReminders['lunch']!, 'minute': 0},
      'dinner': {'hour': _defaultReminders['dinner']!, 'minute': 0},
      'snack': {'hour': _defaultReminders['snack']!, 'minute': 0},
    };
  }

  // リマインダーの時刻を保存（時刻と分を別々に）
  Future<void> saveReminderTimes(Map<String, Map<String, int>> times) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> timesToSave = {};
    
    for (final entry in times.entries) {
      timesToSave['${entry.key}_hour'] = entry.value['hour'] ?? 0;
      timesToSave['${entry.key}_minute'] = entry.value['minute'] ?? 0;
    }
    
    await prefs.setString('${_prefsKey}_times', jsonEncode(timesToSave));
    
    // 時刻を保存したら、リマインダーを再スケジュール
    await _scheduleReminders();
  }

  // リマインダーをスケジュール
  Future<void> _scheduleReminders() async {
    if (!_isInitialized) return;

    // 既存の通知をすべてキャンセル
    await _notifications.cancelAll();

    final settings = await getReminderSettings();
    final times = await getReminderTimes();

    // 各食事のリマインダーをスケジュール
    if (settings['breakfast'] == true) {
      await _scheduleDailyReminder(
        id: 1,
        title: '朝食の時間です',
        body: '今日の朝食を記録しましょう',
        hour: times['breakfast']!['hour']!,
        minute: times['breakfast']!['minute']!,
      );
    }

    if (settings['lunch'] == true) {
      await _scheduleDailyReminder(
        id: 2,
        title: '昼食の時間です',
        body: '今日の昼食を記録しましょう',
        hour: times['lunch']!['hour']!,
        minute: times['lunch']!['minute']!,
      );
    }

    if (settings['dinner'] == true) {
      await _scheduleDailyReminder(
        id: 3,
        title: '夕食の時間です',
        body: '今日の夕食を記録しましょう',
        hour: times['dinner']!['hour']!,
        minute: times['dinner']!['minute']!,
      );
    }

    if (settings['snack'] == true) {
      await _scheduleDailyReminder(
        id: 4,
        title: 'おやつの時間です',
        body: '今日のおやつを記録しましょう',
        hour: times['snack']!['hour']!,
        minute: times['snack']!['minute']!,
      );
    }
  }

  // 毎日のリマインダーをスケジュール
  Future<void> _scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    // デバッグログ
    if (kDebugMode) {
      debugPrint('リマインダースケジュール: id=$id, hour=$hour, minute=$minute');
    }
    
    final now = tz.TZDateTime.now(tz.local);
    if (kDebugMode) {
      debugPrint('現在時刻（ローカル）: $now');
    }
    
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (kDebugMode) {
      debugPrint('スケジュール予定時刻（初期）: $scheduledDate');
    }

    // 今日の時刻が既に過ぎている場合は、明日に設定
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
      if (kDebugMode) {
        debugPrint('過去の時刻のため明日に変更: $scheduledDate');
      }
    }

    const androidDetails = AndroidNotificationDetails(
      'meal_reminders',
      '食事リマインダー',
      channelDescription: '食事記録のリマインダー通知',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    if (kDebugMode) {
      debugPrint('最終スケジュール時刻: $scheduledDate');
    }

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.wallClockTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
    
    if (kDebugMode) {
      debugPrint('リマインダーをスケジュールしました: $title at $scheduledDate');
    }
  }

  // 通知の許可をリクエスト（iOS用）
  Future<bool> requestPermission() async {
    final androidImplementation = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidImplementation != null) {
      return await androidImplementation.requestNotificationsPermission() ?? false;
    }

    final iosImplementation = _notifications
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
    
    if (iosImplementation != null) {
      return await iosImplementation.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      ) ?? false;
    }

    return false;
  }

  // すべてのリマインダーをキャンセル
  Future<void> cancelAllReminders() async {
    await _notifications.cancelAll();
  }

  // 健診予定のリマインダーをスケジュール（統一されたメソッド）
  Future<void> schedulePrenatalCheckupReminder(PrenatalCheckup checkup) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (!checkup.reminderEnabled || checkup.time == null) {
      await cancelPrenatalCheckupReminder(checkup.id);
      return;
    }

    final now = tz.TZDateTime.now(tz.local);
    DateTime scheduledDateTime = DateTime(
      checkup.date.year,
      checkup.date.month,
      checkup.date.day,
      checkup.time!.hour,
      checkup.time!.minute,
    );

    // リマインダー設定時間分だけ前に設定
    scheduledDateTime = scheduledDateTime.subtract(Duration(minutes: checkup.reminderMinutesBefore));

    // 過去の時間はスケジュールしない
    final scheduledTzDate = tz.TZDateTime.from(scheduledDateTime, tz.local);
    if (scheduledTzDate.isBefore(now)) {
      await cancelPrenatalCheckupReminder(checkup.id);
      return;
    }

    // 通知IDは健診予定IDのハッシュコードを使用（名前空間を分離）
    final notificationId = CHECKUP_REMINDER_BASE + (checkup.id.hashCode % 100000);

    final androidDetails = AndroidNotificationDetails(
      'prenatal_checkup_reminders',
      '健診予定リマインダー',
      channelDescription: '妊婦健診の予定リマインダー通知',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    final locationText = checkup.location != null ? '場所: ${checkup.location}' : '';
    final body = '${checkup.reminderMinutesBefore}分後に「${checkup.title}」があります。${locationText}';

    await _notifications.zonedSchedule(
      notificationId,
      '健診予定リマインダー',
      body,
      scheduledTzDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dateAndTime,
    );
  }

  // 健診予定のリマインダーをキャンセル
  Future<void> cancelPrenatalCheckupReminder(String checkupId) async {
    final notificationId = CHECKUP_REMINDER_BASE + (checkupId.hashCode % 100000);
    await _notifications.cancel(notificationId);
  }

  // 健診予定のリマインダーをスケジュール（旧メソッド - 後方互換性のため残す）
  Future<void> scheduleCheckupReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required String checkupTitle,
  }) async {
    if (!_isInitialized) return;

    final scheduledTzDate = tz.TZDateTime.from(scheduledDate, tz.local);

    // 過去の日時の場合はスケジュールしない
    if (scheduledTzDate.isBefore(tz.TZDateTime.now(tz.local))) return;

    // 通知IDに名前空間を追加
    final notificationId = CHECKUP_REMINDER_BASE + (id % 100000);

    const androidDetails = AndroidNotificationDetails(
      'checkup_reminders',
      '健診予定リマインダー',
      channelDescription: '妊婦健診の予定リマインダー通知',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.zonedSchedule(
      notificationId,
      title,
      body,
      scheduledTzDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}

