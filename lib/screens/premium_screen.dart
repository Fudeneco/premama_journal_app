import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../services/premium_service.dart';
import '../services/purchase_service.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  final PurchaseService _purchaseService = PurchaseService();
  final PremiumService _premiumService = PremiumService();
  List<ProductDetails> _products = [];
  bool _isLoading = false;
  bool _isLoadingProducts = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _isLoadingProducts = true;
    });

    try {
      final products = await _purchaseService.getProducts();
      setState(() {
        _products = products;
        _isLoadingProducts = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingProducts = false;
      });
      if (mounted) {
        _showErrorDialog('商品情報の取得に失敗しました: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = _premiumService.isPremium;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('プレミアム版はこちら'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // プレミアムバッジ
            if (isPremium) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Row(
                  children: [
                    Icon(Icons.star, color: Colors.amber.shade700, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'プレミアム版をご利用中',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'すべての機能をご利用いただけます',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.amber.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // プレミアム機能の説明
            const Text(
              'プレミアム版の機能',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // プレミアム特典（6つ）
            _buildFeatureItem(
              Icons.block,
              '広告非表示',
              'すべての広告が表示されなくなります',
              Colors.pink,
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              Icons.restaurant_menu,
              '食事記録回数無制限',
              '1日の記録数に制限がありません',
              Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              Icons.photo_library,
              'エコー写真無制限',
              '写真枚数の制限がありません',
              Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              Icons.analytics,
              '月次・年次の振り返り',
              '記録スタート時から現時点までの月次・年次振り返りが利用できます',
              Colors.green,
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              Icons.file_download,
              'データエクスポート',
              'CSV/JSON/PDF形式でデータをエクスポートできます',
              Colors.purple,
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              Icons.notifications,
              '通知リマインダー',
              'カスタマイズ可能な通知とリマインダー',
              Colors.teal,
            ),

            const SizedBox(height: 32),

            // 価格プラン
            if (!isPremium) ...[
              const Text(
                '価格プラン',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              
              // 月額プラン
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            '月額プラン',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.pink.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'おすすめ',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.pink.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '500',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: Colors.pink.shade700,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8, left: 4),
                            child: Text(
                              '円/月',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_isLoadingProducts)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else if (_products.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Column(
                            children: [
                              Icon(Icons.info_outline, color: Colors.orange.shade700),
                              const SizedBox(height: 8),
                              Text(
                                '商品情報を取得できませんでした\nアプリストアで商品が登録されているか確認してください',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.orange.shade700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _loadProducts,
                                child: const Text('再試行'),
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: [
                            ElevatedButton(
                              onPressed: _isLoading || _purchaseService.isPurchasePending
                                  ? null
                                  : () => _purchaseProduct(_products.first),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.pink,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 48),
                                disabledBackgroundColor: Colors.grey.shade300,
                              ),
                              child: _isLoading || _purchaseService.isPurchasePending
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : const Text('月額プランを購入'),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _isLoading ? null : _restorePurchases,
                              child: const Text('購入を復元'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ] else ...[
              // プレミアムユーザー向けメッセージ
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade300),
                ),
                child: Column(
                  children: [
                    Icon(Icons.check_circle, color: Colors.green.shade700, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      'ありがとうございます！',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'プレミアム版のすべての機能をご利用いただけます',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.green.shade700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String title, String description, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _purchaseProduct(ProductDetails product) async {
    if (!_purchaseService.isAvailable) {
      _showErrorDialog('アプリ内課金が利用できません');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _purchaseService.purchaseProduct(product);
      
      if (!success) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          _showErrorDialog('購入の開始に失敗しました');
        }
        return;
      }
      
      // 購入の結果はPurchaseServiceのストリームで処理される
      // 少し待ってから状態を更新
      await Future.delayed(const Duration(seconds: 2));
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        
        // プレミアム状態を再チェック
        if (_premiumService.isPremium) {
          _showSuccessDialog('購入が完了しました！\nプレミアム版のすべての機能をご利用いただけます。');
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showErrorDialog('購入エラー: $e');
      }
    }
  }

  Future<void> _restorePurchases() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _purchaseService.restorePurchases();
      
      // 少し待ってから状態を更新
      await Future.delayed(const Duration(seconds: 1));
      
      if (mounted) {
        setState(() {});
        
        if (_premiumService.isPremium) {
          _showSuccessDialog('購入を復元しました');
        } else {
          _showErrorDialog('復元できる購入が見つかりませんでした');
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog('購入の復元に失敗しました: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('エラー'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('成功'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() {}); // 画面を更新
            },
            child: const Text('閉じる'),
          ),
        ],
      ),
    );
  }
}


