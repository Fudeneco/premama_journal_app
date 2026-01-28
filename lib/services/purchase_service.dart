import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'premium_service.dart';

/// アプリ内課金サービスの管理クラス
class PurchaseService {
  static final PurchaseService _instance = PurchaseService._internal();
  factory PurchaseService() => _instance;
  PurchaseService._internal();

  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  late StreamSubscription<List<PurchaseDetails>> _subscription;
  bool _isAvailable = false;
  List<ProductDetails> _products = [];
  bool _purchasePending = false;

  // 商品ID（App Store Connect / Google Play Consoleで登録するID）
  static const String premiumMonthlyId = 'premium_monthly';

  /// 初期化（アプリ起動時に呼び出す）
  Future<void> initialize() async {
    _isAvailable = await _inAppPurchase.isAvailable();
    
    if (!_isAvailable) {
      if (kDebugMode) {
        debugPrint('PurchaseService: アプリ内課金が利用できません');
      }
      return;
    }

    // 購入の更新をリッスン
    _subscription = _inAppPurchase.purchaseStream.listen(
      _onPurchaseUpdate,
      onDone: () {
        _subscription.cancel();
      },
      onError: (error) {
        if (kDebugMode) {
          debugPrint('PurchaseService: 購入ストリームエラー: $error');
        }
      },
    );

    // 過去の購入を復元
    await restorePurchases();
  }

  /// 商品一覧を取得
  Future<List<ProductDetails>> getProducts() async {
    if (!_isAvailable) {
      if (kDebugMode) {
        debugPrint('PurchaseService: アプリ内課金が利用できません');
      }
      return [];
    }

    try {
      final productIds = {premiumMonthlyId};
      final response = await _inAppPurchase.queryProductDetails(productIds);
      
      if (response.error != null) {
        if (kDebugMode) {
          debugPrint('PurchaseService: 商品取得エラー: ${response.error}');
        }
        return [];
      }

      _products = response.productDetails;
      if (kDebugMode) {
        debugPrint('PurchaseService: ${_products.length}個の商品を取得しました');
      }
      
      return _products;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PurchaseService: 商品取得例外: $e');
      }
      return [];
    }
  }

  /// 購入を開始
  Future<bool> purchaseProduct(ProductDetails product) async {
    if (!_isAvailable) {
      if (kDebugMode) {
        debugPrint('PurchaseService: アプリ内課金が利用できません');
      }
      return false;
    }

    if (_purchasePending) {
      if (kDebugMode) {
        debugPrint('PurchaseService: 既に購入処理中です');
      }
      return false;
    }

    try {
      _purchasePending = true;
      
      final purchaseParam = PurchaseParam(
        productDetails: product,
      );

      // サブスクリプションの購入（buyNonConsumableを使用）
      // 注意: 実際のサブスクリプションはプラットフォーム固有の拡張を使用する必要がある場合があります
      final transaction = await _inAppPurchase.buyNonConsumable(
        purchaseParam: purchaseParam,
      );
      return transaction;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PurchaseService: 購入開始例外: $e');
      }
      _purchasePending = false;
      return false;
    }
  }

  /// 購入を復元
  Future<void> restorePurchases() async {
    if (!_isAvailable) {
      if (kDebugMode) {
        debugPrint('PurchaseService: アプリ内課金が利用できません');
      }
      return;
    }

    try {
      await _inAppPurchase.restorePurchases();
      if (kDebugMode) {
        debugPrint('PurchaseService: 購入の復元を開始しました');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PurchaseService: 購入復元例外: $e');
      }
    }
  }

  /// 購入の更新を処理
  void _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) {
        if (kDebugMode) {
          debugPrint('PurchaseService: 購入が保留中です');
        }
        continue;
      }

      if (purchase.status == PurchaseStatus.error) {
        if (kDebugMode) {
          debugPrint('PurchaseService: 購入エラー: ${purchase.error}');
        }
        _purchasePending = false;
        _handlePurchaseError(purchase.error);
        continue;
      }

      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        // 購入成功または復元成功
        await _handlePurchaseSuccess(purchase);
      }

      // 購入を完了としてマーク
      if (purchase.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchase);
        _purchasePending = false;
      }
    }
  }

  /// 購入成功を処理
  Future<void> _handlePurchaseSuccess(PurchaseDetails purchase) async {
    if (kDebugMode) {
      debugPrint('PurchaseService: 購入成功: ${purchase.productID}');
    }

    // レシート検証（簡易版：クライアント側）
    // 本番環境ではサーバー側での検証を推奨
    final isValid = await _verifyPurchase(purchase);
    
    if (isValid) {
      // プレミアム状態を有効化
      final premiumService = PremiumService();
      
      // サブスクリプションの場合、有効期限を設定
      // 実際の有効期限はレシートから取得する必要があります
      // ここでは簡易的に1ヶ月後を設定
      final expiryDate = DateTime.now().add(const Duration(days: 30));
      
      await premiumService.setPremium(true, expiryDate: expiryDate);
      
      if (kDebugMode) {
        debugPrint('PurchaseService: プレミアム状態を有効化しました');
      }
    } else {
      if (kDebugMode) {
        debugPrint('PurchaseService: レシート検証に失敗しました');
      }
    }
  }

  /// レシート検証（簡易版）
  /// 本番環境ではサーバー側での検証を推奨
  Future<bool> _verifyPurchase(PurchaseDetails purchase) async {
    // 簡易的な検証：購入が存在するかチェック
    // 本番環境では、サーバーにレシートを送信して検証する必要があります
    if (purchase.productID == premiumMonthlyId) {
      return true;
    }
    return false;
  }

  /// 購入エラーを処理
  void _handlePurchaseError(IAPError? error) {
    if (error == null) return;
    
    if (kDebugMode) {
      debugPrint('PurchaseService: 購入エラー: ${error.code} - ${error.message}');
    }
  }

  /// アプリ内課金が利用可能かどうか
  bool get isAvailable => _isAvailable;

  /// 購入処理中かどうか
  bool get isPurchasePending => _purchasePending;

  /// 商品一覧を取得（キャッシュ）
  List<ProductDetails> get products => _products;

  /// リソースを解放
  void dispose() {
    _subscription.cancel();
  }
}

