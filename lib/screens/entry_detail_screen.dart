import 'dart:io';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import '../models/food_entry.dart';
import '../models/food_calorie.dart';
import '../main.dart';
import '../services/premium_service.dart';
import 'premium_screen.dart';

// 小数点を含む数値入力用のフォーマッター
class DecimalTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    
    // 空文字列は許可
    if (text.isEmpty) {
      return newValue;
    }
    
    // 数値と小数点のみを許可（小数点は1つのみ）
    final regex = RegExp(r'^\d*\.?\d*$');
    if (regex.hasMatch(text)) {
      // 小数点が複数ある場合は、最初の小数点のみを許可
      final dotCount = '.'.allMatches(text).length;
      if (dotCount <= 1) {
        return newValue;
      }
    }
    
    // 無効な入力の場合は古い値を返す
    return oldValue;
  }
}

class EntryDetailScreen extends StatefulWidget {
  final DateTime selectedDate;

  const EntryDetailScreen({
    super.key,
    required this.selectedDate,
  });

  @override
  State<EntryDetailScreen> createState() => _EntryDetailScreenState();
}

class _EntryDetailScreenState extends State<EntryDetailScreen> with SingleTickerProviderStateMixin {
  final appData = AppData();
  List<FoodEntry> _entriesForDate = [];
  final _weightController = TextEditingController();
  double? _currentWeight;
  final _temperatureController = TextEditingController();
  double? _currentTemperature;
  HealthStatus? _currentHealthStatus;
  final _healthMemoController = TextEditingController();
  bool _isEditingHealthStatus = false;
  late AnimationController _penguinAnimationController;
  late Animation<double> _penguinAnimation;
  late Animation<double> _penguinRotateAnimation;

  @override
  void initState() {
    super.initState();
    _loadEntries();
    _loadWeight();
    _loadTemperature();
    _loadHealthStatus();
    
    // ペンギンのアニメーションを初期化（0.6倍速：4秒 / 0.6 = 約6.67秒）
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 6667),
      vsync: this,
    );
    
    // 右から左に横切るアニメーション（0.0から1.0の範囲）
    _penguinAnimation = Tween<double>(
      begin: 0.0,  // 開始位置（右端）
      end: 1.0,    // 終了位置（左端の外）
    ).animate(CurvedAnimation(
      parent: _penguinAnimationController,
      curve: Curves.linear,
    ));
    
    // Z軸の回転アニメーション（歩いているような左右の揺れ）
    // -0.15ラジアンから+0.15ラジアン（約-8.6度から+8.6度）まで
    _penguinRotateAnimation = Tween<double>(
      begin: -0.15,
      end: 0.15,
    ).animate(CurvedAnimation(
      parent: _penguinAnimationController,
      curve: Curves.easeInOut,
    ));
    
    // アニメーションを開始（1回だけ実行）
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        _penguinAnimationController.reset();
        _penguinAnimationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _weightController.dispose();
    _temperatureController.dispose();
    _healthMemoController.dispose();
    _penguinAnimationController.dispose();
    super.dispose();
  }

  void _loadEntries() {
    setState(() {
      _entriesForDate = appData.getEntriesForDate(widget.selectedDate);
      
      // mealTypeの優先順位を定義（朝食→昼食→夕食→間食→その他→null）
      int getMealTypeOrder(String? mealType) {
        switch (mealType) {
          case '朝食':
            return 1;
          case '昼食':
            return 2;
          case '夕食':
            return 3;
          case '間食':
            return 4;
          case 'その他':
            return 5;
          default:
            return 6; // nullの場合は最後
        }
      }
      
      // ソート：時間順 → mealType順 → ID順
      _entriesForDate.sort((a, b) {
        // 1. 両方mealTimeがある場合：時間順
        if (a.mealTime != null && b.mealTime != null) {
          return a.mealTime!.compareTo(b.mealTime!);
        }
        
        // 2. 片方だけmealTimeがある場合：mealTimeがある方を先に
        if (a.mealTime != null && b.mealTime == null) return -1;
        if (a.mealTime == null && b.mealTime != null) return 1;
        
        // 3. 両方mealTimeがない場合：mealType順
        final aTypeOrder = getMealTypeOrder(a.mealType);
        final bTypeOrder = getMealTypeOrder(b.mealType);
        if (aTypeOrder != bTypeOrder) {
          return aTypeOrder.compareTo(bTypeOrder);
        }
        
        // 4. mealTypeも同じ場合：ID順（入力順）
        return a.id.compareTo(b.id);
      });
    });
  }

  void _loadWeight() {
    setState(() {
      _currentWeight = appData.getWeightForDate(widget.selectedDate);
      _weightController.text = _currentWeight?.toString() ?? '';
    });
  }

  void _loadTemperature() {
    setState(() {
      _currentTemperature = appData.getTemperatureForDate(widget.selectedDate);
      _temperatureController.text = _currentTemperature?.toString() ?? '';
    });
  }

  void _loadHealthStatus() {
    setState(() {
      _currentHealthStatus = appData.getHealthStatusForDate(widget.selectedDate);
      _healthMemoController.text = _currentHealthStatus?.memo ?? '';
      // 保存済みの場合は編集モードをオフ、未保存の場合は編集モードをオン
      _isEditingHealthStatus = _currentHealthStatus == null;
    });
  }

  Future<void> _saveHealthStatus() async {
    final selectedCondition = _currentHealthStatus?.conditionIcon ?? '元気';
    final selectedSymptoms = _currentHealthStatus?.symptoms ?? [];
    final selectedMood = _currentHealthStatus?.mood;
    final memo = _healthMemoController.text.trim().isEmpty
        ? null
        : _healthMemoController.text.trim();

    final healthStatus = HealthStatus(
      conditionIcon: selectedCondition,
      symptoms: selectedSymptoms,
      memo: memo,
      mood: selectedMood,
    );

    await appData.setHealthStatusForDate(widget.selectedDate, healthStatus);
    setState(() {
      _currentHealthStatus = healthStatus;
      _isEditingHealthStatus = false; // 保存後は編集モードをオフ
    });

    // キーボードを閉じる
    FocusScope.of(context).unfocus();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('体調メモを保存しました')),
    );
  }

  Widget _buildCheckupSection() {
    final checkups = appData.getCheckupsForDate(widget.selectedDate);
    final tomorrow = widget.selectedDate.add(const Duration(days: 1));
    final tomorrowCheckups = appData.getCheckupsForDate(tomorrow);
    
    // 今日の健診予定がある場合
    if (checkups.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.blue.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.local_hospital, color: Colors.blue.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '今日は検診の予定があります',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade700,
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    // 明日の健診予定がある場合
    if (tomorrowCheckups.isNotEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.orange.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.orange.shade200),
        ),
        child: Row(
          children: [
            Icon(Icons.local_hospital, color: Colors.orange.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '明日は検診の予定があります',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
            ),
          ],
        ),
      );
    }
    
    // 健診予定がない場合は何も表示しない
    return const SizedBox.shrink();
  }

  Widget _buildConditionButton(String label, IconData icon, Color color) {
    final isSelected = _currentHealthStatus?.conditionIcon == label;
    return OutlinedButton(
      onPressed: () {
        setState(() {
          _currentHealthStatus = HealthStatus(
            conditionIcon: label,
            symptoms: _currentHealthStatus?.symptoms ?? [],
            memo: _currentHealthStatus?.memo,
            mood: _currentHealthStatus?.mood,
          );
        });
      },
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected ? color.withValues(alpha: 0.2) : null,
        side: BorderSide(
          color: isSelected ? color : Colors.grey,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: isSelected ? color : Colors.grey),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isSelected ? color : Colors.grey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoodButton(String label, Color color, String moodValue) {
    final isSelected = _currentHealthStatus?.mood == moodValue;
    return Expanded(
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            _currentHealthStatus = HealthStatus(
              conditionIcon: _currentHealthStatus?.conditionIcon ?? '元気',
              symptoms: _currentHealthStatus?.symptoms ?? [],
              memo: _currentHealthStatus?.memo,
              mood: moodValue,
            );
          });
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: isSelected ? color.withValues(alpha: 0.2) : null,
          side: BorderSide(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.favorite,
              color: isSelected ? color : Colors.grey.shade400,
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey.shade600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSymptomsDropdown() {
    final symptomsList = [
      '胃のムカつき',
      '頭痛',
      '眠気',
      'だるさ',
      'むくみ',
      '腰痛',
      '便秘',
      '下痢',
      '吐き気',
      '食欲不振',
      '食欲増進',
      '胸やけ',
      '頻尿',
      '不眠',
      'その他',
    ];

    final selectedSymptoms = _currentHealthStatus?.symptoms ?? [];

    // 編集モードでない場合（保存済み）は、選択された症状だけを表示
    if (!_isEditingHealthStatus && selectedSymptoms.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: selectedSymptoms.map((symptom) {
              return Chip(
                label: Text(symptom, style: const TextStyle(fontSize: 12)),
                onDeleted: () {
                  setState(() {
                    final currentSymptoms = List<String>.from(selectedSymptoms);
                    currentSymptoms.remove(symptom);
                    _currentHealthStatus = HealthStatus(
                      conditionIcon: _currentHealthStatus?.conditionIcon ?? '元気',
                      symptoms: currentSymptoms,
                      memo: _currentHealthStatus?.memo,
                      mood: _currentHealthStatus?.mood,
                    );
                    // 症状を削除したら編集モードに戻す
                    _isEditingHealthStatus = true;
                  });
                },
                deleteIcon: const Icon(Icons.close, size: 16),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              setState(() {
                _isEditingHealthStatus = true;
              });
            },
            icon: const Icon(Icons.edit, size: 16),
            label: const Text('症状を編集'),
          ),
        ],
      );
    }

    // 編集モードの場合、すべての症状をFilterChipで表示
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: symptomsList.map((symptom) {
            final isSelected = selectedSymptoms.contains(symptom);
            return FilterChip(
              label: Text(symptom),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  final currentSymptoms = List<String>.from(selectedSymptoms);
                  if (selected) {
                    if (!currentSymptoms.contains(symptom)) {
                      currentSymptoms.add(symptom);
                    }
                  } else {
                    currentSymptoms.remove(symptom);
                  }
                  _currentHealthStatus = HealthStatus(
                    conditionIcon: _currentHealthStatus?.conditionIcon ?? '元気',
                    symptoms: currentSymptoms,
                    memo: _currentHealthStatus?.memo,
                    mood: _currentHealthStatus?.mood,
                  );
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  // 体重選択ダイアログを表示
  Future<void> _showWeightPicker() async {
    final currentValue = _currentWeight ?? 60.0;
    final integerPart = currentValue.floor();
    final decimalPart = ((currentValue - integerPart) * 10).round();
    
    int selectedInteger = integerPart.clamp(30, 150);
    int selectedDecimal = decimalPart.clamp(0, 9);
    
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _NumberPickerDialog(
        title: '体重を選択',
        unit: 'kg',
        minInteger: 30,
        maxInteger: 150,
        initialInteger: selectedInteger,
        initialDecimal: selectedDecimal,
      ),
    );
    
    if (result != null) {
      final value = result['integer']! + result['decimal']! / 10.0;
      _weightController.text = value.toStringAsFixed(1);
      _saveWeight();
    }
  }

  // 体温選択ダイアログを表示
  Future<void> _showTemperaturePicker() async {
    final currentValue = _currentTemperature ?? 36.5;
    final integerPart = currentValue.floor();
    final decimalPart = ((currentValue - integerPart) * 10).round();
    
    int selectedInteger = integerPart.clamp(35, 43);
    int selectedDecimal = decimalPart.clamp(0, 9);
    
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _NumberPickerDialog(
        title: '体温を選択',
        unit: '℃',
        minInteger: 35,
        maxInteger: 43,
        initialInteger: selectedInteger,
        initialDecimal: selectedDecimal,
      ),
    );
    
    if (result != null) {
      final value = result['integer']! + result['decimal']! / 10.0;
      _temperatureController.text = value.toStringAsFixed(1);
      _saveTemperature();
    }
  }

  Future<void> _saveWeight() async {
    final weight = _weightController.text.trim().isEmpty
        ? null
        : double.tryParse(_weightController.text.trim());
    
    await appData.setWeightForDate(widget.selectedDate, weight);
    setState(() {
      _currentWeight = weight;
    });
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('体重を保存しました')),
      );
    }
  }

  Future<void> _saveTemperature() async {
    final temperature = _temperatureController.text.trim().isEmpty
        ? null
        : double.tryParse(_temperatureController.text.trim());
    
    await appData.setTemperatureForDate(widget.selectedDate, temperature);
    setState(() {
      _currentTemperature = temperature;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('体温を保存しました')),
    );
  }

  // 写真をフルスクリーンで表示
  void _showFullScreenImage(BuildContext context, List<String> photoPaths, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenImageViewer(
          photoPaths: photoPaths,
          initialIndex: initialIndex,
        ),
        fullscreenDialog: true,
      ),
    );
  }

  Future<void> _addEntry() async {
    // 食事記録の制限チェック（4つ目を追加しようとした時）
    final premiumService = PremiumService();
    final todayEntries = appData.getEntriesForDate(widget.selectedDate);
    final currentMealCount = todayEntries.length;
    
    if (!premiumService.canAddMeal(widget.selectedDate, currentMealCount)) {
      // 無料版で1日3食の制限に達している（4食目を追加しようとした時）
      if (context.mounted) {
        _showUpgradeDialog(
          context,
          '食事記録の制限',
          '無料版では1日3食まで記録できます。\nプレミアム版にアップグレードすると、無制限に記録できます。',
        );
      }
      return;
    }
    
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddEntryScreen(selectedDate: widget.selectedDate),
      ),
    );
    
    // 戻り値に関係なく、常にエントリーを再読み込み
    // （保存成功時だけでなく、キャンセル時も最新の状態を反映）
    _loadEntries();
  }

  // アップグレードダイアログを表示
  void _showUpgradeDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PremiumScreen()),
              );
            },
            child: const Text('プレミアム版を見る'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(DateFormat('yyyy年MM月dd日').format(widget.selectedDate)),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            // 体重・体温入力セクション
            Card(
              color: Colors.pink.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '体重・体温',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 体重入力
                    InkWell(
                      onTap: _showWeightPicker,
                      child: TextField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: '体重（kg）',
                          hintText: 'タップして選択',
                          border: OutlineInputBorder(),
                          suffixText: 'kg',
                        ),
                        readOnly: true,
                        enabled: true,
                        onTap: _showWeightPicker,
                      ),
                    ),
                    if (_currentWeight != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '記録済み: ${_currentWeight!.toStringAsFixed(1)} kg',
                          style: TextStyle(
                            color: Colors.pink.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    // 体温入力
                    InkWell(
                      onTap: _showTemperaturePicker,
                      child: TextField(
                        controller: _temperatureController,
                        decoration: const InputDecoration(
                          labelText: '体温（℃）',
                          hintText: 'タップして選択',
                          border: OutlineInputBorder(),
                          suffixText: '℃',
                        ),
                        readOnly: true,
                        enabled: true,
                        onTap: _showTemperaturePicker,
                      ),
                    ),
                    if (_currentTemperature != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          '記録済み: ${_currentTemperature!.toStringAsFixed(1)} ℃',
                          style: TextStyle(
                            color: Colors.pink.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // 健診予定セクション
            _buildCheckupSection(),
            const SizedBox(height: 16),
            
            // 食事記録セクション
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '食事記録',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Builder(
                  builder: (context) {
                    final premiumService = PremiumService();
                    final isPremium = premiumService.isPremium;
                    final mealCount = _entriesForDate.length;
                    final maxMeals = isPremium ? null : 3;
                    
                    if (!isPremium && maxMeals != null) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: mealCount >= maxMeals 
                              ? Colors.orange.shade200 
                              : Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$mealCount / $maxMeals',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: mealCount >= maxMeals 
                                ? Colors.orange.shade900 
                                : Colors.orange.shade700,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            _entriesForDate.isEmpty
                ? Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.restaurant_menu,
                            size: 48,
                            color: Colors.grey,
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'この日の食事記録はありません',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            '右下のボタンから記録を追加してください',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _entriesForDate.length,
                    itemBuilder: (context, index) {
                final entry = _entriesForDate[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 写真表示
                      if (entry.photoPaths.isNotEmpty)
                        SizedBox(
                          height: 200,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: entry.photoPaths.length,
                            itemBuilder: (context, photoIndex) {
                              return GestureDetector(
                                onTap: () => _showFullScreenImage(context, entry.photoPaths, photoIndex),
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Stack(
                                      children: [
                                        Image.file(
                                          File(entry.photoPaths[photoIndex]),
                                          width: 200,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Container(
                                              width: 200,
                                              color: Colors.grey.shade300,
                                              child: const Icon(Icons.error),
                                            );
                                          },
                                        ),
                                        // タップ可能であることを示すアイコン
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withOpacity(0.5),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Icon(
                                              Icons.zoom_in,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      // 記録情報
                      ListTile(
                        leading: const Icon(Icons.restaurant, color: Colors.pink),
                        title: Text(
                          entry.foodName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (entry.mealType != null)
                              Text('${entry.mealType}'),
                            if (entry.mealTime != null)
                              Text(
                                DateFormat('HH:mm').format(entry.mealTime!),
                                style: const TextStyle(fontSize: 12),
                              ),
                            if (entry.memo != null && entry.memo!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  entry.memo!,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            if (entry.calories != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.local_fire_department, size: 16, color: Colors.orange),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${entry.calories!.toStringAsFixed(0)} kcal',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.orange,
                                      ),
                                    ),
                                    if (entry.portionSize != null)
                                      Text(
                                        ' (${entry.portionSize})',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                  ],
                                ),
                              ),
                            if (entry.tags.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: entry.tags.map((tag) {
                                    return Chip(
                                      label: Text(
                                        tag,
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                      padding: EdgeInsets.zero,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    );
                                  }).toList(),
                                ),
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => AddEntryScreen(
                                      selectedDate: widget.selectedDate,
                                      entryToEdit: entry,
                                    ),
                                  ),
                                );
                                if (result == true) {
                                  _loadEntries();
                                }
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: const Text('削除'),
                                    content: const Text('この記録を削除しますか？'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text('キャンセル'),
                                      ),
                                      TextButton(
                                        onPressed: () async {
                                          await appData.deleteFoodEntry(entry.id);
                                          if (context.mounted) {
                                            Navigator.pop(context);
                                            _loadEntries();
                                          }
                                        },
                                        child: const Text('削除'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
                    },
                  ),
            const SizedBox(height: 16),
            
            // 体調メモセクション
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '体調メモ',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // 体調アイコン選択
                    const Text(
                      '体調',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildConditionButton('元気', Icons.sentiment_very_satisfied, Colors.green),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildConditionButton('まあまあ', Icons.sentiment_neutral, Colors.orange),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildConditionButton('つらい', Icons.sentiment_very_dissatisfied, Colors.red),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // 今日の気持ち
                    const Text(
                      '今日の気持ち',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildMoodButton('ニコニコ', Colors.pink.shade400, 'ニコニコ'),
                        const SizedBox(width: 8),
                        _buildMoodButton('スッキリ', Colors.green.shade400, 'スッキリ'),
                        const SizedBox(width: 8),
                        _buildMoodButton('シクシク', Colors.blue.shade400, 'シクシク'),
                        const SizedBox(width: 8),
                        _buildMoodButton('モヤモヤ', Colors.purple.shade400, 'モヤモヤ'),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // 妊娠特有の症状
                    const Text(
                      '妊娠特有の症状',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    _buildSymptomsDropdown(),
                    const SizedBox(height: 16),
                    
                    // 自由記入メモ
                    TextField(
                      controller: _healthMemoController,
                      decoration: const InputDecoration(
                        labelText: 'メモ（自由記入）',
                        hintText: '体調や気分などを自由に記入してください',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 12),
                    
                    // 保存ボタン
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _saveHealthStatus,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('体調メモを保存'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
          // ペンギンのアニメーション（右から左に横切る）
          AnimatedBuilder(
            animation: _penguinAnimationController,
            builder: (context, child) {
              final screenSize = MediaQuery.of(context).size;
              final screenWidth = screenSize.width;
              final screenHeight = screenSize.height;
              final imageWidth = 100.0; // 画像の幅（調整可能）
              
              // 右端（画面幅+画像幅）から左端の外（-画像幅）まで
              // _penguinAnimation.value は 0.0（右端）から 1.0（左端の外）まで
              final startX = screenWidth + imageWidth;
              final endX = -imageWidth;
              final xPosition = startX + (endX - startX) * _penguinAnimation.value;
              final yPosition = screenHeight * 0.4; // 画面の上から40%の位置
              
              // 歩いているような左右の揺れ（sin波を使用）
              // アニメーションの進行度に応じて、周期的に左右に揺れる
              final progress = _penguinAnimation.value;
              // sin波を使って周期的な揺れを作る（約8回揺れる）
              // 進行度に応じて振幅を調整（中央で最大、両端で0）
              final amplitude = (1.0 - (progress * 2.0 - 1.0).abs());
              final rotateAngle = 0.15 * amplitude * math.sin(progress * math.pi * 8);
              
              return Positioned(
                left: xPosition,
                top: yPosition,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: rotateAngle,
                    child: Image.asset(
                      'assets/images/penguin_right.png',
                      width: imageWidth,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: _addEntry,
            icon: const Icon(Icons.add, size: 20),
            label: const Text('食事を記録'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              backgroundColor: Colors.pink,
              foregroundColor: Colors.white,
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
      ),
    );
  }
}

// 食事記録を追加・編集する画面
class AddEntryScreen extends StatefulWidget {
  final DateTime selectedDate;
  final FoodEntry? entryToEdit;

  const AddEntryScreen({
    super.key,
    required this.selectedDate,
    this.entryToEdit,
  });

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  static const int _maxPhotos = 5; // 写真の最大枚数
  
  final _foodNameController = TextEditingController();
  final _memoController = TextEditingController();
  final _tagController = TextEditingController();
  DateTime? _selectedMealTime;
  String? _selectedMealType;
  final List<String> _mealTypes = ['朝食', '昼食', '夕食', '間食', 'その他'];
  final ImagePicker _picker = ImagePicker();
  List<String> _photoPaths = [];
  List<String> _tags = [];
  PortionSize? _selectedPortionSize;
  double? _calculatedCalories;
  bool _isSaving = false; // 保存中フラグ
  Timer? _safetyCheckTimer; // 安全チェック用のタイマー
  Set<String> _checkedSafetyKeywords = {}; // 既にアラートを表示した食材キーワード（重複チェック防止用）

  @override
  void initState() {
    super.initState();
    _foodNameController.addListener(_calculateCalories);
    
    // 編集モードの場合、既存のデータを読み込む
    if (widget.entryToEdit != null) {
      final entry = widget.entryToEdit!;
      _foodNameController.text = entry.foodName;
      _memoController.text = entry.memo ?? '';
      _selectedMealTime = entry.mealTime;
      _selectedMealType = entry.mealType;
      _photoPaths = List.from(entry.photoPaths);
      // 編集時は既存のタグを使用（自動生成しない）
      _tags = List.from(entry.tags);
      _calculatedCalories = entry.calories;
      
      // 分量を復元
      if (entry.portionSize != null) {
        _selectedPortionSize = PortionSize.values.firstWhere(
          (size) => size.label == entry.portionSize,
          orElse: () => PortionSize.normal,
        );
      }
      
      // カロリーを再計算
      _calculateCalories();
    } else {
      // 新規作成時は食べ物名から自動的にタグを生成
      _foodNameController.addListener(() {
        _updateTagsFromFoodName(_foodNameController.text);
      });
    }
  }

  @override
  void dispose() {
    _foodNameController.removeListener(_calculateCalories);
    _foodNameController.dispose();
    _memoController.dispose();
    _tagController.dispose();
    _safetyCheckTimer?.cancel();
    super.dispose();
  }

  // 食べ物名からタグを自動生成
  List<String> _generateTagsFromFoodName(String foodName) {
    final lowerFoodName = foodName.toLowerCase();
    final tags = <String>{};

    // スペースや区切り文字で分割して、それぞれを解析
    final foodItems = lowerFoodName.split(RegExp(r'[\s　、,]+'));

    for (var item in foodItems) {
      item = item.trim();
      if (item.isEmpty) continue;

      // エイリアスを適用（表記の揺らぎを統一）
      final normalizedItem = FoodCalorieDictionary.resolveAlias(item);
      
      // デバッグ用（開発モードのみ）
      if (kDebugMode) {
        debugPrint('タグ生成デバッグ: item=$item, normalizedItem=$normalizedItem');
      }

      // 複合的な料理名とタグのマッピング（優先度が高い順にチェック）
      final complexDishes = {
        // 餃子系（肉, 野菜, 炭水化物）
        '餃子': ['炭水化物', '肉', '野菜'],
        'シュウマイ': ['野菜', '肉', '炭水化物'],

        // チャーハン系（肉, 野菜, 炭水化物, 卵）
        'チャーハン': ['卵', '炭水化物', '肉', '野菜'],
        'ピラフ': ['炭水化物', '肉', '野菜'],

        // ハンバーグ系（肉, 野菜, 炭水化物）
        'ハンバーグ': ['肉', '野菜'],
        'ハンバーガー': ['炭水化物', '肉', '野菜'],

        // 親子丼系（肉, 野菜, 炭水化物, 魚, 卵）
        '親子丼': ['卵', '炭水化物', '肉'],
        'カツ丼': ['卵', '炭水化物', '肉', '野菜'],
        '天ぷら': ['炭水化物', '野菜', '魚'],
        'とんかつ': ['炭水化物', '肉'],

        // カレー系（肉, 野菜, 炭水化物）
        'カレー': ['炭水化物', '肉', '野菜'],
        'カレーライス': ['炭水化物', '肉', '野菜'],
        'ドライカレー': ['炭水化物', '肉', '野菜'],

        // ラーメン系（肉, 野菜, 炭水化物）
        'ラーメン': ['炭水化物', '肉', '野菜'],
        'つけ麺': ['炭水化物'],
        '冷やし中華': ['炭水化物'],
        '味噌ラーメン': ['炭水化物', '肉', '野菜', '豆類'],
        '醤油ラーメン': ['炭水化物'],
        '塩ラーメン': ['炭水化物'],
        '豚骨ラーメン': ['炭水化物', '肉'],
        'チャーシュー麺': ['炭水化物', '肉'],

        // うどん・そば系（炭水化物, 豆類）
        'うどん': ['炭水化物'],
        'かけうどん': ['炭水化物'],
        'きつねうどん': ['炭水化物', '豆類'],
        '天ぷらうどん': ['炭水化物', '野菜', '魚'],
        'カレーうどん': ['炭水化物', '肉', '野菜'],
        '月見うどん': ['炭水化物', '卵'],
        '鍋焼きうどん': ['炭水化物', '肉', '野菜', '卵'],
        'そば': ['炭水化物'],
        'かけそば': ['炭水化物'],
        '天ぷらそば': ['炭水化物', '野菜', '魚'],
        'きつねそば': ['炭水化物', '豆類'],
        'もりそば': ['炭水化物'],
        'ざるそば': ['炭水化物'],
        '五目そば': ['炭水化物', '野菜'],
        '五目うどん': ['炭水化物', '野菜'],
        '焼きそば': ['炭水化物'],

        // パスタ系（肉, 炭水化物, 卵, 乳製品）
        'パスタ': ['炭水化物'],
        'カルボナーラ': ['炭水化物', '卵', '肉', '乳製品'],
        'ペペロンチーノ': ['炭水化物'],
        'ミートソース': ['野菜', '肉'],
        'ナポリタン': ['炭水化物', '肉', '野菜'],
        '明太子パスタ': ['炭水化物', '魚'],
        'たらこパスタ': ['炭水化物', '魚'],
        'バジルパスタ': ['炭水化物', '野菜'],
        'ジェノベーゼ': ['炭水化物', '野菜'],
        'ボンゴレ': ['炭水化物', '魚'],
        'ボンゴレビアンコ': ['炭水化物', '魚'],
        'クリームパスタ': ['炭水化物', '野菜', '乳製品'],
        '和風パスタ': ['炭水化物'],

        // オムライス系（炭水化物, 卵）
        'オムライス': ['炭水化物', '卵'],
        'オムレツ': ['卵'],

        // トースト系（炭水化物, 卵, 乳製品）
        'フレンチトースト': ['乳製品', '卵', '炭水化物', '糖質'],

        // サンドイッチ系（炭水化物）
        'サンドイッチ': ['炭水化物'],

        // ピザ系（肉, 野菜, 炭水化物）
        'ピザ': ['炭水化物', '肉', '野菜'],

        // 寿司系（炭水化物, 魚）
        '寿司': ['炭水化物', '魚'],
        'ちらし寿司': ['炭水化物', '魚'],
        '海鮮丼': ['炭水化物', '魚'],

        // 丼物系（肉, 野菜, 炭水化物, 魚）
        '牛丼': ['炭水化物', '肉', '野菜'],
        '豚丼': ['炭水化物', '肉', '野菜'],
        'うな重': ['炭水化物', '魚'],
        '鰻重': ['炭水化物', '魚'],
        '天丼': ['炭水化物', '野菜', '魚'],
        '鉄火丼': ['炭水化物', '魚'],
        'マグロ丼': ['炭水化物', '魚'],
        '中華丼': ['炭水化物', '肉', '野菜', '魚'],
        'そぼろ丼': ['炭水化物', '肉', '卵'],
        '玉子丼': ['卵', '炭水化物'],
        'たまご丼': ['卵', '炭水化物', '野菜'],

        // 定食系（肉, 野菜, 炭水化物）
        'とんかつ定食': ['炭水化物', '肉', '野菜'],
        'から揚げ定食': ['炭水化物', '肉', '野菜'],

        // その他の複合料理（肉, 野菜）
        '肉じゃが': ['肉', '野菜'],
        'ポテトサラダ': ['野菜'],
        'コロッケ': ['肉', '野菜'],
        'メンチカツ': ['肉'],
        'エビフライ': ['魚'],
        'フライドチキン': ['肉'],
        '唐揚げ': ['肉'],
        'からあげ': ['肉'],
        'チキンカツ': ['肉'],
        'チキン南蛮': ['肉'],
        'エビチリ': ['魚'],
        '麻婆豆腐': ['豆類', '肉'],
        'マーボー豆腐': ['豆類'],
        '麻婆茄子': ['野菜', '肉'],
        '回鍋肉': ['肉'],
        '青椒肉絲': ['肉', '野菜'],
        '酢豚': ['肉', '野菜'],
        '八宝菜': ['野菜', '魚', '肉'],
        '焼売': ['炭水化物', '肉', '野菜'],
        '生姜焼き': ['肉'],
        'チキン照り焼き': ['肉'],
        '天津飯': ['炭水化物', '卵'],
        'お好み焼き': ['卵', '炭水化物', '肉', '野菜'],
        'たこ焼き': ['炭水化物', '卵', '魚', '野菜'],
        'もんじゃ焼き': ['野菜', '炭水化物', '肉'],
        // デザート・スイーツ類
        'クレープ': ['炭水化物', '糖質', '卵'],
        'パンケーキ': ['炭水化物', '糖質', '卵'],
        'ティラミス': ['糖質', '乳製品', '卵', '炭水化物'],
        'ショートケーキ': ['糖質', '乳製品', '卵', '炭水化物'],
        'チョコケーキ': ['糖質', '卵', '炭水化物', '乳製品'],
        'モンブラン': ['糖質', '乳製品', '卵', '炭水化物'],
        'チーズケーキ': ['糖質', '乳製品', '卵', '炭水化物'],
        'クッキー': ['炭水化物', '糖質', '卵', '乳製品'],
        'パイ': ['炭水化物', '糖質', '卵', '乳製品'],
        'アップルパイ': ['炭水化物', '糖質', '卵', '乳製品'],
        'ミルフィーユ': ['炭水化物', '糖質', '卵', '乳製品'],
        'タルト': ['炭水化物', '糖質', '卵', '乳製品'],
        'プリン': ['糖質', '卵', '乳製品'],
        'ババロア': ['糖質', '卵', '乳製品'],
        'ムース': ['糖質', '卵', '乳製品'],
        'アイスクリーム': ['糖質', '卵', '乳製品'],
        'アイス': ['糖質', '卵', '乳製品'],
        'ソフトクリーム': ['糖質', '卵', '乳製品'],
        'ジェラート': ['糖質', '乳製品'],
        'シャーベット': ['糖質'],
        'ドーナツ': ['炭水化物', '糖質', '卵', '乳製品'],
        'ドーナッツ': ['炭水化物', '糖質', '卵', '乳製品'],
        'ワッフル': ['炭水化物', '糖質', '卵', '乳製品'],
        'マフィン': ['炭水化物', '糖質', '卵', '乳製品'],
        'ブラウニー': ['炭水化物', '糖質', '卵', '乳製品'],
        'シュークリーム': ['炭水化物', '糖質', '卵', '乳製品'],
        'マカロン': ['糖質', '卵'],
        'ゼリー': ['糖質'],
        'パフェ': ['糖質', '乳製品'],
        'どら焼き': ['炭水化物', '糖質', '卵'],
        '大福': ['炭水化物', '糖質'],
        'まんじゅう': ['炭水化物', '糖質'],
        'ようかん': ['糖質'],
        'きんつば': ['炭水化物', '糖質'],
        'わらび餅': ['炭水化物', '糖質'],
        'コーンフレーク': ['炭水化物', '糖質'],
        'シリアル': ['炭水化物', '糖質'],
        'グラノーラ': ['炭水化物', '糖質'],

        // コーヒー・飲み物系（乳製品を含むもの）
        'カフェオレ': ['乳製品'],
        'カフェ・オレ': ['乳製品'],
        'カプチーノ': ['乳製品'],
        'カプチノ': ['乳製品'],
        'ラテ': ['乳製品'],
        'カフェラテ': ['乳製品'],
        'ミルクコーヒー': ['乳製品'],
        'コーヒー牛乳': ['乳製品'],

        // その他のメニュー
        'BLTサンド': ['炭水化物', '肉', '野菜'],
        'あじ': ['魚'],
        'いちご': ['果物'],
        'いなり寿司': ['炭水化物', '豆類'],
        'いわし': ['魚'],
        'うなぎ丼': ['炭水化物', '魚'],
        'えのき': ['キノコ'],
        'おかゆ': ['炭水化物'],
        'おにぎり': ['炭水化物'],
        'お茶漬け': ['炭水化物'],
        'きのこ': ['キノコ'],
        'きゅうり': ['野菜'],
        'けんちん汁': ['野菜'],
        'ごはん': ['炭水化物'],
        'さば': ['魚'],
        'さば定食': ['魚', '炭水化物', '野菜'],
        'さんま': ['魚'],
        'しいたけ': ['キノコ'],
        'しゃぶしゃぶ': ['肉', '野菜'],
        'しょうが焼き': ['肉'],
        'しらす': ['魚'],
        'すき焼き': ['肉', '野菜', '卵'],
        'たら': ['魚'],
        'ちゃんこ鍋': ['魚', '野菜', '肉'],
        'つけもの': ['野菜'],
        'にぎり寿司': ['炭水化物', '魚'],
        'にんじん': ['野菜'],
        'ぶどう': ['果物'],
        'ほうれん草': ['野菜'],
        'まぐろ': ['魚'],
        'みかん': ['果物'],
        'もつ鍋': ['野菜', '肉'],
        'もやし': ['野菜'],
        'りんご': ['果物'],
        'エッグサンド': ['炭水化物', '卵'],
        'エビフライ定食': ['野菜', '炭水化物', '魚'],
        'オニオンスープ': ['野菜'],
        'キムチ鍋': ['肉', '野菜'],
        'キャベツ': ['野菜'],
        'クラムチャウダー': ['肉', '魚', '野菜', '乳製品'],
        'クリームシチュー': ['野菜', '乳製品'],
        'グリーンサラダ': ['野菜'],
        'コールスロー': ['野菜'],
        'コーンスープ': ['野菜', '乳製品'],
        'サバの味噌煮定食': ['豆類', '魚', '炭水化物'],
        'サラダ': ['野菜'],
        'サーモン': ['魚'],
        'シチュー': ['野菜', '肉'],
        'シーザーサラダ': ['野菜'],
        'シーフードピザ': ['炭水化物', '魚'],
        'スクランブルエッグ': ['卵'],
        'ソーセージ': ['肉'],
        'チキンてりやき': ['肉'],
        'チキンサンド': ['炭水化物', '肉'],
        'チキンバーガー': ['炭水化物', '肉'],
        'チーズ': ['乳製品'],
        'チーズバーガー': ['乳製品', '炭水化物', '肉', '野菜'],
        'ツナサンド': ['炭水化物', '魚'],
        'トマト': ['野菜'],
        'ハム': ['肉'],
        'ハムサンド': ['炭水化物', '肉', '野菜'],
        'ハヤシライス': ['炭水化物', '肉', '野菜'],
        'ハンバーグ定食': ['炭水化物', '肉', '野菜'],
        'バター': ['乳製品'],
        'バナナ': ['果物'],
        'パン': ['炭水化物'],
        'ビーフシチュー': ['肉', '野菜'],
        'フィッシュバーガー': ['炭水化物', '魚'],
        'フランスパン': ['炭水化物'],
        'ブロッコリー': ['野菜'],
        'ベーコン': ['肉'],
        'ペパロニ': ['肉'],
        'マカロニサラダ': ['炭水化物', '野菜'],
        'マリナーラ': ['炭水化物'],
        'マルゲリータ': ['乳製品', '炭水化物', '野菜'],
        'ミネストローネ': ['野菜'],
        'ヨーグルト': ['乳製品'],
        'レタス': ['野菜'],
        '串カツ': ['肉'],
        '刺身': ['魚'],
        '刺身定食': ['炭水化物', '魚'],
        '卵': ['卵'],
        '味噌汁': ['豆類'],
        '唐揚げ定食': ['炭水化物', '肉', '野菜'],
        '唐揚げ弁当': ['炭水化物', '肉', '野菜'],
        'からあげ弁当': ['炭水化物', '肉', '野菜'],
        '天ぷら定食': ['炭水化物', '野菜', '魚'],
        '巻き寿司': ['炭水化物', '魚'],
        '手巻き寿司': ['炭水化物', '魚'],
        '押し寿司': ['炭水化物', '魚'],
        '水炊き': ['魚', '肉', '野菜'],
        '漬物': ['野菜'],
        '焼き魚': ['魚'],
        '焼き魚定食': ['炭水化物', '魚', '野菜'],
        '焼き鳥': ['肉'],
        '焼肉': ['肉'],
        '煮魚': ['魚'],
        '牛乳': ['乳製品'],
        '牛肉': ['肉'],
        '玄米': ['炭水化物'],
        '玉ねぎ': ['野菜'],
        '生姜焼き定食': ['肉', '野菜', '炭水化物'],
        '白米': ['炭水化物'],
        '目玉焼き': ['卵'],
        '納豆': ['豆類'],
        '豆乳': ['豆類'],
        '豆腐': ['豆類'],
        '豚汁': ['肉', '野菜'],
        '豚肉': ['肉'],
        '鍋物': ['肉', '野菜'],
        '雑炊': ['炭水化物', '卵'],
        '食パン': ['炭水化物'],
        '鶏ささみ': ['肉'],
        '鶏むね肉': ['肉'],
        '鶏もも肉': ['肉'],
        '鶏肉': ['肉'],
      };

      // 複合的な料理名をチェック（正規化後の名前でチェック）
      // より長いキーを優先的にチェックするため、長さの降順でソート
      final sortedEntries = complexDishes.entries.toList()
        ..sort((a, b) => b.key.length.compareTo(a.key.length));
      
      bool foundComplexDish = false;
      for (var entry in sortedEntries) {
        final entryKeyLower = entry.key.toLowerCase();
        final normalizedLower = normalizedItem.toLowerCase();
        final itemLower = item.toLowerCase();
        
        // 完全一致を優先
        if (normalizedLower == entryKeyLower || itemLower == entryKeyLower) {
          if (kDebugMode) {
            debugPrint('タグ生成: 完全一致 - $item → ${entry.key}: ${entry.value}');
          }
          tags.addAll(entry.value);
          foundComplexDish = true;
          break;
        }
        
        // 部分一致（より長いキーを優先）
        if (normalizedLower.contains(entryKeyLower) || 
            itemLower.contains(entryKeyLower)) {
          if (kDebugMode) {
            debugPrint('タグ生成: 部分一致 - $item → ${entry.key}: ${entry.value}');
          }
          tags.addAll(entry.value);
          foundComplexDish = true;
          break;
        }
      }

      // 複合的な料理名が見つからない場合、個別の食材をチェック
      if (!foundComplexDish) {
        // 炭水化物系
        if (item.contains('ごはん') || item.contains('ご飯') || 
            item.contains('米') || item.contains('ライス') ||
            item.contains('パン') || item.contains('うどん') ||
            item.contains('そば') || item.contains('ラーメン') ||
            item.contains('パスタ') || item.contains('スパゲッティ') ||
            item.contains('おにぎり') || item.contains('お茶漬け') ||
            item.contains('チャーハン') || item.contains('丼') ||
            item.contains('カレー') || item.contains('ピザ') ||
            item.contains('サンドイッチ') || item.contains('トースト') ||
            item.contains('おかゆ') || item.contains('雑炊') ||
            item.contains('麺') || item.contains('めん') ||
            item.contains('パン') || item.contains('食パン')) {
          tags.add('炭水化物');
        }

        // 肉類
        if (item.contains('肉') || item.contains('ハンバーグ') ||
            item.contains('ステーキ') || item.contains('焼肉') ||
            item.contains('とんかつ') || item.contains('唐揚げ') ||
            item.contains('からあげ') || item.contains('チキン') ||
            item.contains('鶏') || item.contains('牛') ||
            item.contains('豚') || item.contains('レバー') ||
            item.contains('ソーセージ') || item.contains('ウィンナー') ||
            item.contains('ベーコン') || item.contains('ハム') ||
            item.contains('ミート') || item.contains('meat')) {
          tags.add('肉');
        }

        // 魚類
        if (item.contains('魚') || item.contains('さかな') ||
            item.contains('サバ') || item.contains('サケ') ||
            item.contains('鮭') || item.contains('マグロ') ||
            item.contains('イワシ') || item.contains('アジ') ||
            item.contains('サンマ') || item.contains('ブリ') ||
            item.contains('カツオ') || item.contains('タラ') ||
            item.contains('しらす') || item.contains('シラス') ||
            item.contains('刺身') || item.contains('さしみ') ||
            item.contains('寿司') || item.contains('すし') ||
            item.contains('海鮮') || item.contains('魚介') ||
            item.contains('エビ') || item.contains('えび') ||
            item.contains('イカ') || item.contains('いか') ||
            item.contains('タコ') || item.contains('たこ') ||
            item.contains('カニ') || item.contains('かに') ||
            item.contains('うなぎ') || item.contains('ウナギ') ||
            item.contains('アナゴ') || item.contains('あなご') ||
            item.contains('明太子') || item.contains('めんたいこ') ||
            item.contains('たらこ') || item.contains('タラコ') ||
            item.contains('あさり') || item.contains('アサリ') ||
            item.contains('しじみ') || item.contains('シジミ') ||
            item.contains('ホタテ') || item.contains('ほたて')) {
          tags.add('魚');
        }

        // 豆類
        if (item.contains('豆') || item.contains('納豆') ||
            item.contains('豆腐') || item.contains('味噌') ||
            item.contains('みそ') || item.contains('枝豆') ||
            item.contains('きなこ') || item.contains('おから') ||
            item.contains('厚揚げ') || item.contains('油揚げ')) {
          tags.add('豆類');
        }

        // 卵
        if (item.contains('卵') || item.contains('たまご') ||
            item.contains('玉子') || item.contains('卵焼き') ||
            item.contains('オムレツ') || item.contains('スクランブル') ||
            item.contains('目玉焼き') || item.contains('親子丼') ||
            item.contains('egg') || item.contains('エッグ')) {
          tags.add('卵');
        }

        // 乳製品
        if (item.contains('牛乳') || item.contains('ミルク') ||
            item.contains('チーズ') || item.contains('ヨーグルト') ||
            item.contains('バター') || item.contains('生クリーム') ||
            item.contains('アイス') || item.contains('アイスクリーム') ||
            item.contains('cheese') || item.contains('milk') ||
            item.contains('カフェオレ') || item.contains('カフェ・オレ') ||
            item.contains('カプチーノ') || item.contains('カプチノ') ||
            item.contains('ラテ') || item.contains('カフェラテ') ||
            item.contains('ミルクコーヒー') || item.contains('コーヒー牛乳') ||
            item.contains('オレ') || item.contains('cafe au lait') ||
            item.contains('cappuccino') || item.contains('latte')) {
          tags.add('乳製品');
        }

        // 野菜
        if (item.contains('野菜') || item.contains('サラダ') ||
            item.contains('ほうれん草') || item.contains('小松菜') ||
            item.contains('ブロッコリー') || item.contains('キャベツ') ||
            item.contains('レタス') || item.contains('トマト') ||
            item.contains('人参') || item.contains('にんじん') ||
            item.contains('ピーマン') || item.contains('きゅうり') ||
            item.contains('大根') || item.contains('白菜') ||
            item.contains('ネギ') || item.contains('玉ねぎ') ||
            item.contains('もやし') || item.contains('豆苗') ||
            item.contains('かぼちゃ') || item.contains('さつまいも') ||
            item.contains('じゃがいも') || item.contains('里芋') ||
            item.contains('レンコン') || item.contains('ゴボウ') ||
            item.contains('きのこ') || item.contains('しいたけ') ||
            item.contains('えのき') || item.contains('しめじ') ||
            item.contains('まいたけ') || item.contains('舞茸') ||
            item.contains('ニラ') || item.contains('にら') ||
            item.contains('ニンニク') || item.contains('にんにく') ||
            item.contains('生姜') || item.contains('しょうが') ||
            item.contains('パセリ') || item.contains('バジル') ||
            item.contains('セロリ') || item.contains('アスパラ') ||
            item.contains('ズッキーニ') || item.contains('ナス') ||
            item.contains('茄子') || item.contains('オクラ') ||
            item.contains('モロヘイヤ') || item.contains('つるむらさき')) {
          tags.add('野菜');
        }

        // 果物
        if (item.contains('果物') || item.contains('フルーツ') ||
            item.contains('りんご') || item.contains('バナナ') ||
            item.contains('いちご') || item.contains('みかん') ||
            item.contains('オレンジ') || item.contains('ぶどう') ||
            item.contains('キウイ') || item.contains('パイナップル') ||
            item.contains('メロン') || item.contains('スイカ') ||
            item.contains('もも') || item.contains('さくらんぼ') ||
            item.contains('ブルーベリー') || item.contains('レモン')) {
          tags.add('果物');
          tags.add('糖質'); // 果物には糖質が含まれる
        }

        // 糖質系（甘いもの、お菓子、デザート）
        if (item.contains('砂糖') || item.contains('糖') ||
            item.contains('お菓子') || item.contains('おかし') ||
            item.contains('ケーキ') || item.contains('クッキー') ||
            item.contains('チョコ') || item.contains('チョコレート') ||
            item.contains('プリン') || item.contains('ゼリー') ||
            item.contains('アイス') || item.contains('アイスクリーム') ||
            item.contains('あんこ') || item.contains('あん') ||
            item.contains('ジャム') || item.contains('はちみつ') ||
            item.contains('ハチミツ') || item.contains('メープル') ||
            item.contains('ジュース') || item.contains('清涼飲料') ||
            item.contains('コーラ') || item.contains('ソーダ') ||
            item.contains('ドーナツ') || item.contains('ドーナッツ') ||
            item.contains('パフェ') || item.contains('タルト') ||
            item.contains('シュークリーム') || item.contains('マカロン') ||
            item.contains('キャンディ') || item.contains('キャンデー') ||
            item.contains('ガム') || item.contains('グミ') ||
            item.contains('和菓子') || item.contains('洋菓子') ||
            item.contains('スイーツ') || item.contains('デザート') ||
            item.contains('甘い') || item.contains('あまい') ||
            // パイ類
            item.contains('パイ') || item.contains('アップルパイ') || item.contains('ミルフィーユ') ||
            // チーズケーキ類
            item.contains('チーズケーキ') || item.contains('スフレ') ||
            // 和菓子の具体例
            item.contains('大福') || item.contains('まんじゅう') || item.contains('ようかん') ||
            item.contains('きんつば') || item.contains('どら焼き') || item.contains('わらび餅') ||
            // アイス類のバリエーション
            item.contains('ソフトクリーム') || item.contains('ジェラート') || item.contains('シャーベット') ||
            // チョコレート製品
            item.contains('チョコバー') || item.contains('チョコパイ') ||
            // その他のデザート
            item.contains('ババロア') || item.contains('ムース') || item.contains('ブラウニー') ||
            item.contains('マフィン') || item.contains('ワッフル') ||
            // 追加のケーキ類
            item.contains('ティラミス') || item.contains('ショートケーキ') ||
            item.contains('チョコケーキ') || item.contains('モンブラン')) {
          tags.add('糖質');
          
          // 炭水化物を含むデザート（小麦粉を使用）
          if (item.contains('ケーキ') || item.contains('クッキー') ||
              item.contains('パイ') || item.contains('アップルパイ') ||
              item.contains('ミルフィーユ') || item.contains('タルト') ||
              item.contains('ドーナツ') || item.contains('ドーナッツ') ||
              item.contains('ワッフル') || item.contains('マフィン') ||
              item.contains('ブラウニー') || item.contains('シュークリーム') ||
              item.contains('クレープ') || item.contains('パンケーキ') ||
              item.contains('どら焼き') || item.contains('大福') ||
              item.contains('まんじゅう') || item.contains('きんつば') ||
              item.contains('わらび餅')) {
            tags.add('炭水化物');
          }
          
          // 卵を含むデザート
          if (item.contains('ケーキ') || item.contains('クレープ') ||
              item.contains('パンケーキ') || item.contains('ティラミス') ||
              item.contains('ショートケーキ') || item.contains('チョコケーキ') ||
              item.contains('モンブラン') || item.contains('チーズケーキ') ||
              item.contains('クッキー') || item.contains('パイ') ||
              item.contains('アップルパイ') || item.contains('ミルフィーユ') ||
              item.contains('タルト') || item.contains('シュークリーム') ||
              item.contains('プリン') || item.contains('ババロア') ||
              item.contains('ムース') || item.contains('アイス') ||
              item.contains('アイスクリーム') || item.contains('ソフトクリーム') ||
              item.contains('ドーナツ') || item.contains('ドーナッツ') ||
              item.contains('ワッフル') || item.contains('マフィン') ||
              item.contains('ブラウニー') || item.contains('マカロン') ||
              item.contains('どら焼き')) {
            tags.add('卵');
          }
          
          // 乳製品を含むデザート（牛乳、生クリーム、バター、チーズなど）
          if (item.contains('ケーキ') || item.contains('ショートケーキ') ||
              item.contains('チョコケーキ') || item.contains('チーズケーキ') ||
              item.contains('モンブラン') || item.contains('ティラミス') ||
              item.contains('クッキー') || item.contains('パイ') ||
              item.contains('アップルパイ') || item.contains('ミルフィーユ') ||
              item.contains('タルト') || item.contains('プリン') ||
              item.contains('ババロア') || item.contains('ムース') ||
              item.contains('アイス') || item.contains('アイスクリーム') ||
              item.contains('ソフトクリーム') || item.contains('ジェラート') ||
              item.contains('ドーナツ') || item.contains('ドーナッツ') ||
              item.contains('ワッフル') || item.contains('マフィン') ||
              item.contains('ブラウニー') || item.contains('シュークリーム') ||
              item.contains('パフェ')) {
            tags.add('乳製品');
          }
        }
      }
    }

    return tags.toList();
  }

  // 食べ物名から自動的にタグを更新
  void _updateTagsFromFoodName(String foodName) {
    if (foodName.trim().isEmpty) {
      setState(() {
        _tags.clear();
      });
      return;
    }

    final newTags = _generateTagsFromFoodName(foodName);
    setState(() {
      _tags = newTags;
    });
  }

  void _addTag() {
    final tag = _tagController.text.trim();
    if (tag.isNotEmpty && !_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
        _tagController.clear();
      });
    } else if (_tags.contains(tag)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('このタグは既に追加されています')),
      );
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  void _addSuggestedTag(String tag) {
    if (!_tags.contains(tag)) {
      setState(() {
        _tags.add(tag);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('このタグは既に追加されています')),
      );
    }
  }

  Widget _buildSuggestedTags() {
    final suggestedTags = [
      '肉',
      '魚',
      '野菜',
      '炭水化物',
      '糖質',
      '乳製品',
      '果物',
      '豆類',
      '卵',
      'あっさり',
      'こってり',
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: suggestedTags.map((tag) {
        final isSelected = _tags.contains(tag);
        return FilterChip(
          label: Text(tag),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) {
              _addSuggestedTag(tag);
            } else {
              _removeTag(tag);
            }
          },
          selectedColor: Colors.pink.shade100,
          checkmarkColor: Colors.pink.shade700,
        );
      }).toList(),
    );
  }

  void _calculateCalories() {
    final foodName = _foodNameController.text.trim();
    if (foodName.isEmpty) {
      setState(() {
        _calculatedCalories = null;
      });
      return;
    }

    // カンマ、スペースで区切られた複数の食品を分割
    final foodItems = foodName.split(RegExp(r'[\s　、,]+'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();

    double totalCalories = 0;
    bool hasAnyCalories = false;

    // 各食品のカロリーを合計
    for (var item in foodItems) {
      final itemCalories = FoodCalorieDictionary.getCalories(item);
      if (itemCalories != null) {
        totalCalories += itemCalories;
        hasAnyCalories = true;
      }
    }

    if (hasAnyCalories && _selectedPortionSize != null) {
      // 合計カロリー × 分量倍率
      setState(() {
        _calculatedCalories = (totalCalories * _selectedPortionSize!.multiplier).roundToDouble();
      });
    } else {
      setState(() {
        _calculatedCalories = null;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    // 写真の枚数制限をチェック
    if (_photoPaths.length >= _maxPhotos) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('写真は最大$_maxPhotos枚まで追加できます'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }
    
    try {
      final XFile? image = await _picker.pickImage(source: source);
      if (image != null && mounted) {
        setState(() {
          _photoPaths.add(image.path);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('写真の選択に失敗しました: $e')),
        );
      }
    }
  }

  void _removePhoto(int index) {
    setState(() {
      _photoPaths.removeAt(index);
    });
  }

  Future<void> _showImageSourceDialog() async {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('カメラで撮影'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('ギャラリーから選択'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selectMealTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedMealTime = DateTime(
          widget.selectedDate.year,
          widget.selectedDate.month,
          widget.selectedDate.day,
          picked.hour,
          picked.minute,
        );
      });
    }
  }

  // 注意が必要な食材をチェック
  void _checkFoodSafety(String foodName) {
    final lowerFoodName = foodName.toLowerCase();
    
    // 注意が必要な食材とメッセージのマッピング
    final safetyWarnings = {
      // 生魚・刺身系
      '刺身': '刺身は生ものなので、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。心配なことがあれば、お医者さんに相談してみてください。',
      'さしみ': '刺身は生ものなので、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。心配なことがあれば、お医者さんに相談してみてください。',
      '海鮮丼': '海鮮丼は生魚を使っているので、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。心配なことがあれば、お医者さんに相談してみてください。',
      '海鮮': '海鮮料理は生魚を使っていることが多いので、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。',
      '寿司': '生魚を使った寿司は、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。',
      'すし': '生魚を使った寿司は、妊娠中は控えた方がいいかもしれません。もし食べる場合は、新鮮なものを選んで、少量にしてくださいね。',
      '生魚': '生魚は食中毒のリスクがあるので、妊娠中は避けた方が安心です。必ずしっかり加熱調理したものを選んでくださいね。',
      '生サーモン': '生サーモンはリステリア菌のリスクがあるので、妊娠中は避けた方が安心です。加熱調理したものを選んでくださいね。',
      'スモークサーモン': 'スモークサーモンは加熱処理されていないものは避けた方がいいかもしれません。加熱調理したものを少量にしてくださいね。',
      
      // 生肉系
      '生ハム': '生ハムはリステリア菌のリスクがあるので、妊娠中は避けた方が安心です。加熱調理したものを選んでくださいね。',
      'ユッケ': 'ユッケは生肉なので、妊娠中は避けた方が安心です。必ずしっかり加熱調理したものを選んでくださいね。',
      'レアステーキ': 'レアステーキは生肉なので、妊娠中は避けた方が安心です。しっかり加熱調理したものを選んでくださいね。',
      '生肉': '生肉は食中毒のリスクがあるので、妊娠中は避けた方が安心です。必ずしっかり加熱調理したものを選んでくださいね。',
      
      // 生卵系
      '生卵': '生卵はサルモネラ菌のリスクがあるので、妊娠中は控えた方がいいかもしれません。加熱調理した卵料理の方が安心ですよ。',
      '卵かけ': '卵かけご飯は生卵を使っているので、妊娠中は控えた方がいいかもしれません。加熱調理した卵料理の方が安心ですよ。',
      'ティラミス': 'ティラミスは生卵を使っていることがあるので、妊娠中は控えた方がいいかもしれません。',
      
      // 大型魚
      'マグロ': 'マグロなどの大型魚は水銀が含まれている可能性があるので、週1回程度に控えめにした方がいいかもしれませんね。',
      'カジキ': 'カジキなどの大型魚は水銀が含まれている可能性があるので、週1回程度に控えめにした方がいいかもしれませんね。',
      'メカジキ': 'メカジキなどの大型魚は水銀が含まれている可能性があるので、週1回程度に控えめにした方がいいかもしれませんね。',
      'サメ': 'サメなどの大型魚は水銀が含まれている可能性があるので、週1回程度に控えめにした方がいいかもしれませんね。',
      
      // カフェイン系
      'コーヒー': 'コーヒーはカフェインが含まれているので、1日200mg以下（1〜2杯程度）に控えめにした方がいいですよ。心配な場合は、カフェインレスのものを選んでみてくださいね。',
      '紅茶': '紅茶はカフェインが含まれているので、1日200mg以下に控えめにした方がいいですよ。心配な場合は、カフェインレスのものを選んでみてくださいね。',
      '緑茶': '緑茶はカフェインが含まれているので、1日200mg以下に控えめにした方がいいですよ。',
      'エナジードリンク': 'エナジードリンクはカフェインが多く含まれているので、妊娠中は控えた方がいいかもしれませんね。',
      
      // レバー系
      'レバー': 'レバーはビタミンAが多く含まれているので、週1回程度に控えめにした方がいいかもしれませんね。',
      '肝': 'レバーはビタミンAが多く含まれているので、週1回程度に控えめにした方がいいかもしれませんね。',
      
      // 生の貝類
      '生牡蠣': '生牡蠣は食中毒のリスクがあるので、妊娠中は避けた方が安心です。必ず加熱調理したものを選んでくださいね。',
      '生ホタテ': '生ホタテは食中毒のリスクがあるので、妊娠中は避けた方が安心です。必ず加熱調理したものを選んでくださいね。',
      '生貝': '生の貝類は食中毒のリスクがあるので、妊娠中は避けた方が安心です。必ず加熱調理したものを選んでくださいね。',
      
      // アルコール系
      'ビール': 'アルコールは妊娠中は避けてください。胎児性アルコール症候群のリスクがあります。',
      'ワイン': 'アルコールは妊娠中は避けてください。胎児性アルコール症候群のリスクがあります。',
      '日本酒': 'アルコールは妊娠中は避けてください。胎児性アルコール症候群のリスクがあります。',
      'お酒': 'アルコールは妊娠中は避けてください。胎児性アルコール症候群のリスクがあります。',
      'アルコール': 'アルコールは妊娠中は避けてください。胎児性アルコール症候群のリスクがあります。',
      
      // ナチュラルチーズ
      'カマンベール': 'カマンベールなどのナチュラルチーズはリステリア菌のリスクがあるので、妊娠中は避けた方が安心です。加熱処理されたチーズは問題ありませんよ。',
      'ブルーチーズ': 'ブルーチーズなどのナチュラルチーズはリステリア菌のリスクがあるので、妊娠中は避けた方が安心です。加熱処理されたチーズは問題ありませんよ。',
      'フェタチーズ': 'フェタチーズなどのナチュラルチーズはリステリア菌のリスクがあるので、妊娠中は避けた方が安心です。加熱処理されたチーズは問題ありませんよ。',
    };
    
    // アラートを出さないメニュー（いなり寿司、巻き寿司など）
    final excludedMenus = ['いなり寿司', 'いなり', '巻き寿司', '巻寿司'];
    for (var excluded in excludedMenus) {
      if (lowerFoodName.contains(excluded.toLowerCase())) {
        return; // アラートを表示しない
      }
    }
    
    // 鉄火丼にマグロ丼と同じアラートを追加
    if (lowerFoodName.contains('鉄火丼') || lowerFoodName.contains('てっかどん')) {
      if (!_checkedSafetyKeywords.contains('マグロ')) {
        _checkedSafetyKeywords.add('マグロ');
        _showSafetyAlert('マグロなどの大型魚は水銀が含まれている可能性があるので、週1回程度に控えめにした方がいいかもしれませんね。');
        return;
      }
    }
    
    // 食材名に含まれる注意が必要な食材をチェック
    // より長いキーワードを優先的にチェック（「海鮮丼」を「海鮮」より先にチェック）
    final sortedEntries = safetyWarnings.entries.toList()
      ..sort((a, b) => b.key.length.compareTo(a.key.length));
    
    for (var entry in sortedEntries) {
      final keyword = entry.key.toLowerCase();
      if (lowerFoodName.contains(keyword)) {
        // 既にこのキーワードでアラートを表示した場合はスキップ（重複防止）
        if (_checkedSafetyKeywords.contains(keyword)) {
          continue;
        }
        
        // 既にチェック済みのより長いキーワードに含まれている場合はスキップ
        // 例：「海鮮丼」が既にチェック済みの場合、「海鮮」はスキップ
        bool isContainedInCheckedKeyword = false;
        for (var checkedKeyword in _checkedSafetyKeywords) {
          if (checkedKeyword.contains(keyword) && checkedKeyword != keyword) {
            isContainedInCheckedKeyword = true;
            break;
          }
        }
        if (isContainedInCheckedKeyword) {
          continue;
        }
        
        // このキーワードでアラートを表示したことを記録
        _checkedSafetyKeywords.add(keyword);
        _showSafetyAlert(entry.value);
        return;
      }
    }
  }
  
  // 安全に関するアラートを表示
  void _showSafetyAlert(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange.shade700, size: 24),
            const SizedBox(width: 8),
            const Text(
              'ちょっと気になること',
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('わかりました'),
          ),
        ],
      ),
    );
  }

  // アップグレードダイアログを表示
  void _showUpgradeDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PremiumScreen()),
              );
            },
            child: const Text('プレミアム版を見る'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveEntry() async {
    // 既に保存中の場合は処理をスキップ
    if (_isSaving) {
      return;
    }
    
    if (_foodNameController.text.trim().isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('食べたものを入力してください')),
        );
      }
      return;
    }
    
    // 保存中フラグを設定
    setState(() {
      _isSaving = true;
    });
    
    // 保存前に安全チェック
    _checkFoodSafety(_foodNameController.text.trim());

    final appData = AppData();
    
    if (widget.entryToEdit != null) {
      // 編集モード：既存のエントリを更新
      final entry = FoodEntry(
        id: widget.entryToEdit!.id, // IDは変更しない
        date: widget.selectedDate,
        foodName: _foodNameController.text.trim(),
        mealTime: _selectedMealTime,
        mealType: _selectedMealType,
        memo: _memoController.text.trim().isEmpty
            ? null
            : _memoController.text.trim(),
        photoPaths: _photoPaths,
        tags: _tags,
        calories: _calculatedCalories,
        portionSize: _selectedPortionSize?.label,
      );
      await appData.updateFoodEntry(entry);
    } else {
      // 新規追加モード：制限チェックは「食事を記録」ボタンを押した時点で既に実施済み
      final entry = FoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: widget.selectedDate,
        foodName: _foodNameController.text.trim(),
        mealTime: _selectedMealTime,
        mealType: _selectedMealType,
        memo: _memoController.text.trim().isEmpty
            ? null
            : _memoController.text.trim(),
        photoPaths: _photoPaths,
        tags: _tags,
        calories: _calculatedCalories,
        portionSize: _selectedPortionSize?.label,
      );
      await appData.addFoodEntry(entry);
    }

    if (context.mounted) {
      // 保存成功を通知して画面を閉じる
      Navigator.pop(context, true);
    } else {
      // 画面が閉じられなかった場合はフラグをリセット
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.entryToEdit != null ? '食事記録を編集' : '食事を記録'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 食べたもの
            TextField(
              controller: _foodNameController,
              decoration: const InputDecoration(
                labelText: '食べたもの *',
                hintText: '例：ごはん、サラダ、おにぎり',
                helperText: '全角・半角カンマ、スペースで区切れます',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              onChanged: (value) {
                // 食べ物名が変更されたら自動的にタグを更新
                _updateTagsFromFoodName(value);
                
                // メニュー名が変更された場合、既にチェックしたキーワードが現在のメニュー名に含まれていない場合はクリア
                // （キーワードが削除された場合は、再度チェックできるようにする）
                final currentLowerText = value.trim().toLowerCase();
                _checkedSafetyKeywords.removeWhere((keyword) => !currentLowerText.contains(keyword));
                
                // 安全チェックをデバウンス処理で実行（500ms後に実行）
                _safetyCheckTimer?.cancel();
                if (value.trim().isNotEmpty) {
                  _safetyCheckTimer = Timer(const Duration(milliseconds: 500), () {
                    if (mounted && _foodNameController.text.trim() == value.trim()) {
                      _checkFoodSafety(value.trim());
                    }
                  });
                }
              },
              onSubmitted: (value) {
                // 入力確定時に安全チェック（即座に実行）
                _safetyCheckTimer?.cancel();
                if (value.trim().isNotEmpty) {
                  _checkFoodSafety(value.trim());
                }
              },
            ),
            const SizedBox(height: 16),
            
            // カロリー計算セクション
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'カロリー（ざっくり推定）',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 分量選択
                    const Text(
                      '分量',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    ToggleButtons(
                      isSelected: PortionSize.values.map((size) => _selectedPortionSize == size).toList(),
                      onPressed: (int index) {
                        setState(() {
                          _selectedPortionSize = _selectedPortionSize == PortionSize.values[index]
                              ? null
                              : PortionSize.values[index];
                          _calculateCalories();
                        });
                      },
                      children: PortionSize.values.map((size) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(size.label),
                      )).toList(),
                    ),
                    if (_calculatedCalories != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.local_fire_department, color: Colors.orange),
                            const SizedBox(width: 8),
                            Text(
                              '約 ${_calculatedCalories!.toStringAsFixed(0)} kcal',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else if (_foodNameController.text.trim().isNotEmpty && _selectedPortionSize == null) ...[
                      const SizedBox(height: 8),
                      const Text(
                        '分量を選択するとカロリーが表示されます',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ] else if (_foodNameController.text.trim().isNotEmpty && _selectedPortionSize != null) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'カロリー情報が見つかりませんでした',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // 食事の種類
            DropdownButtonFormField<String>(
              initialValue: _selectedMealType,
              decoration: const InputDecoration(
                labelText: '食事の種類',
                border: OutlineInputBorder(),
              ),
              items: _mealTypes.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedMealType = value;
                });
              },
            ),
            const SizedBox(height: 16),
            
            // 写真
            const Text(
              '写真',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_photoPaths.isNotEmpty)
              SizedBox(
                height: 120,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photoPaths.length,
                  itemBuilder: (context, index) {
                    return Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(_photoPaths[index]),
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 12,
                          child: CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.close, size: 16, color: Colors.white),
                              onPressed: () => _removePhoto(index),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            if (_photoPaths.length < _maxPhotos)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  onPressed: _showImageSourceDialog,
                  icon: const Icon(Icons.add),
                  label: Text('写真を追加（${_photoPaths.length}/$_maxPhotos）'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 40),
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Text(
                        '写真は最大$_maxPhotos枚までです',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            
            // 食べた時間
            ListTile(
              title: const Text('食べた時間'),
              subtitle: Text(
                _selectedMealTime != null
                    ? DateFormat('HH:mm').format(_selectedMealTime!)
                    : '時間を選択',
              ),
              trailing: const Icon(Icons.access_time),
              onTap: _selectMealTime,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            
            // メモ（レシピなど）
            TextField(
              controller: _memoController,
              decoration: const InputDecoration(
                labelText: 'メモ（レシピなど）',
                hintText: '例：レシピ、作り方、メモなど',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            
            // タグ（自動生成）
            const Text(
              'タグ（食材カテゴリ）',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '食べたものから自動でタグが付与されます',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // タグセクション
            const SizedBox(height: 16),
            const Text(
              'タグ',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            
            // 手動でタグを追加
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagController,
                    decoration: const InputDecoration(
                      labelText: 'タグを追加',
                      hintText: '例：和食、おやつ',
                      border: OutlineInputBorder(),
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    onSubmitted: (value) {
                      _addTag();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: _addTag,
                  icon: const Icon(Icons.add_circle),
                  color: const Color(0xFFFC4A7F),
                  iconSize: 32,
                ),
              ],
            ),
            const SizedBox(height: 12),
            
            // 推奨タグ
            const Text(
              '推奨タグ',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            _buildSuggestedTags(),
            const SizedBox(height: 16),
            
            // 追加されたタグ
            if (_tags.isNotEmpty) ...[
              const Text(
                '追加されたタグ',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _tags.map((tag) {
                  return Chip(
                    label: Text(tag),
                    deleteIcon: const Icon(Icons.close, size: 18),
                    onDeleted: () => _removeTag(tag),
                    backgroundColor: Colors.blue.shade100,
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 24),
            
            // 保存ボタン
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveEntry,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFFFC4A7F),
                  foregroundColor: Colors.white,
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// フルスクリーン画像ビューアー
class _FullScreenImageViewer extends StatefulWidget {
  final List<String> photoPaths;
  final int initialIndex;

  const _FullScreenImageViewer({
    required this.photoPaths,
    required this.initialIndex,
  });

  @override
  State<_FullScreenImageViewer> createState() => _FullScreenImageViewerState();
}

class _FullScreenImageViewerState extends State<_FullScreenImageViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '${_currentIndex + 1} / ${widget.photoPaths.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.photoPaths.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          return Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 3.0,
              child: Image.file(
                File(widget.photoPaths[index]),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.error,
                      color: Colors.white,
                      size: 48,
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

// 数値選択ダイアログ
class _NumberPickerDialog extends StatefulWidget {
  final String title;
  final String unit;
  final int minInteger;
  final int maxInteger;
  final int initialInteger;
  final int initialDecimal;

  const _NumberPickerDialog({
    required this.title,
    required this.unit,
    required this.minInteger,
    required this.maxInteger,
    required this.initialInteger,
    required this.initialDecimal,
  });

  @override
  State<_NumberPickerDialog> createState() => _NumberPickerDialogState();
}

class _NumberPickerDialogState extends State<_NumberPickerDialog> {
  late FixedExtentScrollController _integerController;
  late FixedExtentScrollController _decimalController;
  late int _selectedInteger;
  late int _selectedDecimal;

  @override
  void initState() {
    super.initState();
    _selectedInteger = widget.initialInteger;
    _selectedDecimal = widget.initialDecimal;
    _integerController = FixedExtentScrollController(
      initialItem: widget.initialInteger - widget.minInteger,
    );
    _decimalController = FixedExtentScrollController(
      initialItem: widget.initialDecimal,
    );
  }

  @override
  void dispose() {
    _integerController.dispose();
    _decimalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final integerItems = List.generate(
      widget.maxInteger - widget.minInteger + 1,
      (index) => widget.minInteger + index,
    );
    final decimalItems = List.generate(10, (index) => index);

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        height: 200,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 整数部分のピッカー
            Expanded(
              child: CupertinoPicker(
                scrollController: _integerController,
                itemExtent: 40,
                onSelectedItemChanged: (index) {
                  setState(() {
                    _selectedInteger = integerItems[index];
                  });
                },
                children: integerItems.map((value) {
                  return Center(
                    child: Text(
                      value.toString(),
                      style: const TextStyle(fontSize: 24),
                    ),
                  );
                }).toList(),
              ),
            ),
            // 小数点
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '.',
                style: TextStyle(fontSize: 24),
              ),
            ),
            // 小数点部分のピッカー
            Expanded(
              child: CupertinoPicker(
                scrollController: _decimalController,
                itemExtent: 40,
                onSelectedItemChanged: (index) {
                  setState(() {
                    _selectedDecimal = decimalItems[index];
                  });
                },
                children: decimalItems.map((value) {
                  return Center(
                    child: Text(
                      value.toString(),
                      style: const TextStyle(fontSize: 24),
                    ),
                  );
                }).toList(),
              ),
            ),
            // 単位
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                widget.unit,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('キャンセル'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'integer': _selectedInteger,
              'decimal': _selectedDecimal,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFC4A7F),
            foregroundColor: Colors.white,
          ),
          child: const Text('決定'),
        ),
      ],
    );
  }
}

