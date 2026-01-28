import 'package:flutter/material.dart';

class TroubleReliefScreen extends StatefulWidget {
  const TroubleReliefScreen({super.key});

  @override
  State<TroubleReliefScreen> createState() => _TroubleReliefScreenState();
}

class _TroubleReliefScreenState extends State<TroubleReliefScreen> with SingleTickerProviderStateMixin {
  late AnimationController _penguinAnimationController;
  bool _isAnimationInitialized = false;

  @override
  void initState() {
    super.initState();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400), // 0.4秒で1サイクル（2枚の画像を切り替え）
      vsync: this,
    );
    _isAnimationInitialized = true;
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isAnimationInitialized) {
        _penguinAnimationController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    if (_isAnimationInitialized) {
      try {
        if (_penguinAnimationController.isAnimating) {
          _penguinAnimationController.stop();
        }
        _penguinAnimationController.dispose();
      } catch (e) {
        // 既に破棄されている場合は無視
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('トラブル対策'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // つわり対策
            _buildSection(
              'つわり対策',
              Icons.sick,
              Colors.orange,
              [
                '・少量ずつ、こまめに食べる',
                '・冷たいものや酸っぱいものを試す',
                '・水分補給を忘れずに',
                '・無理をせず、横になって休む',
                '・においの強いものは避ける',
              ],
            ),
            const SizedBox(height: 24),
            
            // むくみ対策
            _buildSection(
              'むくみ対策',
              Icons.water_drop,
              Colors.blue,
              [
                '・塩分を控えめにする',
                '・適度な運動をする',
                '・足を高くして休む',
                '・マッサージをする',
                '・水分を適切に摂取する',
              ],
            ),
            const SizedBox(height: 24),
            
            // 便秘対策
            _buildSection(
              '便秘対策',
              Icons.healing,
              Colors.green,
              [
                '・食物繊維を多く摂る',
                '・水分をしっかり摂る',
                '・適度な運動をする',
                '・規則正しい生活リズムを心がける',
                '・無理な我慢はしない',
              ],
            ),
            const SizedBox(height: 24),
            
            // 腰痛対策
            _buildSection(
              '腰痛対策',
              Icons.accessibility_new,
              Colors.purple,
              [
                '・正しい姿勢を保つ',
                '・適度なストレッチをする',
                '・重いものを持たない',
                '・横向きで寝る',
                '・マッサージや温める',
              ],
            ),
            const SizedBox(height: 24),
            
            // 睡眠対策
            _buildSection(
              '睡眠対策',
              Icons.bedtime,
              Colors.indigo,
              [
                '・規則正しい生活リズム',
                '・就寝前のリラックスタイム',
                '・横向きで寝る',
                '・適度な運動',
                '・カフェインを控える',
              ],
            ),
            const SizedBox(height: 24),
            
            // 注意事項
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber.shade700),
                      const SizedBox(width: 8),
                      Text(
                        '注意事項',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '症状がひどい場合は、必ず医師に相談してください。\n自己判断で薬を服用したり、無理をしたりしないようにしましょう。',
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
          // ペンギンの羽ばたきアニメーション
          if (mounted && _isAnimationInitialized)
            Positioned(
              top: 80,
              right: 20,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _penguinAnimationController,
                  builder: (context, child) {
                    // フレームに応じて画像を切り替え（0=penguin_right4.png, 1=penguin_right5.png）
                    // AnimationControllerの値が0.5未満なら0、0.5以上なら1
                    try {
                      final controllerValue = _penguinAnimationController.value;
                      final frame = controllerValue < 0.5 ? 0 : 1;
                      final imagePath = frame == 0 
                          ? 'assets/images/penguin_right4.png'
                          : 'assets/images/penguin_right5.png';
                      
                      return Image.asset(
                        imagePath,
                        width: 80,
                        height: 80,
                      );
                    } catch (e) {
                      // 初期化エラーが発生した場合は最初の画像を表示
                      return Image.asset(
                        'assets/images/penguin_right4.png',
                        width: 80,
                        height: 80,
                      );
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, IconData icon, Color color, List<String> items) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '•',
                      style: TextStyle(
                        fontSize: 16,
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

