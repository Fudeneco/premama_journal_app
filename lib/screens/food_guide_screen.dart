import 'package:flutter/material.dart';

class FoodGuideScreen extends StatefulWidget {
  const FoodGuideScreen({super.key});

  @override
  State<FoodGuideScreen> createState() => _FoodGuideScreenState();
}

class _FoodGuideScreenState extends State<FoodGuideScreen> with SingleTickerProviderStateMixin {
  late AnimationController _penguinAnimationController;

  @override
  void initState() {
    super.initState();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400), // 0.4秒で1サイクル（2枚の画像を切り替え）
      vsync: this,
    );
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _penguinAnimationController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _penguinAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('妊娠中の食事ガイド'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Stack(
        children: [
          ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          const Text(
            '「これ、食べても大丈夫かな？」妊娠中にちょっと気をつけたい食べもの',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFFC85A5A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '※ 個人差があります。気になる場合は医師にご相談ください。',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF5F6F82),
            ),
          ),
          const SizedBox(height: 24),
          _buildFoodCategory(
            '🚫 完全に避けるべき食品',
            const Color(0xFFC85A5A),
            [
              _FoodItem(
                name: 'アルコール',
                reason: '胎児性アルコール症候群のリスクがあります',
                detail: 'ビール、ワイン、日本酒など、すべてのアルコール飲料を避けてください。',
              ),
              _FoodItem(
                name: '生魚・生肉',
                reason: 'リステリア菌、トキソプラズマ、寄生虫のリスクがあります',
                detail: '刺身、寿司、生ハム、ユッケ、レアステーキなど。必ず加熱調理してください。',
              ),
              _FoodItem(
                name: '生卵',
                reason: 'サルモネラ菌のリスクがあります',
                detail: '卵かけご飯、ティラミスなど生卵を使用した料理は避けてください。',
              ),
              _FoodItem(
                name: 'ナチュラルチーズ（非加熱）',
                reason: 'リステリア菌のリスクがあります',
                detail: 'カマンベール、ブルーチーズ、フェタチーズなど。加熱処理されたチーズは問題ありません。',
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildFoodCategory(
            '⚠️ 量を控えるべき食品',
            Colors.orange,
            [
              _FoodItem(
                name: '大型魚（水銀含有量が多い）',
                reason: '水銀が胎児の発達に影響する可能性があります',
                detail: 'マグロ、カジキ、メカジキ、サメなど。週1回程度に制限してください。',
              ),
              _FoodItem(
                name: 'カフェイン',
                reason: '過剰摂取は流産や低出生体重のリスクがあります',
                detail: 'コーヒー、紅茶、緑茶など。1日200mg以下（コーヒー1〜2杯程度）に制限。',
              ),
              _FoodItem(
                name: 'レバー',
                reason: 'ビタミンAの過剰摂取リスクがあります',
                detail: '週1回程度に制限してください。ビタミンAの過剰摂取は胎児に影響する可能性があります。',
              ),
              _FoodItem(
                name: 'スモークサーモン・生ハム',
                reason: 'リステリア菌のリスクがあります',
                detail: '加熱処理されていないものは避け、加熱調理したものを少量にしてください。',
              ),
              _FoodItem(
                name: '生の貝類',
                reason: '食中毒のリスクがあります',
                detail: '生牡蠣、生ホタテなど。必ず加熱調理してください。',
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildFoodCategory(
            '💡 注意が必要な食品',
            Colors.blue,
            [
              _FoodItem(
                name: 'ハーブティー',
                reason: '一部のハーブは妊娠中に適さないです',
                detail: 'カモミール、セージ、ローズマリーなどは避け、医師に相談してください。',
              ),
              _FoodItem(
                name: '加工食品',
                reason: '添加物や塩分が多いです',
                detail: 'インスタント食品、レトルト食品などは適度に。栄養バランスを考えて摂取してください。',
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildNutrientCategory(
            '💚 妊娠中に必要な栄養素',
            Colors.green,
            [
              _NutrientItem(
                name: '葉酸',
                description: '胎児の神経管閉鎖障害のリスクを減らすために重要です',
                foods: 'ほうれん草、ブロッコリー、アスパラガス、レバー、納豆、いちご、オレンジなど',
              ),
              _NutrientItem(
                name: '鉄',
                description: '貧血予防と胎児の成長に必要です',
                foods: 'レバー、赤身肉、あさり、しじみ、ほうれん草、小松菜、ひじき、納豆など',
              ),
              _NutrientItem(
                name: 'カルシウム',
                description: '胎児の骨や歯の形成に必要です。母体の骨密度維持にも重要です',
                foods: '牛乳、ヨーグルト、チーズ、小魚（しらす、ししゃも）、小松菜、ひじき、豆腐など',
              ),
              _NutrientItem(
                name: 'タンパク質',
                description: '胎児の体の組織を作るために必要です',
                foods: '肉類、魚類、卵、豆腐、納豆、乳製品、豆類など',
              ),
              _NutrientItem(
                name: 'DHA・EPA',
                description: '胎児の脳や目の発達に良いとされています',
                foods: '青魚（サバ、イワシ、サンマ、アジ）、マグロ（適量）など',
              ),
              _NutrientItem(
                name: 'ビタミンD',
                description: 'カルシウムの吸収を助け、骨の健康に重要です',
                foods: '魚類（サケ、サンマ、イワシ）、きのこ類（しいたけ、きくらげ）、卵黄など',
              ),
              _NutrientItem(
                name: '食物繊維',
                description: '便秘予防に効果的です。妊娠中は便秘になりやすいため重要です',
                foods: '野菜類、果物、きのこ類、海藻類、豆類、全粒穀物など',
              ),
            ],
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '✅ 安心して食べられる食品',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• 加熱調理した魚・肉・卵\n'
                  '• 加熱処理されたチーズ\n'
                  '• 野菜・果物（よく洗ったもの）\n'
                  '• 全粒穀物\n'
                  '• 乳製品（パスチャライズ済み）\n'
                  '• ナッツ類（適量）',
                  style: TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
          // ペンギンの羽ばたきアニメーション
          Positioned(
            top: 180,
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

  Widget _buildFoodCategory(
    String title,
    Color color,
    List<_FoodItem> items,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...items.map((item) => _buildFoodItem(item)),
      ],
    );
  }

  Widget _buildFoodItem(_FoodItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        title: Text(
          item.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            item.reason,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFFC85A5A),
            ),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              item.detail,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutrientCategory(
    String title,
    Color color,
    List<_NutrientItem> items,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...items.map((item) => _buildNutrientItem(item, color)),
      ],
    );
  }

  Widget _buildNutrientItem(_NutrientItem item, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: ExpansionTile(
        title: Text(
          item.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            item.description,
            style: TextStyle(
              fontSize: 13,
              color: color,
            ),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '多く含む食品：',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  item.foods,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NutrientItem {
  final String name;
  final String description;
  final String foods;

  _NutrientItem({
    required this.name,
    required this.description,
    required this.foods,
  });
}

class _FoodItem {
  final String name;
  final String reason;
  final String detail;

  _FoodItem({
    required this.name,
    required this.reason,
    required this.detail,
  });
}

