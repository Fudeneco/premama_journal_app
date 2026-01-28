import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:flutter/foundation.dart';
import 'premium_service.dart';

/// 広告サービスの管理クラス
class AdService {
  static final AdService _instance = AdService._internal();
  factory AdService() => _instance;
  AdService._internal();

  BannerAd? _bannerAd;
  bool _isInitialized = false;

  // テスト用の広告ユニットIDを取得（本番では実際のIDに置き換える）
  // iOS: ca-app-pub-3940256099942544/2934735716
  // Android: ca-app-pub-3940256099942544/6300978111
  String get _bannerAdUnitId {
    if (kDebugMode) {
      return defaultTargetPlatform == TargetPlatform.iOS
          ? 'ca-app-pub-3940256099942544/2934735716' // iOS テスト広告
          : 'ca-app-pub-3940256099942544/6300978111'; // Android テスト広告
    }
    // 本番環境では実際の広告ユニットIDを使用
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-2425472222703377/8217873424' // iOS 本番広告
        : 'ca-app-pub-3940256099942544/6300978111'; // Android テスト広告（後で本番IDに変更）
  }

  /// 広告サービスの初期化
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      await MobileAds.instance.initialize();
      _isInitialized = true;
      if (kDebugMode) {
        debugPrint('AdService: 広告サービスを初期化しました');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('AdService: 広告サービスの初期化に失敗しました: $e');
      }
    }
  }

  /// バナー広告を作成
  BannerAd? createBannerAd({
    required AdSize adSize,
    required void Function(Ad ad) onAdLoaded,
    required void Function(Ad ad, LoadAdError error) onAdFailedToLoad,
  }) {
    // プレミアムユーザーは広告を表示しない
    if (PremiumService().isPremium) {
      if (kDebugMode) {
        debugPrint('AdService: プレミアムユーザーのため広告を表示しません');
      }
      return null;
    }

    if (!_isInitialized) {
      if (kDebugMode) {
        debugPrint('AdService: 広告サービスが初期化されていません');
      }
      return null;
    }

    final bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: onAdFailedToLoad,
        onAdOpened: (Ad ad) {
          if (kDebugMode) {
            debugPrint('AdService: 広告が開かれました');
          }
        },
        onAdClosed: (Ad ad) {
          if (kDebugMode) {
            debugPrint('AdService: 広告が閉じられました');
          }
        },
      ),
    );

    _bannerAd = bannerAd;
    bannerAd.load();
    return bannerAd;
  }

  /// バナー広告を破棄
  void disposeBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = null;
  }

  /// 広告を表示すべきかどうか（プレミアムユーザーは非表示）
  bool shouldShowAds() {
    return !PremiumService().isPremium;
  }
}

