import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/food_entry.dart';
import 'models/user_profile.dart';
import 'models/echo_photo.dart';
import 'models/prenatal_checkup.dart';
import 'screens/splash_screen.dart';
import 'services/database_helper.dart';
import 'services/premium_service.dart';
import 'services/notification_service.dart';
import 'services/backup_service.dart';
import 'services/ad_service.dart';
import 'services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 日本語ロケールの初期化
  await initializeDateFormatting('ja', null);
  // データベースの初期化
  await AppData().initialize();
  // プレミアムサービスの初期化
  await PremiumService().initialize();
  // 購入サービスの初期化
  await PurchaseService().initialize();
  // 通知サービスの初期化
  await NotificationService().initialize();
  // バックアップサービスの初期化と自動バックアップチェック
  await BackupService().checkAndPerformAutoBackup();
  // 広告サービスの初期化
  await AdService().initialize();
  runApp(const PregnancyFoodJournalApp());
}

class PregnancyFoodJournalApp extends StatelessWidget {
  const PregnancyFoodJournalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false, // スクショ・リリース用にDEBUG帯を非表示
      title: 'プレママごはん日記',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pink),
        useMaterial3: true,
        textTheme: GoogleFonts.mPlusRounded1cTextTheme(),
      ),
      home: const SplashScreen(), // スプラッシュスクリーンを最初に表示
    );
  }
}

// 体調情報のモデル
class HealthStatus {
  final String conditionIcon; // 元気 / まあまあ / つらい
  final List<String> symptoms; // 妊娠特有の症状
  final String? memo; // 自由記入メモ
  final String? mood; // 今日の気持ち: 明るい、普通、悲しい、落ち込んでいる

  HealthStatus({
    required this.conditionIcon,
    this.symptoms = const [],
    this.memo,
    this.mood,
  });
}

// アプリ全体で使用するデータを管理（データベース連携）
class AppData {
  static final AppData _instance = AppData._internal();
  factory AppData() => _instance;
  AppData._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isInitialized = false;

  List<FoodEntry> _foodEntries = [];
  UserProfile? _userProfile;
  List<EchoPhoto> _echoPhotos = [];
  List<PrenatalCheckup> _prenatalCheckups = [];
  Map<String, double> _dailyWeights = {};
  Map<String, double> _dailyTemperatures = {};
  Map<String, HealthStatus> _dailyHealthStatus = {};
  final Set<String> _checkedSafetyKeywords = {}; // 既にアラートを表示した食材キーワード（重複チェック防止用、アプリ全体で共有）
  
  // 安全チェック用のキーワード管理
  bool hasCheckedSafetyKeyword(String keyword) {
    return _checkedSafetyKeywords.contains(keyword.toLowerCase());
  }
  
  void addCheckedSafetyKeyword(String keyword) {
    _checkedSafetyKeywords.add(keyword.toLowerCase());
  }
  
  void removeCheckedSafetyKeyword(String keyword) {
    _checkedSafetyKeywords.remove(keyword.toLowerCase());
  }
  
  void removeCheckedSafetyKeywordsWhere(bool Function(String) test) {
    _checkedSafetyKeywords.removeWhere(test);
  }
  
  bool isContainedInCheckedKeyword(String keyword) {
    final lowerKeyword = keyword.toLowerCase();
    for (var checkedKeyword in _checkedSafetyKeywords) {
      if (checkedKeyword.contains(lowerKeyword) && checkedKeyword != lowerKeyword) {
        return true;
      }
    }
    return false;
  }

  // ゲッター
  List<FoodEntry> get foodEntries => _foodEntries;
  UserProfile? get userProfile => _userProfile;
  List<EchoPhoto> get echoPhotos => _echoPhotos;
  List<PrenatalCheckup> get prenatalCheckups => _prenatalCheckups;
  Map<String, double> get dailyWeights => _dailyWeights;
  Map<String, double> get dailyTemperatures => _dailyTemperatures;
  Map<String, HealthStatus> get dailyHealthStatus => _dailyHealthStatus;

  // 初期化（アプリ起動時に呼び出す）
  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await _loadAllData();
    _isInitialized = true;
  }

  // 全データを読み込む
  Future<void> _loadAllData() async {
    _foodEntries = await _dbHelper.getAllFoodEntries();
    _echoPhotos = await _dbHelper.getAllEchoPhotos();
    _prenatalCheckups = await _dbHelper.getAllPrenatalCheckups();
    _dailyWeights = await _dbHelper.getAllWeights();
    _dailyTemperatures = await _dbHelper.getAllTemperatures();
    _dailyHealthStatus = await _dbHelper.getAllHealthStatus();
    await _loadUserProfile();
  }

  // プロフィール情報を読み込む（SharedPreferences）
  Future<void> _loadUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final profileJson = prefs.getString('user_profile');
    if (profileJson != null) {
      final map = jsonDecode(profileJson) as Map<String, dynamic>;
      DateTime? createdDate;
      if (map['created_date'] != null) {
        createdDate = DateTime.parse(map['created_date']);
      } else {
        // 既存のプロフィールに作成日がない場合、現在の日時を設定
        createdDate = DateTime.now();
        // 作成日を保存
        map['created_date'] = createdDate.toIso8601String();
        await prefs.setString('user_profile', jsonEncode(map));
      }
      
      _userProfile = UserProfile(
        age: map['age'] != null ? int.tryParse(map['age'].toString()) : null,
        pregnancyWeek: map['pregnancy_week'] != null ? int.tryParse(map['pregnancy_week'].toString()) : null,
        dueDate: map['due_date'] != null ? DateTime.parse(map['due_date']) : null,
        birthday: map['birthday'] != null ? DateTime.parse(map['birthday']) : null,
        allergies: map['allergies'],
        goals: map['goals'],
        currentWeight: map['current_weight'] != null ? double.tryParse(map['current_weight'].toString()) : null,
        targetWeight: map['target_weight'] != null ? double.tryParse(map['target_weight'].toString()) : null,
        createdDate: createdDate,
      );
    }
  }

  // プロフィール情報を保存（SharedPreferences）
  Future<void> saveUserProfile(UserProfile profile) async {
    // 既存のプロフィールを取得して、作成日を保持（初回のみ設定）
    final existingProfile = _userProfile;
    final createdDate = existingProfile?.createdDate ?? DateTime.now();
    
    _userProfile = UserProfile(
      age: profile.age,
      pregnancyWeek: profile.pregnancyWeek,
      dueDate: profile.dueDate,
      birthday: profile.birthday,
      allergies: profile.allergies,
      goals: profile.goals,
      currentWeight: profile.currentWeight,
      targetWeight: profile.targetWeight,
      createdDate: createdDate, // 既存の作成日を保持、なければ現在日時を設定
    );
    
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{
      if (_userProfile!.age != null) 'age': _userProfile!.age,
      if (_userProfile!.pregnancyWeek != null) 'pregnancy_week': _userProfile!.pregnancyWeek,
      if (_userProfile!.dueDate != null) 'due_date': _userProfile!.dueDate!.toIso8601String(),
      if (_userProfile!.birthday != null) 'birthday': _userProfile!.birthday!.toIso8601String(),
      if (_userProfile!.allergies != null) 'allergies': _userProfile!.allergies,
      if (_userProfile!.goals != null) 'goals': _userProfile!.goals,
      if (_userProfile!.currentWeight != null) 'current_weight': _userProfile!.currentWeight,
      if (_userProfile!.targetWeight != null) 'target_weight': _userProfile!.targetWeight,
      'created_date': createdDate.toIso8601String(), // 作成日は常に保存
    };
    await prefs.setString('user_profile', jsonEncode(map));
  }

  // 指定した日の体重を取得
  double? getWeightForDate(DateTime date) {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    return _dailyWeights[key];
  }

  // 指定した日の体重を保存
  Future<void> setWeightForDate(DateTime date, double? weight) async {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    await _dbHelper.setWeightForDate(date, weight);
    if (weight != null) {
      _dailyWeights[key] = weight;
    } else {
      _dailyWeights.remove(key);
    }
  }

  // 指定した日の体温を取得
  double? getTemperatureForDate(DateTime date) {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    return _dailyTemperatures[key];
  }

  // 指定した日の体温を保存
  Future<void> setTemperatureForDate(DateTime date, double? temperature) async {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    await _dbHelper.setTemperatureForDate(date, temperature);
    if (temperature != null) {
      _dailyTemperatures[key] = temperature;
    } else {
      _dailyTemperatures.remove(key);
    }
  }

  // 指定した日の食事記録を取得
  List<FoodEntry> getEntriesForDate(DateTime date) {
    return _foodEntries.where((entry) {
      return entry.date.year == date.year &&
          entry.date.month == date.month &&
          entry.date.day == date.day;
    }).toList();
  }

  // 指定した日に食事記録があるかチェック
  bool hasEntryForDate(DateTime date) {
    return _foodEntries.any((entry) {
      return entry.date.year == date.year &&
          entry.date.month == date.month &&
          entry.date.day == date.day;
    });
  }

  // 食事記録を追加
  Future<void> addFoodEntry(FoodEntry entry) async {
    try {
      await _dbHelper.insertFoodEntry(entry);
      _foodEntries.add(entry);
      _foodEntries.sort((a, b) => b.date.compareTo(a.date));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('食事記録の追加中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // 食事記録を更新
  Future<void> updateFoodEntry(FoodEntry entry) async {
    try {
      await _dbHelper.updateFoodEntry(entry);
      final index = _foodEntries.indexWhere((e) => e.id == entry.id);
      if (index != -1) {
        _foodEntries[index] = entry;
        _foodEntries.sort((a, b) => b.date.compareTo(a.date));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('食事記録の更新中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // 食事記録を削除
  Future<void> deleteFoodEntry(String id) async {
    try {
      await _dbHelper.deleteFoodEntry(id);
      _foodEntries.removeWhere((e) => e.id == id);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('食事記録の削除中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // エコー写真を追加
  Future<void> addEchoPhoto(EchoPhoto photo) async {
    try {
      await _dbHelper.insertEchoPhoto(photo);
      _echoPhotos.add(photo);
      _echoPhotos.sort((a, b) => a.date.compareTo(b.date)); // 日付の古い順（昇順）
    } catch (e) {
      if (kDebugMode) {
        debugPrint('エコー写真の追加中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // エコー写真を削除
  Future<void> deleteEchoPhoto(String id) async {
    try {
      await _dbHelper.deleteEchoPhoto(id);
      _echoPhotos.removeWhere((e) => e.id == id);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('エコー写真の削除中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // 指定した日の体調情報を取得
  HealthStatus? getHealthStatusForDate(DateTime date) {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    return _dailyHealthStatus[key];
  }

  // 指定した日の体調情報を保存
  Future<void> setHealthStatusForDate(DateTime date, HealthStatus? healthStatus) async {
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    await _dbHelper.setHealthStatusForDate(date, healthStatus);
    if (healthStatus != null) {
      _dailyHealthStatus[key] = healthStatus;
    } else {
      _dailyHealthStatus.remove(key);
    }
  }

  // ========== 妊婦健診予定 ==========

  // 指定した日の健診予定を取得
  List<PrenatalCheckup> getCheckupsForDate(DateTime date) {
    return _prenatalCheckups.where((checkup) {
      return checkup.date.year == date.year &&
          checkup.date.month == date.month &&
          checkup.date.day == date.day;
    }).toList();
  }

  // 健診予定を追加
  Future<void> addPrenatalCheckup(PrenatalCheckup checkup) async {
    try {
      await _dbHelper.insertPrenatalCheckup(checkup);
      _prenatalCheckups.add(checkup);
      _prenatalCheckups.sort((a, b) => a.date.compareTo(b.date));
    } catch (e) {
      if (kDebugMode) {
        debugPrint('健診予定の追加中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // 健診予定を更新
  Future<void> updatePrenatalCheckup(PrenatalCheckup checkup) async {
    try {
      await _dbHelper.updatePrenatalCheckup(checkup);
      final index = _prenatalCheckups.indexWhere((e) => e.id == checkup.id);
      if (index != -1) {
        _prenatalCheckups[index] = checkup;
        _prenatalCheckups.sort((a, b) => a.date.compareTo(b.date));
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('健診予定の更新中にエラーが発生しました: $e');
      }
      rethrow;
    }
  }

  // 健診予定を削除
  Future<void> deletePrenatalCheckup(String id) async {
    try {
      // リマインダーをキャンセル
      await NotificationService().cancelPrenatalCheckupReminder(id);
      
      // データベースから削除
      await _dbHelper.deletePrenatalCheckup(id);
      
      // メモリから削除
      _prenatalCheckups.removeWhere((e) => e.id == id);
    } catch (e) {
      // エラーログを出力（本番環境では適切なロギングサービスを使用）
      if (kDebugMode) {
        debugPrint('健診予定の削除中にエラーが発生しました: $e');
      }
      rethrow; // 呼び出し元でエラーハンドリングできるように再スロー
    }
  }
}
