import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../main.dart';
import 'entry_detail_screen.dart';
import 'profile_screen.dart';
import 'review_screen.dart';
import 'food_guide_screen.dart';
import 'echo_gallery_screen.dart';
import 'menu_advice_screen.dart';
import 'premium_screen.dart';
import 'prenatal_checkup_list_screen.dart';
import 'trouble_relief_screen.dart';
import '../utils/pregnancy_advice.dart';
import '../utils/zodiac_utils.dart';
import '../utils/encouraging_messages.dart';
import '../services/premium_service.dart';
import '../services/ad_service.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with SingleTickerProviderStateMixin {
  DateTime _selectedMonth = DateTime.now();
  late AnimationController _animationController;
  late Animation<double> _floatAnimation;
  late Animation<double> _rotateAnimation;
  BannerAd? _bannerAd;
  bool _isBannerAdReady = false;

  @override
  void initState() {
    super.initState();
    // アニメーションコントローラーを初期化（1.5倍速：3秒 / 1.5 = 2秒）
    _animationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    
    // 上下に揺れるアニメーション（-15から+15ピクセル）
    _floatAnimation = Tween<double>(
      begin: -15.0,
      end: 15.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // Z軸の回転アニメーション（-0.1ラジアンから+0.1ラジアン、約-5.7度から+5.7度）
    _rotateAnimation = Tween<double>(
      begin: -0.1,
      end: 0.1,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    // ビルド後にアニメーションを開始
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _animationController.status == AnimationStatus.dismissed) {
        _animationController.repeat(reverse: true);
      }
    });

    // 広告サービスの初期化とバナー広告の読み込み
    _loadBannerAd();
  }

  /// バナー広告を読み込む
  void _loadBannerAd() {
    // プレミアムユーザーは広告を表示しない
    if (PremiumService().isPremium) {
      return;
    }

    // 広告サービスを初期化
    AdService().initialize().then((_) {
      if (!mounted) return;

      final bannerAd = AdService().createBannerAd(
        adSize: AdSize.banner, // 320×50ピクセル
        onAdLoaded: (Ad ad) {
          if (mounted) {
            setState(() {
              _isBannerAdReady = true;
            });
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          // 広告の読み込みに失敗した場合は無視（エラーを表示しない）
          if (mounted) {
            setState(() {
              _isBannerAdReady = false;
            });
          }
        },
      );

      if (bannerAd != null && mounted) {
        setState(() {
          _bannerAd = bannerAd;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appData = AppData();
    
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(150), // 高さを150pxに増やす
        child: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          toolbarHeight: 70, // ツールバーの高さを増やす
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: SizedBox(
                  height: 55, // ロゴの高さを55pxに設定
                  child: Image.asset(
                    'assets/images/top_logo.png',
                    fit: BoxFit.contain, // アスペクト比を保ったまま表示
                    errorBuilder: (context, error, stackTrace) {
                      // 画像が読み込めない場合のフォールバック
                      return const Text('プレママごはん日記');
                    },
                  ),
                ),
              ),
              Builder(
                builder: (context) {
                  final premiumService = PremiumService();
                  final isPremium = premiumService.isPremium;
                  
                  if (isPremium) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.amber,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, size: 16, color: Colors.white),
                          const SizedBox(width: 4),
                          const Text(
                            'プレミアム',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  } else {
                    return Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const PremiumScreen()),
                          );
                        },
                        child: Image.asset(
                          'assets/images/button02.png',
                          width: 40,
                          height: 40,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            // 画像が読み込めない場合のフォールバック
                            return Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.pink,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Center(
                                child: Text(
                                  'P',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  }
                },
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(60),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Column(
                children: [
                  // 1段目
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.restaurant_menu),
                        tooltip: '食事ガイド',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const FoodGuideScreen()),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.lightbulb_outline),
                        tooltip: '献立アドバイス',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const MenuAdviceScreen()),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.medical_services),
                        tooltip: 'トラブル対策',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const TroubleReliefScreen()),
                          );
                        },
                      ),
                    ],
                  ),
                  // 2段目（4個のアイコンを配置）
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.analytics),
                        tooltip: '振り返り',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ReviewScreen()),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.photo_library),
                        tooltip: 'エコー写真ギャラリー',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const EchoGalleryScreen()),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.local_hospital),
                        tooltip: '健診予定一覧',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const PrenatalCheckupListScreen()),
                          ).then((_) => setState(() {})); // 戻ってきたら更新
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.person),
                        tooltip: 'プロフィール',
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => const ProfileScreen()),
                          ).then((_) => setState(() {})); // 戻ってきたら更新
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // 妊娠週数とアドバイス表示
              _buildPregnancyInfo(),
              // 月選択コントロール
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left),
                      onPressed: () {
                        setState(() {
                          _selectedMonth = DateTime(
                            _selectedMonth.year,
                            _selectedMonth.month - 1,
                          );
                        });
                      },
                    ),
                    Text(
                      DateFormat('yyyy年MM月').format(_selectedMonth),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chevron_right),
                      onPressed: () {
                        setState(() {
                          _selectedMonth = DateTime(
                            _selectedMonth.year,
                            _selectedMonth.month + 1,
                          );
                        });
                      },
                    ),
                  ],
                ),
              ),
              // カレンダー表示
              Expanded(
                child: Stack(
                  children: [
                    // 背景画像
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/penguin_flower.png',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return const SizedBox(); // 画像が読み込めない場合は何も表示しない
                        },
                      ),
                    ),
                    // カレンダー
                    _buildCalendar(_selectedMonth, appData),
                  ],
                ),
              ),
              // バナー広告（プレミアムユーザーは非表示）
              if (_isBannerAdReady && _bannerAd != null && !PremiumService().isPremium)
                Container(
                  alignment: Alignment.center,
                  width: double.infinity,
                  height: _bannerAd!.size.height.toDouble(),
                  child: AdWidget(ad: _bannerAd!),
                ),
            ],
          ),
          // 「今日のいいこと」ボタン（50px左に移動、50px上に移動）
          Positioned(
            bottom: 66, // 16 + 50 = 66px（元の位置から50px上）
            right: 66, // 16 + 50 = 66px（元の位置から50px左）
            child: _buildGoodThingButtonForStack(),
          ),
        ],
      ),
    );
  }

  Widget _buildPregnancyInfo() {
    final appData = AppData();
    final profile = appData.userProfile;
    final currentWeek = profile?.getCurrentPregnancyWeek();
    final advice = PregnancyAdvice.getAdviceForWeek(currentWeek);

    if (currentWeek == null) {
      // 週数が設定されていない場合
      return Card(
        margin: const EdgeInsets.all(16),
        color: Colors.pink.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.person_outline, color: Colors.pink.shade700),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '初めまして',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFC4A7F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '最初にあなたのプロフィールを設定してください',
                      style: TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const ProfileScreen()),
                  ).then((_) => setState(() {}));
                },
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFFC4A7F),
                ),
                child: const Text('設定'),
              ),
            ],
          ),
        ),
      );
    }

    // 週数とアドバイスを表示
    return Column(
      children: [
        // 週数表示
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          color: Colors.pink.shade50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite, color: Colors.pink, size: 20),
              const SizedBox(width: 8),
              Text(
                '妊娠${currentWeek}週目',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.pink.shade700,
                ),
              ),
              if (advice != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => _showPregnancyAdvicePopup(advice),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.pink.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${advice.period}のポイント',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.pink.shade800,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void _showPregnancyAdvicePopup(PregnancyAdvice advice) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: advice.color,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    color: Colors.amber.shade700,
                    size: 28,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      advice.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                advice.description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'ポイント',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              ...advice.tips.map((tip) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 20,
                        color: Colors.green,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tip,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.pink.shade400,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: const Text('閉じる'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(DateTime month, AppData appData) {
    final firstDay = DateTime(month.year, month.month, 1);
    final lastDay = DateTime(month.year, month.month + 1, 0);
    final firstDayOfWeek = firstDay.weekday; // 1=月曜日, 7=日曜日
    
    // 週の開始を日曜日に調整
    final startOffset = firstDayOfWeek == 7 ? 0 : firstDayOfWeek;
    
    final List<Widget> dayWidgets = [];
    
    // 曜日ヘッダー
    final weekDays = ['日', '月', '火', '水', '木', '金', '土'];
    for (var day in weekDays) {
      dayWidgets.add(
        Container(
          padding: const EdgeInsets.all(8),
          child: Center(
            child: Text(
              day,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
        ),
      );
    }
    
    // 空白セル（月初めまでの空白）
    for (int i = 0; i < startOffset; i++) {
      dayWidgets.add(const SizedBox());
    }
    
    // 日付セル
    for (int day = 1; day <= lastDay.day; day++) {
      final date = DateTime(month.year, month.month, day);
      final hasEntry = appData.hasEntryForDate(date);
      final healthStatus = appData.getHealthStatusForDate(date);
      final checkups = appData.getCheckupsForDate(date);
      final isToday = date.year == DateTime.now().year &&
          date.month == DateTime.now().month &&
          date.day == DateTime.now().day;
      
      // 体調の色を取得
      Color conditionColor = Colors.black87;
      if (healthStatus != null) {
        switch (healthStatus.conditionIcon) {
          case '元気':
            conditionColor = Colors.green;
            break;
          case 'まあまあ':
            conditionColor = Colors.orange;
            break;
          case 'つらい':
            conditionColor = Colors.red;
            break;
          default:
            conditionColor = Colors.black87;
        }
      }
      
      // 気持ちの色を取得
      Color? moodColor;
      if (healthStatus?.mood != null) {
        switch (healthStatus!.mood) {
          case 'ニコニコ':
            moodColor = Colors.pink.shade400;
            break;
          case 'スッキリ':
            moodColor = Colors.green.shade400;
            break;
          case 'シクシク':
            moodColor = Colors.blue.shade400;
            break;
          case 'モヤモヤ':
            moodColor = Colors.purple.shade400;
            break;
        }
      }
      
      dayWidgets.add(
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => EntryDetailScreen(selectedDate: date),
              ),
            ).then((_) => setState(() {})); // 戻ってきたら更新
          },
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isToday
                  ? Colors.pink.shade300
                  : Colors.pink.shade50,
              shape: BoxShape.circle,
              border: isToday
                  ? Border.all(
                      color: Colors.pink.shade700,
                      width: 2,
                    )
                  : null,
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                      color: conditionColor,
                    ),
                  ),
                  if (checkups.isNotEmpty)
                    Icon(
                      Icons.local_hospital,
                      size: 12,
                      color: Colors.blue.shade700,
                    ),
                  if (moodColor != null)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: moodColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    
    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
      ),
      itemCount: dayWidgets.length,
      itemBuilder: (context, index) => dayWidgets[index],
    );
  }

  Widget _buildGoodThingButtonForStack() {
    // 画面幅の3分の2を計算（MediaQueryを使用）、80%のサイズに調整
    final screenWidth = MediaQuery.of(context).size.width;
    final buttonWidth = screenWidth * 2 / 3 * 0.8;
    
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _floatAnimation.value),
          child: Transform.rotate(
            angle: _rotateAnimation.value,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: _showGoodThingMessage,
        child: Image.asset(
          'assets/images/fukidashi.png',
          width: buttonWidth,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            // 画像が読み込めない場合のフォールバック
            return Container(
              width: buttonWidth,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.pink.shade300,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pink.shade200.withValues(alpha: 0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.favorite,
                    color: Colors.white,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    '今日のいいこと',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildGoodThingButton() {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 画面幅の3分の2を計算
        final buttonWidth = constraints.maxWidth * 2 / 3;
        
        return Align(
          alignment: Alignment.bottomRight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 16, right: 16),
            child: AnimatedBuilder(
              animation: _animationController,
              builder: (context, child) {
                return Transform.translate(
                  offset: Offset(0, _floatAnimation.value),
                  child: Transform.rotate(
                    angle: _rotateAnimation.value,
                    child: child,
                  ),
                );
              },
              child: GestureDetector(
                onTap: _showGoodThingMessage,
                child: Image.asset(
                  'assets/images/fukidashi.png',
                  width: buttonWidth,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    // 画像が読み込めない場合のフォールバック
                    return Container(
                      width: buttonWidth,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.pink.shade300,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.pink.shade200.withValues(alpha: 0.5),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.favorite,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            '今日のいいこと',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showGoodThingMessage() {
    final message = EncouragingMessages.getRandomMessage();

    // 誕生日から星座情報を取得
    final appData = AppData();
    final profile = appData.userProfile;
    final zodiacInfo = ZodiacUtils.getZodiacFromBirthday(profile?.birthday);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.pink.shade50,
                Colors.pink.shade100,
              ],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.favorite,
                color: Colors.pink.shade400,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                '今日のいいこと',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.pink.shade700,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
              // 星座占い情報を表示
              if (zodiacInfo != null) ...[
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.pink.shade200,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            zodiacInfo.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${zodiacInfo.name}の今日の運勢',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.pink.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.pink.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.palette,
                                    color: Colors.pink,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'ラッキー\nカラー',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    zodiacInfo.luckyColor,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.pink.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.pink.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.star,
                                    color: Colors.pink,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'ラッキー\nアイテム',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    zodiacInfo.luckyItem,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.pink.shade700,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.pink.shade400,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: const Text('Good Luck!'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


