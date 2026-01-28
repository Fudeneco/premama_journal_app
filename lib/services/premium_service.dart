import 'package:shared_preferences/shared_preferences.dart';

/// プレミアム機能の管理クラス
class PremiumService {
  static final PremiumService _instance = PremiumService._internal();
  factory PremiumService() => _instance;
  PremiumService._internal();

  static const String _premiumKey = 'is_premium';
  static const String _premiumExpiryKey = 'premium_expiry_date';
  
  bool _isPremium = false;
  DateTime? _premiumExpiryDate;

  /// 初期化（アプリ起動時に呼び出す）
  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    _isPremium = prefs.getBool(_premiumKey) ?? false;
    final expiryString = prefs.getString(_premiumExpiryKey);
    if (expiryString != null) {
      _premiumExpiryDate = DateTime.parse(expiryString);
    }
  }

  /// プレミアム状態を取得
  bool get isPremium {
    if (_premiumExpiryDate == null) return _isPremium;
    // 有効期限がある場合は、現在時刻と比較
    return _isPremium && DateTime.now().isBefore(_premiumExpiryDate!);
  }

  /// プレミアム状態を設定（購入時に呼び出す）
  Future<void> setPremium(bool premium, {DateTime? expiryDate}) async {
    _isPremium = premium;
    _premiumExpiryDate = expiryDate;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_premiumKey, premium);
    if (expiryDate != null) {
      await prefs.setString(_premiumExpiryKey, expiryDate.toIso8601String());
    } else {
      await prefs.remove(_premiumExpiryKey);
    }
  }

  /// 機能の利用可否をチェック
  bool canUseFeature(String featureId) {
    if (isPremium) return true; // プレミアムユーザーは全機能利用可能
    
    // 無料版の制限
    switch (featureId) {
      case 'unlimited_meals':
        return false; // 食事記録無制限は有料
      case 'unlimited_photos':
        return false; // エコー写真無制限は有料
      case 'monthly_review':
        return false; // 月次振り返りは有料
      case 'yearly_review':
        return false; // 年次振り返りは有料
      case 'export_data':
        return false; // データエクスポートは有料
      case 'cloud_sync':
        return false; // クラウド同期は有料
      case 'notifications':
        return false; // 通知・リマインダーは有料
      case 'detailed_analysis':
        return false; // 詳細な統計・分析は有料
      default:
        return true; // その他の機能は無料で利用可能
    }
  }

  /// 食事記録の制限チェック（無料版：1日3食まで、4食目で制限）
  bool canAddMeal(DateTime date, int currentMealCount) {
    if (isPremium) return true; // プレミアムは無制限
    // 既に3つ記録済み（currentMealCount == 3）の時に4つ目を追加しようとしたら制限
    return currentMealCount < 3; // 無料版は1日3食まで（4食目で制限）
  }

  /// エコー写真の制限チェック（無料版：5枚まで）
  bool canAddPhoto(int currentPhotoCount) {
    if (isPremium) return true; // プレミアムは無制限
    return currentPhotoCount < 5; // 無料版は5枚まで
  }

  /// 振り返りの期間制限チェック（無料版：週次のみ）
  bool canViewReviewPeriod(String period) {
    if (isPremium) return true; // プレミアムは全期間利用可能
    return period == '週'; // 無料版は週次のみ
  }
}

