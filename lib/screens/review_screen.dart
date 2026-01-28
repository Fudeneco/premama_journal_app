import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/food_entry.dart';
import '../main.dart';
import '../services/premium_service.dart';
import '../services/export_service.dart';
import 'premium_screen.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> with SingleTickerProviderStateMixin {
  String _selectedPeriod = '週'; // '週' または '月'
  late DateTime _selectedStartDate;
  late DateTime _selectedEndDate;
  late AnimationController _penguinAnimationController;
  Set<String> _selectedTags = {}; // 選択されたタグ
  bool _isTagFilterActive = false; // タグフィルタが有効かどうか
  
  // グラフキャプチャ用のGlobalKey
  final GlobalKey _weightChartKey = GlobalKey();
  final GlobalKey _temperatureChartKey = GlobalKey();
  final GlobalKey _nutritionChartKey = GlobalKey();
  final GlobalKey _pieChartKey = GlobalKey();
  final GlobalKey _tagChartKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _selectedStartDate = DateTime.now(); // 初期値は現在の日付
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400), // 0.4秒で1サイクル（2枚の画像を切り替え）
      vsync: this,
    );
    
    // 日付範囲の更新を先に実行（初期値の設定）
    _updateDateRangeWithoutSetState();
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _penguinAnimationController.repeat(reverse: true);
        // 日付範囲の更新を再実行（setStateを呼ぶ）
        _updateDateRange();
      }
    });
  }

  @override
  void dispose() {
    _penguinAnimationController.dispose();
    super.dispose();
  }

  void _updateDateRange() {
    final now = DateTime.now();
    if (_selectedPeriod == '週') {
      // 選択された週の月曜日から日曜日まで
      final daysFromMonday = _selectedStartDate.weekday - 1;
      _selectedStartDate = _selectedStartDate.subtract(Duration(days: daysFromMonday));
      _selectedEndDate = _selectedStartDate.add(const Duration(days: 6));
    } else {
      // 今月の1日から最終日まで
      _selectedStartDate = DateTime(now.year, now.month, 1);
      _selectedEndDate = DateTime(now.year, now.month + 1, 0);
    }
    setState(() {});
  }

  // setStateを呼ばない版（initState内で使用）
  void _updateDateRangeWithoutSetState() {
    final now = DateTime.now();
    if (_selectedPeriod == '週') {
      // 選択された週の月曜日から日曜日まで
      final daysFromMonday = _selectedStartDate.weekday - 1;
      _selectedStartDate = _selectedStartDate.subtract(Duration(days: daysFromMonday));
      _selectedEndDate = _selectedStartDate.add(const Duration(days: 6));
    } else {
      // 今月の1日から最終日まで
      _selectedStartDate = DateTime(now.year, now.month, 1);
      _selectedEndDate = DateTime(now.year, now.month + 1, 0);
    }
  }

  void _changeWeek(int weeks) {
    setState(() {
      _selectedStartDate = _selectedStartDate.add(Duration(days: weeks * 7));
      _updateDateRange();
    });
  }

  void _changeMonth(int months) {
    setState(() {
      final newDate = DateTime(
        _selectedStartDate.year,
        _selectedStartDate.month + months,
        _selectedStartDate.day,
      );
      _selectedStartDate = newDate;
      _updateDateRange();
    });
  }

  List<FoodEntry> _getEntriesForPeriod() {
    final appData = AppData();
    var entries = appData.foodEntries.where((entry) {
      return entry.date.isAfter(_selectedStartDate.subtract(const Duration(days: 1))) &&
          entry.date.isBefore(_selectedEndDate.add(const Duration(days: 1)));
    }).toList();
    
    // タグフィルタリング
    if (_isTagFilterActive && _selectedTags.isNotEmpty) {
      entries = entries.where((entry) {
        // 選択されたタグのいずれかが含まれているか（OR検索）
        return _selectedTags.any((tag) => entry.tags.contains(tag));
      }).toList();
    }
    
    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }
  
  // 利用可能なタグのリストを取得
  Set<String> _getAvailableTags() {
    final entries = AppData().foodEntries.where((entry) {
      return entry.date.isAfter(_selectedStartDate.subtract(const Duration(days: 1))) &&
          entry.date.isBefore(_selectedEndDate.add(const Duration(days: 1)));
    }).toList();
    
    final tags = <String>{};
    for (var entry in entries) {
      tags.addAll(entry.tags);
    }
    return tags;
  }
  
  // タグフィルタをクリア
  void _clearTagFilter() {
    setState(() {
      _selectedTags.clear();
      _isTagFilterActive = false;
    });
  }
  
  // タグをトグル（選択/解除）
  void _toggleTag(String tag) {
    setState(() {
      if (_selectedTags.contains(tag)) {
        _selectedTags.remove(tag);
      } else {
        _selectedTags.add(tag);
      }
      _isTagFilterActive = _selectedTags.isNotEmpty;
    });
  }

  Map<DateTime, List<FoodEntry>> _groupEntriesByDate(List<FoodEntry> entries) {
    final Map<DateTime, List<FoodEntry>> grouped = {};
    for (var entry in entries) {
      final date = DateTime(entry.date.year, entry.date.month, entry.date.day);
      if (!grouped.containsKey(date)) {
        grouped[date] = <FoodEntry>[];
      }
      grouped[date]!.add(entry);
    }
    return grouped;
  }

  int _getTotalEntries() {
    return _getEntriesForPeriod().length;
  }

  Map<String, int> _getMealTypeStats() {
    final entries = _getEntriesForPeriod();
    final stats = <String, int>{};
    for (var entry in entries) {
      final type = entry.mealType ?? 'その他';
      stats[type] = (stats[type] ?? 0) + 1;
    }
    return stats;
  }

  // タグ統計を取得
  Map<String, int> _getTagStats() {
    final entries = _getEntriesForPeriod();
    final stats = <String, int>{};
    for (var entry in entries) {
      for (var tag in entry.tags) {
        stats[tag] = (stats[tag] ?? 0) + 1;
      }
    }
    return stats;
  }

  // タグ統計の割合を計算
  Map<String, double> _getTagPercentages() {
    final tagStats = _getTagStats();
    final total = tagStats.values.fold(0, (sum, count) => sum + count);
    if (total == 0) return {};
    
    final percentages = <String, double>{};
    for (var entry in tagStats.entries) {
      percentages[entry.key] = (entry.value / total) * 100;
    }
    return percentages;
  }

  // 食べ物の名前から栄養素を推定
  List<String> _getNutrientsFromFoodName(String foodName) {
    final lowerFoodName = foodName.toLowerCase();
    final nutrients = <String>[];

    // 炭水化物系
    if (lowerFoodName.contains('ごはん') || lowerFoodName.contains('ご飯') || 
        lowerFoodName.contains('米') || lowerFoodName.contains('ライス') ||
        lowerFoodName.contains('パン') || lowerFoodName.contains('うどん') ||
        lowerFoodName.contains('そば') || lowerFoodName.contains('ラーメン') ||
        lowerFoodName.contains('パスタ') || lowerFoodName.contains('スパゲッティ') ||
        lowerFoodName.contains('おにぎり') || lowerFoodName.contains('お茶漬け') ||
        lowerFoodName.contains('チャーハン') || lowerFoodName.contains('丼') ||
        lowerFoodName.contains('カレー') || lowerFoodName.contains('ピザ') ||
        lowerFoodName.contains('サンドイッチ') || lowerFoodName.contains('トースト') ||
        lowerFoodName.contains('おかゆ') || lowerFoodName.contains('雑炊')) {
      nutrients.add('炭水化物');
    }

    // タンパク質系（肉類）
    if (lowerFoodName.contains('肉') || lowerFoodName.contains('ハンバーグ') ||
        lowerFoodName.contains('ステーキ') || lowerFoodName.contains('焼肉') ||
        lowerFoodName.contains('とんかつ') || lowerFoodName.contains('唐揚げ') ||
        lowerFoodName.contains('からあげ') || lowerFoodName.contains('チキン') ||
        lowerFoodName.contains('鶏') || lowerFoodName.contains('牛') ||
        lowerFoodName.contains('豚') || lowerFoodName.contains('レバー') ||
        lowerFoodName.contains('ソーセージ') || lowerFoodName.contains('ウィンナー') ||
        lowerFoodName.contains('ベーコン') || lowerFoodName.contains('ハム')) {
      nutrients.add('タンパク質');
      nutrients.add('脂質');
      nutrients.add('鉄分');
    }

    // タンパク質系（魚類）
    if (lowerFoodName.contains('魚') || lowerFoodName.contains('さかな') ||
        lowerFoodName.contains('サバ') || lowerFoodName.contains('サケ') ||
        lowerFoodName.contains('鮭') || lowerFoodName.contains('マグロ') ||
        lowerFoodName.contains('イワシ') || lowerFoodName.contains('アジ') ||
        lowerFoodName.contains('サンマ') || lowerFoodName.contains('ブリ') ||
        lowerFoodName.contains('カツオ') || lowerFoodName.contains('タラ') ||
        lowerFoodName.contains('しらす') || lowerFoodName.contains('シラス') ||
        lowerFoodName.contains('刺身') || lowerFoodName.contains('さしみ') ||
        lowerFoodName.contains('寿司') || lowerFoodName.contains('すし') ||
        lowerFoodName.contains('海鮮') || lowerFoodName.contains('魚介')) {
      nutrients.add('タンパク質');
      nutrients.add('脂質');
      nutrients.add('ミネラル');
      nutrients.add('カルシウム');
      nutrients.add('鉄分');
    }

    // タンパク質系（豆類）
    if (lowerFoodName.contains('豆') || lowerFoodName.contains('納豆') ||
        lowerFoodName.contains('豆腐') || lowerFoodName.contains('味噌') ||
        lowerFoodName.contains('みそ') || lowerFoodName.contains('枝豆') ||
        lowerFoodName.contains('きなこ') || lowerFoodName.contains('おから')) {
      nutrients.add('タンパク質');
      nutrients.add('カルシウム');
      nutrients.add('鉄分');
    }

    // タンパク質系（卵）
    if (lowerFoodName.contains('卵') || lowerFoodName.contains('たまご') ||
        lowerFoodName.contains('玉子') || lowerFoodName.contains('卵焼き') ||
        lowerFoodName.contains('オムレツ') || lowerFoodName.contains('スクランブル') ||
        lowerFoodName.contains('目玉焼き') || lowerFoodName.contains('親子丼')) {
      nutrients.add('タンパク質');
      nutrients.add('脂質');
      nutrients.add('鉄分');
    }

    // タンパク質・脂質・カルシウム系（乳製品）
    if (lowerFoodName.contains('牛乳') || lowerFoodName.contains('ミルク') ||
        lowerFoodName.contains('チーズ') || lowerFoodName.contains('ヨーグルト') ||
        lowerFoodName.contains('バター') || lowerFoodName.contains('生クリーム') ||
        lowerFoodName.contains('アイス') || lowerFoodName.contains('アイスクリーム')) {
      nutrients.add('タンパク質');
      nutrients.add('脂質');
      nutrients.add('カルシウム');
    }

    // ビタミン・ミネラル・鉄分系（野菜）
    if (lowerFoodName.contains('野菜') || lowerFoodName.contains('サラダ') ||
        lowerFoodName.contains('ほうれん草') || lowerFoodName.contains('小松菜') ||
        lowerFoodName.contains('ブロッコリー') || lowerFoodName.contains('キャベツ') ||
        lowerFoodName.contains('レタス') || lowerFoodName.contains('トマト') ||
        lowerFoodName.contains('人参') || lowerFoodName.contains('にんじん') ||
        lowerFoodName.contains('ピーマン') || lowerFoodName.contains('きゅうり') ||
        lowerFoodName.contains('大根') || lowerFoodName.contains('白菜') ||
        lowerFoodName.contains('ネギ') || lowerFoodName.contains('玉ねぎ') ||
        lowerFoodName.contains('もやし') || lowerFoodName.contains('豆苗') ||
        lowerFoodName.contains('かぼちゃ') || lowerFoodName.contains('さつまいも') ||
        lowerFoodName.contains('じゃがいも') || lowerFoodName.contains('里芋') ||
        lowerFoodName.contains('レンコン') || lowerFoodName.contains('ゴボウ') ||
        lowerFoodName.contains('きのこ') || lowerFoodName.contains('しいたけ') ||
        lowerFoodName.contains('えのき') || lowerFoodName.contains('しめじ') ||
        lowerFoodName.contains('まいたけ') || lowerFoodName.contains('舞茸')) {
      nutrients.add('ビタミン');
      nutrients.add('ミネラル');
      nutrients.add('鉄分');
    }

    // ビタミン系（果物）
    if (lowerFoodName.contains('果物') || lowerFoodName.contains('フルーツ') ||
        lowerFoodName.contains('りんご') || lowerFoodName.contains('バナナ') ||
        lowerFoodName.contains('いちご') || lowerFoodName.contains('みかん') ||
        lowerFoodName.contains('オレンジ') || lowerFoodName.contains('ぶどう') ||
        lowerFoodName.contains('キウイ') || lowerFoodName.contains('パイナップル') ||
        lowerFoodName.contains('メロン') || lowerFoodName.contains('スイカ') ||
        lowerFoodName.contains('もも') || lowerFoodName.contains('さくらんぼ') ||
        lowerFoodName.contains('ブルーベリー') || lowerFoodName.contains('レモン')) {
      nutrients.add('ビタミン');
      nutrients.add('糖質'); // 果物には糖質が含まれる
    }

    // 糖質系（甘いもの、お菓子、デザート）
    if (lowerFoodName.contains('砂糖') || lowerFoodName.contains('糖') ||
        lowerFoodName.contains('お菓子') || lowerFoodName.contains('おかし') ||
        lowerFoodName.contains('ケーキ') || lowerFoodName.contains('クッキー') ||
        lowerFoodName.contains('チョコ') || lowerFoodName.contains('チョコレート') ||
        lowerFoodName.contains('プリン') || lowerFoodName.contains('ゼリー') ||
        lowerFoodName.contains('アイス') || lowerFoodName.contains('アイスクリーム') ||
        lowerFoodName.contains('あんこ') || lowerFoodName.contains('あん') ||
        lowerFoodName.contains('ジャム') || lowerFoodName.contains('はちみつ') ||
        lowerFoodName.contains('ハチミツ') || lowerFoodName.contains('メープル') ||
        lowerFoodName.contains('ジュース') || lowerFoodName.contains('清涼飲料') ||
        lowerFoodName.contains('コーラ') || lowerFoodName.contains('ソーダ') ||
        lowerFoodName.contains('ドーナツ') || lowerFoodName.contains('ドーナッツ') ||
        lowerFoodName.contains('パフェ') || lowerFoodName.contains('タルト') ||
        lowerFoodName.contains('シュークリーム') || lowerFoodName.contains('マカロン') ||
        lowerFoodName.contains('キャンディ') || lowerFoodName.contains('キャンデー') ||
        lowerFoodName.contains('ガム') || lowerFoodName.contains('グミ') ||
        lowerFoodName.contains('和菓子') || lowerFoodName.contains('洋菓子') ||
        lowerFoodName.contains('スイーツ') || lowerFoodName.contains('デザート') ||
        lowerFoodName.contains('甘い') || lowerFoodName.contains('あまい')) {
      nutrients.add('糖質');
    }

    // 重複を削除
    return nutrients.toSet().toList();
  }

  // 栄養素ごとの標準的なカロリー配分を取得（食品カテゴリー別）
  Map<String, double> _getNutritionCalorieRatios(String foodName, List<String> nutrients) {
    final lowerFoodName = foodName.toLowerCase();
    final ratios = <String, double>{};
    
    // 各栄養素の初期値を0に設定
    for (var nutrient in ['炭水化物', 'タンパク質', '脂質', 'ビタミン', 'ミネラル', 'カルシウム', '鉄分', '糖質']) {
      ratios[nutrient] = 0.0;
    }
    
    // 炭水化物系（ごはん、パン、麺類など）
    // 糖質は炭水化物の一部として計算（重複を避ける）
    // 注意：糖質は炭水化物の一部なので、炭水化物系の食品では糖質を炭水化物の一部として扱う
    if (lowerFoodName.contains('ごはん') || lowerFoodName.contains('ご飯') || 
        lowerFoodName.contains('米') || lowerFoodName.contains('ライス') ||
        lowerFoodName.contains('パン') || lowerFoodName.contains('うどん') ||
        lowerFoodName.contains('そば') || lowerFoodName.contains('ラーメン') ||
        lowerFoodName.contains('パスタ') || lowerFoodName.contains('スパゲッティ') ||
        lowerFoodName.contains('おにぎり') || lowerFoodName.contains('お茶漬け') ||
        lowerFoodName.contains('チャーハン') || lowerFoodName.contains('丼') ||
        lowerFoodName.contains('カレー') || lowerFoodName.contains('ピザ') ||
        lowerFoodName.contains('サンドイッチ') || lowerFoodName.contains('トースト') ||
        lowerFoodName.contains('おかゆ') || lowerFoodName.contains('雑炊') ||
        lowerFoodName.contains('パンケーキ') || lowerFoodName.contains('クレープ')) {
      if (nutrients.contains('炭水化物')) {
        ratios['炭水化物'] = 0.85; // カロリーの85%が炭水化物由来
        // 糖質は炭水化物の一部として計算（炭水化物の約88%が糖質、12%が食物繊維）
        // ただし、表示上は糖質を炭水化物の一部として扱うため、糖質の割合を低めに設定
        // 炭水化物85%のうち、約60%が糖質として計算（実際には炭水化物の一部）
        ratios['糖質'] = 0.50; // カロリーの50%が糖質（炭水化物の一部として、より現実的な値）
      }
    }
    
    // タンパク質系（肉類）
    if (lowerFoodName.contains('肉') || lowerFoodName.contains('ハンバーグ') ||
        lowerFoodName.contains('ステーキ') || lowerFoodName.contains('焼肉') ||
        lowerFoodName.contains('とんかつ') || lowerFoodName.contains('唐揚げ') ||
        lowerFoodName.contains('からあげ') || lowerFoodName.contains('チキン') ||
        lowerFoodName.contains('鶏') || lowerFoodName.contains('牛') ||
        lowerFoodName.contains('豚') || lowerFoodName.contains('レバー') ||
        lowerFoodName.contains('ソーセージ') || lowerFoodName.contains('ウィンナー') ||
        lowerFoodName.contains('ベーコン') || lowerFoodName.contains('ハム')) {
      if (nutrients.contains('タンパク質')) {
        ratios['タンパク質'] = 0.50; // カロリーの50%がタンパク質由来
        ratios['脂質'] = 0.40; // カロリーの40%が脂質由来
        ratios['鉄分'] = 0.05; // カロリーの5%相当を鉄分としてカウント（微量栄養素の重み付け）
      }
    }
    
    // タンパク質系（魚類）
    if (lowerFoodName.contains('魚') || lowerFoodName.contains('さかな') ||
        lowerFoodName.contains('サバ') || lowerFoodName.contains('サケ') ||
        lowerFoodName.contains('鮭') || lowerFoodName.contains('マグロ') ||
        lowerFoodName.contains('イワシ') || lowerFoodName.contains('アジ') ||
        lowerFoodName.contains('サンマ') || lowerFoodName.contains('ブリ') ||
        lowerFoodName.contains('カツオ') || lowerFoodName.contains('タラ') ||
        lowerFoodName.contains('しらす') || lowerFoodName.contains('シラス') ||
        lowerFoodName.contains('刺身') || lowerFoodName.contains('さしみ') ||
        lowerFoodName.contains('寿司') || lowerFoodName.contains('すし') ||
        lowerFoodName.contains('海鮮') || lowerFoodName.contains('魚介')) {
      if (nutrients.contains('タンパク質')) {
        ratios['タンパク質'] = 0.45; // カロリーの45%がタンパク質由来
        ratios['脂質'] = 0.35; // カロリーの35%が脂質由来
        ratios['ミネラル'] = 0.10; // カロリーの10%相当をミネラルとしてカウント
        ratios['カルシウム'] = 0.05; // カロリーの5%相当をカルシウムとしてカウント
        ratios['鉄分'] = 0.05; // カロリーの5%相当を鉄分としてカウント
      }
    }
    
    // タンパク質系（豆類）
    if (lowerFoodName.contains('豆') || lowerFoodName.contains('納豆') ||
        lowerFoodName.contains('豆腐') || lowerFoodName.contains('味噌') ||
        lowerFoodName.contains('みそ') || lowerFoodName.contains('枝豆') ||
        lowerFoodName.contains('きなこ') || lowerFoodName.contains('おから')) {
      if (nutrients.contains('タンパク質')) {
        ratios['タンパク質'] = 0.40; // カロリーの40%がタンパク質由来
        ratios['カルシウム'] = 0.10; // カロリーの10%相当をカルシウムとしてカウント
        ratios['鉄分'] = 0.10; // カロリーの10%相当を鉄分としてカウント
      }
    }
    
    // タンパク質系（卵）
    if (lowerFoodName.contains('卵') || lowerFoodName.contains('たまご') ||
        lowerFoodName.contains('玉子') || lowerFoodName.contains('卵焼き') ||
        lowerFoodName.contains('オムレツ') || lowerFoodName.contains('スクランブル') ||
        lowerFoodName.contains('目玉焼き') || lowerFoodName.contains('親子丼')) {
      if (nutrients.contains('タンパク質')) {
        ratios['タンパク質'] = 0.35; // カロリーの35%がタンパク質由来
        ratios['脂質'] = 0.55; // カロリーの55%が脂質由来
        ratios['鉄分'] = 0.05; // カロリーの5%相当を鉄分としてカウント
      }
    }
    
    // タンパク質・脂質・カルシウム系（乳製品）
    if (lowerFoodName.contains('牛乳') || lowerFoodName.contains('ミルク') ||
        lowerFoodName.contains('チーズ') || lowerFoodName.contains('ヨーグルト') ||
        lowerFoodName.contains('バター') || lowerFoodName.contains('生クリーム') ||
        lowerFoodName.contains('アイス') || lowerFoodName.contains('アイスクリーム')) {
      if (nutrients.contains('タンパク質')) {
        ratios['タンパク質'] = 0.25; // カロリーの25%がタンパク質由来
        ratios['脂質'] = 0.50; // カロリーの50%が脂質由来
        ratios['カルシウム'] = 0.15; // カロリーの15%相当をカルシウムとしてカウント
      }
    }
    
    // ビタミン・ミネラル・鉄分系（野菜）
    if (lowerFoodName.contains('野菜') || lowerFoodName.contains('サラダ') ||
        lowerFoodName.contains('ほうれん草') || lowerFoodName.contains('小松菜') ||
        lowerFoodName.contains('ブロッコリー') || lowerFoodName.contains('キャベツ') ||
        lowerFoodName.contains('レタス') || lowerFoodName.contains('トマト') ||
        lowerFoodName.contains('人参') || lowerFoodName.contains('にんじん') ||
        lowerFoodName.contains('ピーマン') || lowerFoodName.contains('きゅうり') ||
        lowerFoodName.contains('大根') || lowerFoodName.contains('白菜') ||
        lowerFoodName.contains('ネギ') || lowerFoodName.contains('玉ねぎ') ||
        lowerFoodName.contains('もやし') || lowerFoodName.contains('豆苗') ||
        lowerFoodName.contains('かぼちゃ') || lowerFoodName.contains('さつまいも') ||
        lowerFoodName.contains('じゃがいも') || lowerFoodName.contains('里芋') ||
        lowerFoodName.contains('レンコン') || lowerFoodName.contains('ゴボウ') ||
        lowerFoodName.contains('きのこ') || lowerFoodName.contains('しいたけ') ||
        lowerFoodName.contains('えのき') || lowerFoodName.contains('しめじ') ||
        lowerFoodName.contains('まいたけ') || lowerFoodName.contains('舞茸')) {
      if (nutrients.contains('ビタミン')) {
        ratios['ビタミン'] = 0.50; // カロリーの50%相当をビタミンとしてカウント
        ratios['ミネラル'] = 0.30; // カロリーの30%相当をミネラルとしてカウント
        ratios['鉄分'] = 0.20; // カロリーの20%相当を鉄分としてカウント
      }
    }
    
    // ビタミン系（果物）
    // 果物の糖質は自然な糖分なので、炭水化物とは別に扱う
    if (lowerFoodName.contains('果物') || lowerFoodName.contains('フルーツ') ||
        lowerFoodName.contains('りんご') || lowerFoodName.contains('バナナ') ||
        lowerFoodName.contains('いちご') || lowerFoodName.contains('みかん') ||
        lowerFoodName.contains('オレンジ') || lowerFoodName.contains('ぶどう') ||
        lowerFoodName.contains('キウイ') || lowerFoodName.contains('パイナップル') ||
        lowerFoodName.contains('メロン') || lowerFoodName.contains('スイカ') ||
        lowerFoodName.contains('もも') || lowerFoodName.contains('さくらんぼ') ||
        lowerFoodName.contains('ブルーベリー') || lowerFoodName.contains('レモン')) {
      if (nutrients.contains('ビタミン')) {
        ratios['ビタミン'] = 0.30; // カロリーの30%相当をビタミンとしてカウント
        // 果物の糖質は自然な糖分として計算（炭水化物とは別）
        // 果物の糖質をより現実的な値に調整
        ratios['糖質'] = 0.40; // カロリーの40%が糖質由来（より現実的な値に調整）
      }
    }
    
    // 糖質系（甘いもの、お菓子、デザート）
    // 炭水化物系の食品（パンケーキ、クレープなど）と重複しないように注意
    // 炭水化物系でないデザートのみを対象とする
    final isCarbohydrateFood = lowerFoodName.contains('ごはん') || lowerFoodName.contains('ご飯') || 
        lowerFoodName.contains('米') || lowerFoodName.contains('ライス') ||
        lowerFoodName.contains('パン') || lowerFoodName.contains('うどん') ||
        lowerFoodName.contains('そば') || lowerFoodName.contains('ラーメン') ||
        lowerFoodName.contains('パスタ') || lowerFoodName.contains('スパゲッティ') ||
        lowerFoodName.contains('おにぎり') || lowerFoodName.contains('お茶漬け') ||
        lowerFoodName.contains('チャーハン') || lowerFoodName.contains('丼') ||
        lowerFoodName.contains('カレー') || lowerFoodName.contains('ピザ') ||
        lowerFoodName.contains('サンドイッチ') || lowerFoodName.contains('トースト') ||
        lowerFoodName.contains('おかゆ') || lowerFoodName.contains('雑炊') ||
        lowerFoodName.contains('パンケーキ') || lowerFoodName.contains('クレープ');
    
    if (!isCarbohydrateFood && 
        (lowerFoodName.contains('砂糖') || lowerFoodName.contains('糖') ||
        lowerFoodName.contains('お菓子') || lowerFoodName.contains('おかし') ||
        lowerFoodName.contains('ケーキ') || lowerFoodName.contains('クッキー') ||
        lowerFoodName.contains('チョコ') || lowerFoodName.contains('チョコレート') ||
        lowerFoodName.contains('プリン') || lowerFoodName.contains('ゼリー') ||
        lowerFoodName.contains('アイス') || lowerFoodName.contains('アイスクリーム') ||
        lowerFoodName.contains('あんこ') || lowerFoodName.contains('あん') ||
        lowerFoodName.contains('ジャム') || lowerFoodName.contains('はちみつ') ||
        lowerFoodName.contains('ハチミツ') || lowerFoodName.contains('メープル') ||
        lowerFoodName.contains('ジュース') || lowerFoodName.contains('清涼飲料') ||
        lowerFoodName.contains('コーラ') || lowerFoodName.contains('ソーダ') ||
        lowerFoodName.contains('ドーナツ') || lowerFoodName.contains('ドーナッツ') ||
        lowerFoodName.contains('パフェ') || lowerFoodName.contains('タルト') ||
        lowerFoodName.contains('シュークリーム') || lowerFoodName.contains('マカロン') ||
        lowerFoodName.contains('キャンディ') || lowerFoodName.contains('キャンデー') ||
        lowerFoodName.contains('ガム') || lowerFoodName.contains('グミ') ||
        lowerFoodName.contains('和菓子') || lowerFoodName.contains('洋菓子') ||
        lowerFoodName.contains('スイーツ') || lowerFoodName.contains('デザート') ||
        lowerFoodName.contains('甘い') || lowerFoodName.contains('あまい'))) {
      if (nutrients.contains('糖質')) {
        // デザート類では、糖質を独立して計算（炭水化物とは別）
        // ただし、糖質の割合をより現実的に設定
        ratios['糖質'] = 0.40; // カロリーの40%が糖質由来（より現実的な値に調整）
        ratios['脂質'] = 0.35; // カロリーの35%が脂質由来（バター、生クリームなど）
        ratios['炭水化物'] = 0.15; // カロリーの15%が炭水化物由来（小麦粉など）
      }
    }
    
    // パンケーキやクレープなど、炭水化物系のデザートは炭水化物系の条件で処理される
    // ここでは追加の糖質計算はしない（重複を避ける）
    
    return ratios;
  }

  // 5大栄養素＋妊娠中に重要な栄養素のバランスを計算（カロリーベース）
  Map<String, double> _getNutritionBalance() {
    final entries = _getEntriesForPeriod();
    final nutritionCalories = <String, double>{
      '炭水化物': 0.0,
      'タンパク質': 0.0,
      '脂質': 0.0,
      'ビタミン': 0.0,
      'ミネラル': 0.0,
      'カルシウム': 0.0,
      '鉄分': 0.0,
      '糖質': 0.0,
    };

    double totalCalories = 0.0; // 全カロリー合計

    // 食べ物の名前から栄養素を推定し、カロリー情報から栄養素ごとのカロリーを計算
    for (var entry in entries) {
      if (entry.foodName.trim().isNotEmpty) {
        final nutrients = _getNutrientsFromFoodName(entry.foodName);
        
        // カロリー情報がある場合
        if (entry.calories != null && entry.calories! > 0) {
          final calories = entry.calories!;
          totalCalories += calories;
          
          // 栄養素ごとのカロリー配分を取得
          final ratios = _getNutritionCalorieRatios(entry.foodName, nutrients);
          
          // 各栄養素のカロリーを加算
          for (var nutrient in nutritionCalories.keys) {
            nutritionCalories[nutrient] = nutritionCalories[nutrient]! + (calories * (ratios[nutrient] ?? 0.0));
          }
        } else {
          // カロリー情報がない場合は、従来の方法（出現回数ベース）で補完
          // ただし、重みは小さくする（カロリー情報がある記録の平均カロリーを推定）
          final estimatedCalories = 300.0; // 1食分の平均カロリーを300kcalと推定
          totalCalories += estimatedCalories;
          
          final ratios = _getNutritionCalorieRatios(entry.foodName, nutrients);
          for (var nutrient in nutritionCalories.keys) {
            nutritionCalories[nutrient] = nutritionCalories[nutrient]! + (estimatedCalories * (ratios[nutrient] ?? 0.0));
          }
        }
      }
    }

    // カロリー合計が0の場合は空のマップを返す
    if (totalCalories == 0) {
      return {
        '炭水化物': 0.0,
        'タンパク質': 0.0,
        '脂質': 0.0,
        'ビタミン': 0.0,
        'ミネラル': 0.0,
        'カルシウム': 0.0,
        '鉄分': 0.0,
        '糖質': 0.0,
      };
    }

    // 各栄養素のカロリー割合を計算（全体のカロリーに対する割合）
    final nutritionBalance = <String, double>{};
    for (var entry in nutritionCalories.entries) {
      nutritionBalance[entry.key] = (entry.value / totalCalories) * 100;
    }

    return nutritionBalance;
  }

  // 不足している栄養素を取得（20%未満を不足と判定）
  List<String> _getDeficientNutrients() {
    final balance = _getNutritionBalance();
    final deficient = <String>[];
    const threshold = 20.0; // 20%未満を不足と判定

    for (var entry in balance.entries) {
      if (entry.value < threshold) {
        deficient.add(entry.key);
      }
    }

    return deficient;
  }

  // 栄養素の色を取得
  Color _getNutritionColor(String nutrient) {
    final colorMap = {
      '炭水化物': Colors.orange,
      'タンパク質': Colors.red,
      '脂質': Colors.purple,
      'ビタミン': Colors.green,
      'ミネラル': Colors.blue,
      'カルシウム': Colors.teal,
      '鉄分': Colors.deepOrange,
      '糖質': Colors.pink,
    };
    return colorMap[nutrient] ?? Colors.grey;
  }

  List<MapEntry<String, double?>> _getWeightData() {
    final appData = AppData();
    final List<MapEntry<String, double?>> weightData = [];
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final weight = appData.getWeightForDate(currentDate);
      if (weight != null) {
        weightData.add(MapEntry(
          DateFormat('MM/dd').format(currentDate),
          weight,
        ));
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return weightData;
  }

  // 日ごとのカロリー合計を計算
  Map<DateTime, double> _getDailyCalories() {
    final entries = _getEntriesForPeriod();
    final Map<DateTime, double> dailyCalories = {};
    
    for (var entry in entries) {
      final date = DateTime(entry.date.year, entry.date.month, entry.date.day);
      if (entry.calories != null) {
        dailyCalories[date] = (dailyCalories[date] ?? 0) + entry.calories!;
      }
    }
    return dailyCalories;
  }

  // 平均摂取カロリーを計算
  double? _getAverageCalories() {
    final dailyCalories = _getDailyCalories();
    if (dailyCalories.isEmpty) return null;
    
    final totalCalories = dailyCalories.values.reduce((a, b) => a + b);
    return totalCalories / dailyCalories.length;
  }

  // グラフ用の体重データを取得
  List<FlSpot> _getWeightSpots() {
    final appData = AppData();
    final List<FlSpot> spots = [];
    int index = 0;
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final weight = appData.getWeightForDate(currentDate);
      if (weight != null) {
        spots.add(FlSpot(index.toDouble(), weight));
      }
      index++;
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return spots;
  }

  // グラフ用の体温データを取得
  List<FlSpot> _getTemperatureSpots() {
    final appData = AppData();
    final List<FlSpot> spots = [];
    int index = 0;
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final temperature = appData.getTemperatureForDate(currentDate);
      if (temperature != null) {
        spots.add(FlSpot(index.toDouble(), temperature));
      }
      index++;
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return spots;
  }

  // 体温データを取得
  List<MapEntry<String, double?>> _getTemperatureData() {
    final appData = AppData();
    final List<MapEntry<String, double?>> temperatureData = [];
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final temperature = appData.getTemperatureForDate(currentDate);
      if (temperature != null) {
        temperatureData.add(MapEntry(
          DateFormat('MM/dd').format(currentDate),
          temperature,
        ));
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return temperatureData;
  }

  // グラフ用のカロリーデータを取得
  List<FlSpot> _getCalorieSpots() {
    final dailyCalories = _getDailyCalories();
    final List<FlSpot> spots = [];
    int index = 0;
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final calories = dailyCalories[DateTime(currentDate.year, currentDate.month, currentDate.day)];
      if (calories != null) {
        spots.add(FlSpot(index.toDouble(), calories));
      }
      index++;
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return spots;
  }

  // X軸のラベルを取得
  List<String> _getXAxisLabels() {
    final List<String> labels = [];
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      if (_selectedPeriod == '週') {
        // 週の場合は日付のみ
        labels.add('${currentDate.month}/${currentDate.day}');
      } else {
        // 月の場合は週ごと（7日ごと）にラベルを表示
        if (currentDate.day % 7 == 1 || currentDate.day == 1) {
          labels.add('${currentDate.month}/${currentDate.day}');
        } else {
          labels.add('');
        }
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    return labels;
  }

  String _formatDateWithWeekday(DateTime date) {
    final weekdayNames = ['月', '火', '水', '木', '金', '土', '日'];
    final weekday = weekdayNames[date.weekday - 1];
    return '${DateFormat('yyyy年MM月dd日').format(date)} ($weekday)';
  }

  // エクスポートダイアログを表示
  void _showExportDialog(BuildContext context) {
    String selectedFormat = 'CSV';
    bool includeMeals = true;
    bool includeWeights = true;
    bool includeTemperatures = true;
    bool includeHealthStatus = true;
    bool includeEchoPhotos = true;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('データエクスポート'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'エクスポート形式',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'CSV', label: Text('CSV')),
                    ButtonSegment(value: 'JSON', label: Text('JSON')),
                    ButtonSegment(value: 'PDF', label: Text('PDF')),
                  ],
                  selected: {selectedFormat},
                  onSelectionChanged: (Set<String> newSelection) {
                    setDialogState(() {
                      selectedFormat = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'エクスポートするデータ',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  title: const Text('食事記録'),
                  value: includeMeals,
                  onChanged: (value) {
                    setDialogState(() {
                      includeMeals = value ?? true;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  title: const Text('体重データ'),
                  value: includeWeights,
                  onChanged: (value) {
                    setDialogState(() {
                      includeWeights = value ?? true;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  title: const Text('体温データ'),
                  value: includeTemperatures,
                  onChanged: (value) {
                    setDialogState(() {
                      includeTemperatures = value ?? true;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  title: const Text('体調メモ'),
                  value: includeHealthStatus,
                  onChanged: (value) {
                    setDialogState(() {
                      includeHealthStatus = value ?? true;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                CheckboxListTile(
                  title: const Text('エコー写真情報'),
                  value: includeEchoPhotos,
                  onChanged: (value) {
                    setDialogState(() {
                      includeEchoPhotos = value ?? true;
                    });
                  },
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                const SizedBox(height: 8),
                Text(
                  '期間: ${DateFormat('yyyy-MM-dd').format(_selectedStartDate)} 〜 ${DateFormat('yyyy-MM-dd').format(_selectedEndDate)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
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
              onPressed: () async {
                Navigator.pop(context);
                await _executeExport(
                  context,
                  selectedFormat,
                  includeMeals,
                  includeWeights,
                  includeTemperatures,
                  includeHealthStatus,
                  includeEchoPhotos,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFC4A7F),
                foregroundColor: Colors.white,
              ),
              child: const Text('エクスポート'),
            ),
          ],
        ),
      ),
    );
  }

  // エクスポートを実行
  Future<void> _executeExport(
    BuildContext context,
    String format,
    bool includeMeals,
    bool includeWeights,
    bool includeTemperatures,
    bool includeHealthStatus,
    bool includeEchoPhotos,
  ) async {
    // mountedチェック
    if (!mounted || !context.mounted) {
      if (kDebugMode) {
        debugPrint('警告: mountedまたはcontext.mountedがfalseです');
      }
      return;
    }
    
    if (kDebugMode) {
      debugPrint('エクスポート開始: format=$format');
    }
    
    // ローディング表示（contextを保持）
    BuildContext? loadingDialogContext;
    if (kDebugMode) {
      debugPrint('ローディングダイアログを表示します...');
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        loadingDialogContext = dialogContext;
        if (kDebugMode) {
          debugPrint('ローディングダイアログのbuilderが呼ばれました');
        }
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );
    
    // ローディングダイアログが表示されるまで少し待機
    await Future.delayed(const Duration(milliseconds: 50));

    try {
      final exportService = ExportService();
      String? filePath;

      // エクスポート処理を実行
      if (format == 'CSV') {
        filePath = await exportService.exportToCSV(
          startDate: _selectedStartDate,
          endDate: _selectedEndDate,
          includeMeals: includeMeals,
          includeWeights: includeWeights,
          includeTemperatures: includeTemperatures,
          includeHealthStatus: includeHealthStatus,
          includeEchoPhotos: includeEchoPhotos,
        ).timeout(
          const Duration(seconds: 120),
          onTimeout: () {
            throw TimeoutException('エクスポート処理がタイムアウトしました。データ量が多い可能性があります。しばらく待ってから再度お試しください。');
          },
        );
      } else if (format == 'JSON') {
        filePath = await exportService.exportToJSON(
          startDate: _selectedStartDate,
          endDate: _selectedEndDate,
          includeMeals: includeMeals,
          includeWeights: includeWeights,
          includeTemperatures: includeTemperatures,
          includeHealthStatus: includeHealthStatus,
          includeEchoPhotos: includeEchoPhotos,
        ).timeout(
          const Duration(seconds: 120),
          onTimeout: () {
            throw TimeoutException('エクスポート処理がタイムアウトしました。データ量が多い可能性があります。しばらく待ってから再度お試しください。');
          },
        );
      } else if (format == 'PDF') {
        if (kDebugMode) {
          debugPrint('PDFエクスポートを開始します...');
        }
        // グラフ画像をキャプチャ（アプリ画面と同じ順序で）
        // グラフキャプチャはオプションとして、失敗してもPDFエクスポートは続行
        // グラフが存在しない場合でも順序を保つため、nullを追加
        List<Uint8List?> chartImagesWithNulls = [];
        
        // グラフキャプチャ処理（タイムアウト付き、エラーが発生しても続行）
        // 全体のタイムアウトを10秒に設定
        try {
          final captureFuture = Future(() async {
            if (kDebugMode) {
              debugPrint('グラフキャプチャを開始します...');
            }
            
            // レンダリングが完了するまで少し待機
            await Future.delayed(const Duration(milliseconds: 200));
            
            // グラフキャプチャ処理（順序を保つため、存在しない場合はnullを追加）
            // 1. 体重グラフをキャプチャ
            if (_weightChartKey.currentContext != null) {
              if (kDebugMode) {
                debugPrint('体重グラフのGlobalKeyのcontextが見つかりました。キャプチャを開始します...');
              }
              try {
                final weightImage = await _captureWidgetAsImage(_weightChartKey)
                    .timeout(const Duration(seconds: 3));
                chartImagesWithNulls.add(weightImage);
                if (weightImage != null && kDebugMode) {
                  debugPrint('体重グラフをキャプチャしました: ${weightImage.length} bytes');
                } else if (kDebugMode) {
                  debugPrint('体重グラフのキャプチャ結果がnullでした');
                }
              } catch (e) {
                chartImagesWithNulls.add(null);
                if (kDebugMode) {
                  debugPrint('体重グラフのキャプチャに失敗しました: $e');
                  debugPrint('エラーのスタックトレース: ${StackTrace.current}');
                }
              }
            } else {
              if (kDebugMode) {
                debugPrint('体重グラフのGlobalKeyのcontextが見つかりませんでした');
              }
              chartImagesWithNulls.add(null);
            }
            
            // 2. 体温グラフをキャプチャ
            if (_temperatureChartKey.currentContext != null) {
              try {
                final temperatureImage = await _captureWidgetAsImage(_temperatureChartKey)
                    .timeout(const Duration(seconds: 3));
                chartImagesWithNulls.add(temperatureImage);
                if (temperatureImage != null && kDebugMode) {
                  debugPrint('体温グラフをキャプチャしました: ${temperatureImage.length} bytes');
                }
              } catch (e) {
                chartImagesWithNulls.add(null);
                if (kDebugMode) {
                  debugPrint('体温グラフのキャプチャに失敗しました: $e');
                }
              }
            } else {
              chartImagesWithNulls.add(null);
            }
            
            // 3. 栄養バランスグラフをキャプチャ
            if (_nutritionChartKey.currentContext != null) {
              try {
                final nutritionImage = await _captureWidgetAsImage(_nutritionChartKey)
                    .timeout(const Duration(seconds: 3));
                chartImagesWithNulls.add(nutritionImage);
                if (nutritionImage != null && kDebugMode) {
                  debugPrint('栄養バランスグラフをキャプチャしました: ${nutritionImage.length} bytes');
                }
              } catch (e) {
                chartImagesWithNulls.add(null);
                if (kDebugMode) {
                  debugPrint('栄養バランスグラフのキャプチャに失敗しました: $e');
                }
              }
            } else {
              chartImagesWithNulls.add(null);
            }
            
            // 4. 円グラフ（食材カテゴリの統計）をキャプチャ
            if (_pieChartKey.currentContext != null) {
              try {
                final pieImage = await _captureWidgetAsImage(_pieChartKey)
                    .timeout(const Duration(seconds: 3));
                chartImagesWithNulls.add(pieImage);
                if (pieImage != null && kDebugMode) {
                  debugPrint('円グラフをキャプチャしました: ${pieImage.length} bytes');
                }
              } catch (e) {
                chartImagesWithNulls.add(null);
                if (kDebugMode) {
                  debugPrint('円グラフのキャプチャに失敗しました: $e');
                }
              }
            } else {
              chartImagesWithNulls.add(null);
            }
            
            // 5. タグ統計グラフ（記録回数）をキャプチャ
            if (_tagChartKey.currentContext != null) {
              try {
                final tagImage = await _captureWidgetAsImage(_tagChartKey)
                    .timeout(const Duration(seconds: 3));
                chartImagesWithNulls.add(tagImage);
                if (tagImage != null && kDebugMode) {
                  debugPrint('タグ統計グラフをキャプチャしました: ${tagImage.length} bytes');
                }
              } catch (e) {
                chartImagesWithNulls.add(null);
                if (kDebugMode) {
                  debugPrint('タグ統計グラフのキャプチャに失敗しました: $e');
                }
              }
            } else {
              chartImagesWithNulls.add(null);
            }
            
            if (kDebugMode) {
              final capturedCount = chartImagesWithNulls.where((img) => img != null).length;
              debugPrint('グラフ画像を${capturedCount}枚キャプチャしました（全${chartImagesWithNulls.length}件中）');
            }
          });
          
          await captureFuture.timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              if (kDebugMode) {
                debugPrint('グラフキャプチャがタイムアウトしました。続行します。');
              }
            },
          );
        } catch (e) {
          if (kDebugMode) {
            debugPrint('グラフキャプチャ処理でエラーが発生しましたが、続行します: $e');
          }
        }
        
        // nullを除外してUint8Listのリストに変換（順序を保持）
        // ただし、インデックスを保持するため、nullの場合は空のリストを追加
        final List<Uint8List?> chartImagesForPDF = List.from(chartImagesWithNulls);
        
        if (kDebugMode) {
          final capturedCount = chartImagesWithNulls.where((img) => img != null).length;
          debugPrint('PDFエクスポート処理を開始します...（グラフ画像: $capturedCount枚、全${chartImagesWithNulls.length}件中）');
          debugPrint('体重グラフ: ${chartImagesWithNulls[0] != null ? "あり" : "なし"}');
          debugPrint('体温グラフ: ${chartImagesWithNulls[1] != null ? "あり" : "なし"}');
          debugPrint('栄養バランス: ${chartImagesWithNulls[2] != null ? "あり" : "なし"}');
          debugPrint('円グラフ: ${chartImagesWithNulls[3] != null ? "あり" : "なし"}');
          debugPrint('記録回数: ${chartImagesWithNulls[4] != null ? "あり" : "なし"}');
        }
        
        // nullを除外してUint8Listのリストに変換（順序を保持するため、nullの場合はスキップ）
        final List<Uint8List> chartImages = chartImagesForPDF
            .whereType<Uint8List>()
            .toList();
        
        filePath = await exportService.exportToPDF(
          startDate: _selectedStartDate,
          endDate: _selectedEndDate,
          includeMeals: includeMeals,
          includeWeights: includeWeights,
          includeTemperatures: includeTemperatures,
          includeHealthStatus: includeHealthStatus,
          includeEchoPhotos: includeEchoPhotos,
          chartImages: chartImages,
          chartImagesWithNulls: chartImagesForPDF, // nullを含むリストも渡す
        ).timeout(
          const Duration(seconds: 120),
          onTimeout: () {
            throw TimeoutException('エクスポート処理がタイムアウトしました。データ量が多い可能性があります。しばらく待ってから再度お試しください。');
          },
        );
      }

      if (kDebugMode) {
        debugPrint('エクスポート処理完了: filePath=$filePath');
      }

      // エクスポート完了後の処理
      if (filePath != null) {
        // クロージャ内で使用するため、ローカル変数に保存
        final finalFilePath = filePath!;
        final finalFormat = format;
        
        if (kDebugMode) {
          debugPrint('エクスポート成功: $finalFilePath');
        }
        
        // 成功ダイアログ表示用のNavigatorStateを取得（ローディングダイアログのcontextから取得）
        NavigatorState? navigatorState;
        if (loadingDialogContext != null && loadingDialogContext!.mounted) {
          try {
            navigatorState = Navigator.of(loadingDialogContext!, rootNavigator: true);
          } catch (e) {
            if (kDebugMode) {
              debugPrint('loadingDialogContextからNavigator取得エラー: $e');
            }
          }
        }
        
        // フォールバック: contextから取得
        if (navigatorState == null && mounted && context.mounted) {
          try {
            navigatorState = Navigator.of(context, rootNavigator: true);
          } catch (e) {
            if (kDebugMode) {
              debugPrint('contextからNavigator取得エラー: $e');
            }
          }
        }
        
        // ローディングダイアログを閉じる
        if (loadingDialogContext != null && loadingDialogContext!.mounted) {
          Navigator.of(loadingDialogContext!).pop();
          loadingDialogContext = null; // クリア
        } else if (mounted && context.mounted) {
          try {
            Navigator.of(context, rootNavigator: true).pop();
          } catch (e) {
            if (kDebugMode) {
              debugPrint('ローディングダイアログを閉じる際のエラー: $e');
            }
          }
        }
        
        // ローディングダイアログが完全に閉じられるまで待機してから成功ダイアログを表示
        await Future.delayed(const Duration(milliseconds: 300));
        
        if (kDebugMode) {
          debugPrint('成功ダイアログを表示します: filePath=$finalFilePath, format=$finalFormat');
          debugPrint('navigatorState=${navigatorState != null ? "あり" : "なし"}');
          if (navigatorState != null) {
            debugPrint('navigatorState.context.mounted=${navigatorState.context.mounted}');
          }
        }
        
        // 確実に表示するため、try-catchで囲む
        try {
          // navigatorStateが有効か確認
          if (navigatorState != null && navigatorState.context.mounted) {
            if (kDebugMode) {
              debugPrint('navigatorState.context.mounted=true、直接表示を試みます');
            }
            // 次のフレームで確実に表示
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (navigatorState != null && navigatorState.context.mounted) {
                _showExportSuccessDialog(navigatorState!.context, finalFilePath, finalFormat);
              } else {
                if (kDebugMode) {
                  debugPrint('警告: addPostFrameCallback内でnavigatorStateが無効になりました');
                }
                // SnackBarで通知を試みる
                try {
                  if (navigatorState != null && navigatorState.context.mounted) {
                    ScaffoldMessenger.of(navigatorState.context).showSnackBar(
                      const SnackBar(
                        content: Text('エクスポートは成功しましたが、ダイアログの表示に失敗しました'),
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                } catch (_) {
                  // SnackBarの表示にも失敗した場合は何もしない
                }
              }
            });
          } else {
            if (kDebugMode) {
              debugPrint('警告: navigatorStateが無効です');
            }
            // SnackBarで通知を試みる
            try {
              if (navigatorState != null && navigatorState.context.mounted) {
                ScaffoldMessenger.of(navigatorState.context).showSnackBar(
                  const SnackBar(
                    content: Text('エクスポートは成功しましたが、ダイアログの表示に失敗しました'),
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            } catch (_) {
              // SnackBarの表示にも失敗した場合は何もしない
            }
          }
        } catch (e, stackTrace) {
          if (kDebugMode) {
            debugPrint('成功ダイアログ表示準備エラー: $e');
            debugPrint('スタックトレース: $stackTrace');
          }
          // エラーが発生した場合、SnackBarで通知を試みる
          try {
            if (navigatorState != null && navigatorState.context.mounted) {
              ScaffoldMessenger.of(navigatorState.context).showSnackBar(
                const SnackBar(
                  content: Text('エクスポートは成功しましたが、ダイアログの表示に失敗しました'),
                  duration: Duration(seconds: 3),
                ),
              );
            }
          } catch (_) {
            // SnackBarの表示にも失敗した場合は何もしない
          }
        }
      } else {
        if (kDebugMode) {
          debugPrint('エクスポート失敗: filePathがnull');
        }
        if (mounted && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('エクスポートに失敗しました'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('エクスポートエラー: $e');
        debugPrint('エラーのスタックトレース: ${StackTrace.current}');
      }
      
      // ローディングダイアログを閉じる（保持したcontextを使用）
      if (loadingDialogContext != null && loadingDialogContext!.mounted) {
        Navigator.of(loadingDialogContext!).pop();
      } else if (mounted && context.mounted) {
        try {
          Navigator.of(context).pop();
        } catch (navError) {
          if (kDebugMode) {
            debugPrint('ナビゲーターエラー: $navError');
          }
        }
      }
      
      if (mounted && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('エラー: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // グラフを画像としてキャプチャ（余白を追加して切れないようにする）
  Future<Uint8List?> _captureWidgetAsImage(GlobalKey key) async {
    try {
      // 少し待機してからレンダリングを確認
      await Future.delayed(const Duration(milliseconds: 100));
      
      final RenderRepaintBoundary? boundary = 
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      
      if (boundary == null) {
        if (kDebugMode) {
          debugPrint('グラフのRenderRepaintBoundaryが見つかりません');
        }
        return null;
      }
      
      // サイズが有効か確認
      if (!boundary.hasSize || boundary.size.isEmpty) {
        if (kDebugMode) {
          debugPrint('グラフのサイズが無効です');
        }
        return null;
      }
      
      // 余白を考慮して画像に変換（pixelRatioを下げて処理を軽くする）
      final ui.Image image = await boundary.toImage(pixelRatio: 2.0);
      
      // 画像を解放する前にデータを取得
      final ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose(); // メモリリークを防ぐ
      
      if (byteData == null) {
        if (kDebugMode) {
          debugPrint('グラフ画像の変換に失敗しました');
        }
        return null;
      }
      
      return byteData.buffer.asUint8List();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('グラフキャプチャエラー: $e');
      }
      return null;
    }
  }

  // エクスポート成功ダイアログを表示（簡素化版）
  void _showExportSuccessDialog(BuildContext context, String filePath, String format) {
    if (kDebugMode) {
      debugPrint('_showExportSuccessDialog呼び出し: format=$format, filePath=$filePath');
      debugPrint('context.mounted=${context.mounted}');
    }
    
    // contextが有効か確認
    if (!context.mounted) {
      if (kDebugMode) {
        debugPrint('警告: context.mountedがfalseのため、ダイアログを表示できません');
      }
      return;
    }
    
    if (kDebugMode) {
      debugPrint('showDialogを呼び出します（useRootNavigator: true）...');
    }
    
    try {
      // 確実に表示するため、rootNavigatorを使用
      showDialog(
        context: context,
        barrierDismissible: true,
        useRootNavigator: true,
        builder: (dialogContext) {
          if (kDebugMode) {
            debugPrint('成功ダイアログのbuilderが呼ばれました');
          }
          return AlertDialog(
            title: const Text('エクスポート完了'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('データをエクスポートしました。'),
                const SizedBox(height: 16),
                Text(
                  'ファイルパス:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  filePath,
                  style: const TextStyle(fontSize: 10),
                ),
                const SizedBox(height: 16),
                const Text(
                  '※ シミュレーターでは「ファイル」アプリへの保存が制限される場合があります。\n'
                  'メールやAirDropで送信するか、実機でテストしてください。',
                  style: TextStyle(fontSize: 12, color: Colors.orange),
                ),
              ],
            ),
            actions: [
              // PDFファイルの場合は内容を確認できないため、ボタンを条件付きで表示
              if (format != 'PDF')
                TextButton(
                  onPressed: () async {
                    // ファイルの内容を読み込んで表示
                    try {
                      final file = File(filePath);
                      if (await file.exists()) {
                        final content = await file.readAsString();
                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          _showFileContentDialog(dialogContext, content, format);
                        }
                      }
                    } catch (e) {
                      if (dialogContext.mounted) {
                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text('ファイルの読み込みに失敗しました: $e'),
                            duration: const Duration(seconds: 3),
                          ),
                        );
                      }
                    }
                  },
                  child: const Text('内容を確認'),
                ),
              TextButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  // 共有ダイアログを表示
                  try {
                    final exportService = ExportService();
                    await exportService.shareFile(filePath, context: dialogContext);
                  } catch (shareError) {
                    if (kDebugMode) {
                      debugPrint('共有エラー: $shareError');
                    }
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('共有に失敗しました'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  }
                },
                child: const Text('共有する'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFC4A7F),
                  foregroundColor: Colors.white,
                ),
                child: const Text('閉じる'),
              ),
            ],
          );
        },
      );
      
      if (kDebugMode) {
        debugPrint('showDialog呼び出し完了');
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('showDialog呼び出しエラー: $e');
        debugPrint('スタックトレース: ${StackTrace.current}');
      }
      // エラーが発生した場合、SnackBarで通知
      if (mounted) {
        try {
          final navigator = Navigator.of(context, rootNavigator: true);
          if (navigator.context.mounted) {
            ScaffoldMessenger.of(navigator.context).showSnackBar(
              const SnackBar(
                content: Text('エクスポートは成功しましたが、ダイアログの表示に失敗しました'),
                duration: Duration(seconds: 3),
              ),
            );
          }
        } catch (_) {
          // SnackBarの表示にも失敗した場合は何もしない
        }
      }
    }
  }

  // ファイル内容を表示するダイアログ
  void _showFileContentDialog(BuildContext context, String content, String format) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('エクスポートされたデータ ($format)'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: content));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('内容をクリップボードにコピーしました')),
              );
            },
            child: const Text('コピー'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFC4A7F),
              foregroundColor: Colors.white,
            ),
            child: const Text('閉じる'),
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

  // 体重アラートをチェック（増えすぎ/減りすぎ）- 1か月あたりの増加率を考慮
  Map<String, dynamic>? _checkWeightAlert() {
    final appData = AppData();
    final profile = appData.userProfile;
    final targetWeight = profile?.targetWeight;
    final currentWeight = profile?.currentWeight;
    
    if (profile == null || targetWeight == null || currentWeight == null) {
      return null;
    }
    
    // 期間内の体重データを取得
    final weightData = _getWeightData();
    if (weightData.isEmpty) return null;
    
    // 最新の体重を取得（日付順にソートされているので最後の要素）
    final latestWeight = weightData.last.value;
    if (latestWeight == null) return null;
    
    // 選択された期間に応じて、期間内の体重変化を計算
    final isWeekly = _selectedPeriod == '週';
    final daysDiff = _selectedEndDate.difference(_selectedStartDate).inDays;
    final weeksDiff = daysDiff / 7.0;
    
    // 期間内の最初と最後の体重を取得
    final firstWeight = weightData.isNotEmpty ? weightData.first.value : null;
    final periodWeightChange = (firstWeight != null && latestWeight != null) 
        ? latestWeight - firstWeight 
        : 0.0;
    
    // 現在の妊娠週数を取得
    final pregnancyWeek = profile.getCurrentPregnancyWeek() ?? 0;
    
    // 出産予定日までの残り週数を計算
    final dueDate = profile.dueDate;
    int remainingWeeks = 0;
    if (dueDate != null) {
      final now = DateTime.now();
      final daysDiff = dueDate.difference(now).inDays;
      remainingWeeks = (daysDiff / 7).ceil();
      if (remainingWeeks < 0) remainingWeeks = 0;
      if (remainingWeeks > 40) remainingWeeks = 40;
    } else {
      // 出産予定日がない場合は、40週から現在の週数を引く
      remainingWeeks = 40 - pregnancyWeek;
      if (remainingWeeks < 0) remainingWeeks = 0;
    }
    
    // 目標体重までの残りの増加量
    final remainingIncrease = targetWeight - currentWeight;
    
    // 残り週数が0以下の場合（臨月を過ぎている場合）
    if (remainingWeeks <= 0) {
      // 既に臨月を過ぎている場合、目標体重との直接比較
      final difference = latestWeight - targetWeight;
      if (difference.abs() >= 2.0) {
        if (difference > 0) {
          // 1-1. 目標体重より多い場合
          return {
            'type': 'over',
            'message': '現在の体重は、目標体重より 約${difference.toStringAsFixed(1)}kg多い状態です。体調とあわせて、目安としてご確認ください。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
            'weight': latestWeight,
            'target': targetWeight,
            'difference': difference,
          };
        } else {
          // 1-2. 目標体重より少ない場合
          return {
            'type': 'under',
            'message': '現在の体重は、目標体重より 約${(-difference).toStringAsFixed(1)}kg少ない状態です。体調や食事の様子を振り返る目安としてご覧ください。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
            'weight': latestWeight,
            'target': targetWeight,
            'difference': difference,
          };
        }
      }
      return null;
    }
    
    // 1か月あたりの推奨増加量を計算（残り週数を月数に変換：1か月 = 4週間）
    final remainingMonths = remainingWeeks / 4.0;
    final recommendedMonthlyIncrease = remainingIncrease / remainingMonths;
    
    // 妊娠週数に応じた1か月あたりの推奨増加量の範囲
    double minMonthlyIncrease, maxMonthlyIncrease;
    if (pregnancyWeek <= 12) {
      // 初期：1か月あたり0.5-1.0kg（1.5kg / 3か月）
      minMonthlyIncrease = 0.3;
      maxMonthlyIncrease = 1.0;
    } else if (pregnancyWeek <= 27) {
      // 中期：1か月あたり1.0-1.5kg（4.5kg / 3か月）
      minMonthlyIncrease = 1.0;
      maxMonthlyIncrease = 1.8;
    } else {
      // 後期：1か月あたり1.0-2.0kg（週数に応じて調整）
      minMonthlyIncrease = 1.0;
      maxMonthlyIncrease = 2.0;
    }
    
    // 選択された期間に応じて、現在の増加ペースを計算
    double currentIncrease;
    String unit;
    if (isWeekly && weeksDiff > 0) {
      // 週選択時：1週間あたりの増加ペースを計算
      currentIncrease = periodWeightChange / weeksDiff;
      unit = '週';
    } else {
      // 月選択時：1か月あたりの増加ペースを計算
      final totalIncrease = latestWeight - currentWeight;
      final elapsedWeeks = pregnancyWeek;
      final elapsedMonths = elapsedWeeks > 0 ? elapsedWeeks / 4.0 : 1.0;
      currentIncrease = elapsedMonths > 0 ? totalIncrease / elapsedMonths : 0.0;
      unit = '月';
    }
    
    // 週選択時の推奨範囲を週単位に変換
    double minIncrease, maxIncrease;
    if (isWeekly) {
      minIncrease = minMonthlyIncrease / 4.0; // 1週間あたり
      maxIncrease = maxMonthlyIncrease / 4.0;
    } else {
      minIncrease = minMonthlyIncrease;
      maxIncrease = maxMonthlyIncrease;
    }
    
    // アラート判定（選択された期間に応じた単位で表示）
    if (isWeekly && weeksDiff > 0) {
      // 週選択時：期間内の増加ペースを評価
      if (currentIncrease > maxIncrease * 1.3) {
        // 2-1. 増加ペースが速すぎる場合
        return {
          'type': 'over',
          'message': 'この期間の増加ペースが1週あたり${currentIncrease.toStringAsFixed(2)}kgと、推奨されている目安より やや速めの傾向があります。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
          'weight': latestWeight,
          'target': targetWeight,
          'recommendedMonthly': recommendedMonthlyIncrease,
          'currentMonthly': currentIncrease,
          'unit': unit,
        };
      } else if (currentIncrease < minIncrease * 0.7 && weeksDiff >= 1.0) {
        // 2-2. 増加ペースが遅すぎる場合
        return {
          'type': 'under',
          'message': 'この期間の増加ペースが1週あたり${currentIncrease.toStringAsFixed(2)}kgと、推奨されている目安より ゆるやかな傾向があります。体調とあわせて、参考にしてください。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
          'weight': latestWeight,
          'target': targetWeight,
          'recommendedMonthly': recommendedMonthlyIncrease,
          'currentMonthly': currentIncrease,
          'unit': unit,
        };
      }
    } else {
      // 月選択時：1か月あたりの増加ペースを評価
      if (recommendedMonthlyIncrease > maxMonthlyIncrease * 1.2) {
        // 3-1. 推奨増加量が上限を大幅に超えている場合
        return {
          'type': 'over',
          'message': '目標体重に近づくためには、1か月あたり約${recommendedMonthlyIncrease.toStringAsFixed(1)}kg の増加が目安になります。これは、一般的な推奨範囲より やや多めです。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
          'weight': latestWeight,
          'target': targetWeight,
          'recommendedMonthly': recommendedMonthlyIncrease,
          'currentMonthly': currentIncrease,
          'unit': unit,
        };
      } else if (recommendedMonthlyIncrease < minMonthlyIncrease * 0.8) {
        // 3-2. 推奨増加量が下限を下回っている場合
        return {
          'type': 'under',
          'message': '目標体重に近づくためには、1か月あたり約${recommendedMonthlyIncrease.toStringAsFixed(1)}kg の増加が目安になります。推奨範囲より 控えめなペースです。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
          'weight': latestWeight,
          'target': targetWeight,
          'recommendedMonthly': recommendedMonthlyIncrease,
          'currentMonthly': currentIncrease,
          'unit': unit,
        };
      } else if (currentIncrease > maxMonthlyIncrease * 1.3) {
        // 3-3. 現在の増加ペースが速すぎる場合
        return {
          'type': 'over',
          'message': '現在の体重増加ペースは、1か月あたり約${currentIncrease.toStringAsFixed(1)}kg と、推奨されている目安より 少し速めです。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
          'weight': latestWeight,
          'target': targetWeight,
          'recommendedMonthly': recommendedMonthlyIncrease,
          'currentMonthly': currentIncrease,
          'unit': unit,
        };
      } else if (currentIncrease < minMonthlyIncrease * 0.7) {
        // 3-4. 現在の増加ペースが遅すぎる場合
        final elapsedWeeks = pregnancyWeek;
        final elapsedMonths = elapsedWeeks > 0 ? elapsedWeeks / 4.0 : 1.0;
        if (elapsedMonths > 1.0) {
          return {
            'type': 'under',
            'message': '現在の体重増加ペースは、1か月あたり約${currentIncrease.toStringAsFixed(1)}kg と、推奨されている目安より ゆるやかです。⭐️この表示は目安です。体調や気になることがある場合は、医師や助産師にご相談ください。',
            'weight': latestWeight,
            'target': targetWeight,
            'recommendedMonthly': recommendedMonthlyIncrease,
            'currentMonthly': currentIncrease,
            'unit': unit,
          };
        }
      }
    }
    
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final entries = _getEntriesForPeriod();
    final groupedEntries = _groupEntriesByDate(entries);
    final totalEntries = _getTotalEntries();
    final mealStats = _getMealTypeStats();
    final weightData = _getWeightData();
    final temperatureData = _getTemperatureData();
    final averageCalories = _getAverageCalories();
    final weightSpots = _getWeightSpots();
    final temperatureSpots = _getTemperatureSpots();
    final xAxisLabels = _getXAxisLabels();
    final tagStats = _getTagStats();
    final tagPercentages = _getTagPercentages();
    // タグ統計の詳細リスト（上位10件）
    final sortedTagEntries = tagStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topTagEntries = sortedTagEntries.take(10).toList();
    // 栄養バランス
    final nutritionBalance = _getNutritionBalance();
    final deficientNutrients = _getDeficientNutrients();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('振り返り'),
        actions: [
          Builder(
            builder: (context) {
              final premiumService = PremiumService();
              final isPremium = premiumService.isPremium;
              
              if (isPremium) {
                return IconButton(
                  icon: const Icon(Icons.file_download),
                  tooltip: 'データエクスポート',
                  onPressed: () => _showExportDialog(context),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 期間選択
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '期間',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (context) {
                        final premiumService = PremiumService();
                        final isPremium = premiumService.isPremium;
                        
                        // 無料版で「月」が選択されている場合は「週」に戻す
                        if (!isPremium && _selectedPeriod == '月') {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) {
                              setState(() {
                                _selectedPeriod = '週';
                                _selectedStartDate = DateTime.now();
                                _updateDateRange();
                              });
                            }
                          });
                        }
                        
                        return Row(
                          children: [
                            Expanded(
                              child: SegmentedButton<String>(
                                segments: [
                                  const ButtonSegment(value: '週', label: Text('週')),
                                  ButtonSegment(
                                    value: '月',
                                    label: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text('月'),
                                        if (!isPremium) ...[
                                          const SizedBox(width: 4),
                                          Icon(Icons.lock, size: 14, color: Colors.grey.shade600),
                                        ],
                                      ],
                                    ),
                                    enabled: isPremium,
                                  ),
                                ],
                                selected: {_selectedPeriod},
                                onSelectionChanged: (Set<String> newSelection) {
                                  final newPeriod = newSelection.first;
                                  
                                  // 無料版で「月」を選択しようとした場合
                                  if (!isPremium && newPeriod == '月') {
                                    _showUpgradeDialog(
                                      context,
                                      '月次振り返りはプレミアム版の機能です',
                                      '無料版では週次のみ利用できます。\nプレミアム版にアップグレードすると、週次・月次・年次の振り返りが利用できます。',
                                    );
                                    return;
                                  }
                                  
                                  setState(() {
                                    _selectedPeriod = newPeriod;
                                    if (_selectedPeriod == '週') {
                                      // 週に切り替えたときは今週から開始
                                      _selectedStartDate = DateTime.now();
                                    } else {
                                      // 月に切り替えたときは今月から開始
                                      final now = DateTime.now();
                                      _selectedStartDate = DateTime(now.year, now.month, 1);
                                    }
                                    _updateDateRange();
                                  });
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () {
                            if (_selectedPeriod == '週') {
                              _changeWeek(-1);
                            } else {
                              _changeMonth(-1);
                            }
                          },
                        ),
                        Expanded(
                          child: Text(
                            _selectedPeriod == '週'
                                ? '${DateFormat('yyyy年MM月dd日').format(_selectedStartDate)} 〜 ${DateFormat('yyyy年MM月dd日').format(_selectedEndDate)}'
                                : DateFormat('yyyy年MM月').format(_selectedStartDate),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () {
                            if (_selectedPeriod == '週') {
                              _changeWeek(1);
                            } else {
                              _changeMonth(1);
                            }
                            // 未来の日付は選択できないようにする
                            if (_selectedStartDate.isAfter(DateTime.now())) {
                              if (_selectedPeriod == '週') {
                                _changeWeek(-1);
                              } else {
                                _changeMonth(-1);
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('未来の期間は選択できません')),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // タグフィルタリング
            if (_isTagFilterActive) ...[
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.filter_alt, color: Colors.blue.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _selectedTags.map((tag) {
                            return Chip(
                              label: Text(tag),
                              deleteIcon: const Icon(Icons.close, size: 18),
                              onDeleted: () => _toggleTag(tag),
                              backgroundColor: Colors.blue.shade100,
                            );
                          }).toList(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearTagFilter,
                        tooltip: 'フィルタをクリア',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 統計情報
            Card(
              color: Colors.pink.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '統計',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatItem(
                            '記録数',
                            '$totalEntries',
                            Icons.restaurant,
                          ),
                        ),
                        Expanded(
                          child: _buildStatItem(
                            '記録日数',
                            '${groupedEntries.length}',
                            Icons.calendar_today,
                          ),
                        ),
                      ],
                    ),
                    if (mealStats.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        '食事の種類',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...mealStats.entries.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key),
                              Text(
                                '${entry.value}回',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    if (averageCalories != null) ...[
                      const SizedBox(height: 16),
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
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  const Text(
                                    '1日の平均摂取カロリー:',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${averageCalories.toStringAsFixed(0)} kcal',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // 体調と気持ちの統計
                    _buildHealthStatusSummary(),
                    if (weightData.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        '体重記録',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...weightData.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key),
                              Text(
                                '${entry.value!.toStringAsFixed(1)} kg',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    if (temperatureData.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      const Text(
                        '体温記録',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...temperatureData.map((entry) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key),
                              Text(
                                '${entry.value!.toStringAsFixed(1)} ℃',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // メンタルアドバイス（月選択時のみ）
            if (_selectedPeriod == '月') ...[
              _buildMentalAdvice(),
              const SizedBox(height: 16),
            ],

            // 体調メモセクション
            _buildHealthMemoSection(),

            // 体重グラフ
            if (weightSpots.isNotEmpty) ...[
              Card(
                color: Colors.pink.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '体重グラフ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // 体重アラート
                      Builder(
                        builder: (context) {
                          final alert = _checkWeightAlert();
                          if (alert != null) {
                            final isOver = alert['type'] == 'over';
                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isOver ? Colors.orange.shade50 : Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isOver ? Colors.orange.shade300 : Colors.blue.shade300,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isOver ? Icons.warning_amber_rounded : Icons.info_outline,
                                    color: isOver ? Colors.orange.shade700 : Colors.blue.shade700,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          isOver ? '体重の増加ペースに注意が必要です' : '体重の増加ペースが遅い可能性があります',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: isOver ? Colors.orange.shade700 : Colors.blue.shade700,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          alert['message'] as String,
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        const SizedBox(height: 4),
                                        if (alert['recommendedMonthly'] != null) ...[
                                          Builder(
                                            builder: (context) {
                                              final unit = alert['unit'] as String? ?? '月';
                                              final isWeekly = unit == '週';
                                              final recommendedValue = alert['recommendedMonthly'] as double;
                                              final displayValue = isWeekly ? recommendedValue / 4.0 : recommendedValue;
                                              final decimalPlaces = isWeekly ? 2 : 1;
                                              
                                              return Text(
                                                '推奨増加ペース: ${displayValue.toStringAsFixed(decimalPlaces)} kg/$unit',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600,
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 2),
                                          if (alert['currentMonthly'] != null)
                                            Builder(
                                              builder: (context) {
                                                final unit = alert['unit'] as String? ?? '月';
                                                final isWeekly = unit == '週';
                                                final currentValue = alert['currentMonthly'] as double;
                                                final decimalPlaces = isWeekly ? 2 : 1;
                                                
                                                return Text(
                                                  '現在の増加ペース: ${currentValue.toStringAsFixed(decimalPlaces)} kg/$unit',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                );
                                              },
                                            ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          '目標体重（臨月）: ${(alert['target'] as double).toStringAsFixed(1)} kg',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                      RepaintBoundary(
                        key: _weightChartKey,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            height: 200,
                            child: LineChart(
                            LineChartData(
                              gridData: FlGridData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        '${value.toStringAsFixed(1)}',
                                        style: const TextStyle(fontSize: 8),
                                      );
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                    getTitlesWidget: (value, meta) {
                                      final index = value.toInt();
                                      if (index >= 0 && index < xAxisLabels.length) {
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(
                                            xAxisLabels[index],
                                            style: const TextStyle(fontSize: 8),
                                          ),
                                        );
                                      }
                                      return const Text('');
                                    },
                                  ),
                                ),
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(show: true),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: weightSpots,
                                  isCurved: true,
                                  color: Colors.pink,
                                  barWidth: 3,
                                  dotData: FlDotData(show: true),
                                  belowBarData: BarAreaData(show: false),
                                ),
                              ],
                              minY: weightSpots.isEmpty 
                                  ? 0 
                                  : weightSpots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 1,
                              maxY: weightSpots.isEmpty 
                                  ? 100 
                                  : weightSpots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 1,
                            ),
                          ),
                        ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 体温グラフ
            if (temperatureSpots.isNotEmpty) ...[
              Card(
                color: Colors.orange.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '体温グラフ',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      RepaintBoundary(
                        key: _temperatureChartKey,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            height: 200,
                            child: LineChart(
                            LineChartData(
                              gridData: FlGridData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        '${value.toStringAsFixed(1)}',
                                        style: const TextStyle(fontSize: 8),
                                      );
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 30,
                                    getTitlesWidget: (value, meta) {
                                      final index = value.toInt();
                                      if (index >= 0 && index < xAxisLabels.length) {
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(
                                            xAxisLabels[index],
                                            style: const TextStyle(fontSize: 8),
                                          ),
                                        );
                                      }
                                      return const Text('');
                                    },
                                  ),
                                ),
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(show: true),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: temperatureSpots,
                                  isCurved: true,
                                  color: Colors.orange,
                                  barWidth: 3,
                                  dotData: FlDotData(show: true),
                                  belowBarData: BarAreaData(show: false),
                                ),
                              ],
                              minY: temperatureSpots.isEmpty 
                                  ? 35.0 
                                  : temperatureSpots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 0.5,
                              maxY: temperatureSpots.isEmpty 
                                  ? 38.0 
                                  : temperatureSpots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 0.5,
                            ),
                          ),
                        ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 栄養バランスセクション
            RepaintBoundary(
              key: _nutritionChartKey,
              child: Card(
                color: Colors.amber.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                    Row(
                      children: [
                        const Text(
                          '栄養バランス',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.restaurant_menu,
                          size: 20,
                          color: Colors.amber.shade700,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    
                    // 不足警告
                    if (deficientNutrients.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300, width: 1),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Colors.red.shade700,
                              size: 24,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '不足している栄養素があります',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: deficientNutrients.map((nutrient) {
                                      return Chip(
                                        label: Text(
                                          nutrient,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                        backgroundColor: Colors.red.shade100,
                                        padding: EdgeInsets.zero,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                      );
                                    }).toList(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    
                    // 栄養素のバランス表示（5大栄養素＋カルシウム・鉄分・糖質）
                    // すべての栄養素を表示（値が0でも表示）
                    ...['炭水化物', 'タンパク質', '脂質', 'ビタミン', 'ミネラル', 'カルシウム', '鉄分', '糖質'].map((nutrient) {
                      final percentage = nutritionBalance[nutrient] ?? 0.0;
                      final isDeficient = deficientNutrients.contains(nutrient);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 16,
                                      height: 16,
                                      decoration: BoxDecoration(
                                        color: _getNutritionColor(nutrient),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      nutrient,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: isDeficient ? Colors.red.shade700 : Colors.black87,
                                      ),
                                    ),
                                    if (isDeficient) ...[
                                      const SizedBox(width: 4),
                                      Icon(
                                        Icons.warning,
                                        size: 16,
                                        color: Colors.red.shade700,
                                      ),
                                    ],
                                  ],
                                ),
                                Text(
                                  '${percentage.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: isDeficient ? Colors.red.shade700 : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: percentage / 100,
                                minHeight: 8,
                                backgroundColor: Colors.grey.shade200,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isDeficient 
                                      ? Colors.red.shade400 
                                      : _getNutritionColor(nutrient),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    
                    // 目標値の説明
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '各栄養素が記録の20%以上を占めることが目標です',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ),
            ),
            const SizedBox(height: 16),

            // タグ統計セクション
            if (tagStats.isNotEmpty) ...[
              Card(
                color: Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '食材カテゴリの統計',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // 円グラフ
                      if (tagPercentages.isNotEmpty) ...[
                        RepaintBoundary(
                          key: _pieChartKey,
                          child: SizedBox(
                            height: 250,
                            child: PieChart(
                              PieChartData(
                                sections: _buildPieChartSections(tagPercentages),
                                sectionsSpace: 2,
                                centerSpaceRadius: 40,
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        Container(
                          height: 250,
                          alignment: Alignment.center,
                          child: Text(
                            'タグが登録されていません',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      
                      // 凡例
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tagPercentages.entries.map((entry) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: _getTagColor(entry.key),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${entry.key}: ${entry.value.toStringAsFixed(1)}%',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      
                      // 棒グラフ
                      const Text(
                        '記録回数',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      RepaintBoundary(
                        key: _tagChartKey,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: SizedBox(
                            height: 200,
                            child: BarChart(
                            BarChartData(
                              alignment: BarChartAlignment.spaceAround,
                              maxY: tagStats.values.isEmpty 
                                  ? 10 
                                  : tagStats.values.reduce((a, b) => a > b ? a : b).toDouble() + 2,
                              barTouchData: BarTouchData(enabled: false),
                              titlesData: FlTitlesData(
                                show: true,
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      final index = value.toInt();
                                      final tags = tagStats.keys.toList();
                                      if (index >= 0 && index < tags.length) {
                                        final tag = tags[index];
                                        // 長い文字列（4文字以上）の場合は改行を入れる
                                        String displayText = tag;
                                        if (tag.length >= 4) {
                                          final mid = (tag.length / 2).ceil();
                                          displayText = '${tag.substring(0, mid)}\n${tag.substring(mid)}';
                                        }
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Text(
                                            displayText,
                                            style: const TextStyle(fontSize: 8),
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        );
                                      }
                                      return const Text('');
                                    },
                                    reservedSize: 40,
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 40,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        value.toInt().toString(),
                                        style: const TextStyle(fontSize: 10),
                                      );
                                    },
                                  ),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              gridData: FlGridData(show: true),
                              borderData: FlBorderData(show: true),
                              barGroups: tagStats.entries.toList().asMap().entries.map((entry) {
                                final index = entry.key;
                                final tagEntry = entry.value;
                                return BarChartGroupData(
                                  x: index,
                                  barRods: [
                                    BarChartRodData(
                                      toY: tagEntry.value.toDouble(),
                                      color: _getTagColor(tagEntry.key),
                                      width: 20,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(4),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                      ),
                      const SizedBox(height: 16),
                      
                      // タグ別の詳細リスト
                      const Text(
                        '詳細',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...topTagEntries.map((entry) {
                        final percentage = tagPercentages[entry.key] ?? 0.0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: _getTagColor(entry.key),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(entry.key),
                                ],
                              ),
                              Row(
                                children: [
                                  Text(
                                    '${entry.value}回',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '(${percentage.toStringAsFixed(1)}%)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 記録一覧
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '記録一覧',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _isTagFilterActive ? Icons.filter_alt : Icons.filter_alt_outlined,
                    color: _isTagFilterActive ? Colors.pink : Colors.grey,
                  ),
                  tooltip: 'タグでフィルタ',
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      builder: (context) => _buildTagFilterSheet(),
                    ).then((_) {
                      // シートが閉じられたら親の状態を更新
                      setState(() {
                        _isTagFilterActive = _selectedTags.isNotEmpty;
                      });
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // タグフィルタリング
            if (_isTagFilterActive) ...[
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.filter_alt, color: Colors.blue.shade700, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _selectedTags.map((tag) {
                            return Chip(
                              label: Text(tag),
                              deleteIcon: const Icon(Icons.close, size: 18),
                              onDeleted: () => _toggleTag(tag),
                              backgroundColor: Colors.blue.shade100,
                            );
                          }).toList(),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearTagFilter,
                        tooltip: 'フィルタをクリア',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],

            if (groupedEntries.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.restaurant_menu,
                          size: 48,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'この期間の記録はありません',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...groupedEntries.entries.map((dateEntry) {
                final date = dateEntry.key;
                final dayEntries = dateEntry.value;
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ExpansionTile(
                    leading: const Icon(Icons.restaurant, color: Colors.pink),
                    title: Text(
                      _formatDateWithWeekday(date),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${dayEntries.length}件の記録'),
                    children: dayEntries.map((entry) {
                      return ListTile(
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
                            if (entry.photoPaths.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Row(
                                  children: [
                                    const Icon(Icons.photo, size: 16),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${entry.photoPaths.length}枚の写真',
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
                      );
                    }).toList(),
                  ),
                );
              }),
          ],
        ),
      ),
          // ペンギンの羽ばたきアニメーション
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _penguinAnimationController,
                  builder: (context, child) {
                    // フレームに応じて画像を切り替え（0=penguin_right2.png, 1=penguin_right3.png）
                    // AnimationControllerの値が0.5未満なら0、0.5以上なら1
                    final controllerValue = _penguinAnimationController.value;
                    final frame = controllerValue < 0.5 ? 0 : 1;
                    final imagePath = frame == 0 
                        ? 'assets/images/penguin_right2.png'
                        : 'assets/images/penguin_right3.png';
                    
                    return Image.asset(
                      imagePath,
                      width: 80,
                      height: 80,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 期間内の「シクシク」または「モヤモヤ」の日数をカウント
  int _getNegativeMoodDays() {
    final appData = AppData();
    int count = 0;
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final healthStatus = appData.getHealthStatusForDate(currentDate);
      if (healthStatus?.mood == 'シクシク' || healthStatus?.mood == 'モヤモヤ') {
        count++;
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    
    return count;
  }

  // 体調と気持ちの統計を表示
  Widget _buildHealthStatusSummary() {
    final appData = AppData();
    final healthStatuses = <String, HealthStatus>{};
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final healthStatus = appData.getHealthStatusForDate(currentDate);
      if (healthStatus != null && 
          (healthStatus.conditionIcon.isNotEmpty || 
           healthStatus.mood != null || 
           healthStatus.symptoms.isNotEmpty ||
           (healthStatus.memo != null && healthStatus.memo!.isNotEmpty))) {
        final dateStr = DateFormat('yyyy-MM-dd').format(currentDate);
        healthStatuses[dateStr] = healthStatus;
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    
    if (healthStatuses.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Text(
          '体調と気持ち',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...healthStatuses.entries.map((entry) {
          final dateStr = entry.key;
          final status = entry.value;
          
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.pink.shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    if (status.conditionIcon.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: status.conditionIcon == '元気' 
                              ? Colors.green.shade100
                              : status.conditionIcon == 'まあまあ'
                                  ? Colors.orange.shade100
                                  : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          status.conditionIcon,
                          style: TextStyle(
                            fontSize: 12,
                            color: status.conditionIcon == '元気' 
                                ? Colors.green.shade700
                                : status.conditionIcon == 'まあまあ'
                                    ? Colors.orange.shade700
                                    : Colors.red.shade700,
                          ),
                        ),
                      ),
                    ],
                    if (status.mood != null && status.mood!.isNotEmpty) ...[
                      Builder(
                        builder: (context) {
                          // 気持ちの値に応じて色を決定
                          Color backgroundColor;
                          Color textColor;
                          Color iconColor;
                          
                          switch (status.mood) {
                            case 'ニコニコ':
                              backgroundColor = Colors.pink.shade100;
                              textColor = Colors.pink.shade700;
                              iconColor = Colors.pink.shade700;
                              break;
                            case 'スッキリ':
                              backgroundColor = Colors.green.shade100;
                              textColor = Colors.green.shade700;
                              iconColor = Colors.green.shade700;
                              break;
                            case 'シクシク':
                              backgroundColor = Colors.blue.shade100;
                              textColor = Colors.blue.shade700;
                              iconColor = Colors.blue.shade700;
                              break;
                            case 'モヤモヤ':
                              backgroundColor = Colors.purple.shade100;
                              textColor = Colors.purple.shade700;
                              iconColor = Colors.purple.shade700;
                              break;
                            case '明るい':
                              backgroundColor = Colors.pink.shade100;
                              textColor = Colors.pink.shade700;
                              iconColor = Colors.pink.shade700;
                              break;
                            case '普通':
                              backgroundColor = Colors.grey.shade200;
                              textColor = Colors.grey.shade700;
                              iconColor = Colors.grey.shade700;
                              break;
                            default:
                              // 悲しい、落ち込んでいる、その他
                              backgroundColor = Colors.blue.shade100;
                              textColor = Colors.blue.shade700;
                              iconColor = Colors.blue.shade700;
                              break;
                          }
                          
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.favorite,
                                  size: 14,
                                  color: iconColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  status.mood!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    if (status.symptoms.isNotEmpty) ...[
                      ...status.symptoms.map((symptom) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.purple.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            symptom,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.purple.shade700,
                            ),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
                if (status.memo != null && status.memo!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    status.memo!,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  // 体調メモセクションを表示
  Widget _buildHealthMemoSection() {
    final appData = AppData();
    final healthMemos = <MapEntry<String, String>>[];
    
    var currentDate = _selectedStartDate;
    while (currentDate.isBefore(_selectedEndDate.add(const Duration(days: 1)))) {
      final healthStatus = appData.getHealthStatusForDate(currentDate);
      if (healthStatus?.memo != null && healthStatus!.memo!.isNotEmpty) {
        final dateStr = DateFormat('yyyy-MM-dd').format(currentDate);
        healthMemos.add(MapEntry(dateStr, healthStatus.memo!));
      }
      currentDate = currentDate.add(const Duration(days: 1));
    }
    
    if (healthMemos.isEmpty) {
      return const SizedBox.shrink();
    }
    
    return Card(
      color: Colors.blue.shade50,
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.note,
                  color: Colors.blue.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Text(
                  '体調メモ',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...healthMemos.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.value,
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // メンタルアドバイスを表示
  Widget _buildMentalAdvice() {
    if (_selectedPeriod != '月') {
      return const SizedBox.shrink();
    }

    final negativeMoodDays = _getNegativeMoodDays();
    
    if (negativeMoodDays < 10) {
      return const SizedBox.shrink();
    }

    return Card(
      color: Colors.purple.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.favorite,
                  color: Colors.purple.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Text(
                  'メンタルケア',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple.shade100,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.purple.shade300,
                  width: 2,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'この1か月で${negativeMoodDays}日、「シクシク」または「モヤモヤ」の気持ちでした。',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.purple.shade900,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '妊娠中は、ホルモンの変化や体調の変化で、気持ちが不安定になりやすい時期です。',
                    style: TextStyle(fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '以下のことを心がけてみてください：',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildAdviceItem('無理をしないで、自分のペースで過ごす'),
                  _buildAdviceItem('十分な休息と睡眠を取る'),
                  _buildAdviceItem('信頼できる人に話を聞いてもらう'),
                  _buildAdviceItem('軽い散歩やストレッチなど、無理のない運動をする'),
                  _buildAdviceItem('好きな音楽を聞いたり、リラックスできる時間を作る'),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple.shade200,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 16,
                          color: Colors.purple.shade900,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '気持ちがつらく続く場合は、かかりつけの医師や助産師に相談してみてください。',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.purple.shade900,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // タグフィルタリングのボトムシート
  Widget _buildTagFilterSheet() {
    final availableTags = _getAvailableTags();
    
    return StatefulBuilder(
      builder: (context, setState) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'タグでフィルタ',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              if (availableTags.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('この期間にタグが付いた記録がありません'),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: availableTags.map((tag) {
                    final isSelected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag),
                      selected: isSelected,
                      onSelected: (selected) {
                        // タグをトグル（シートは閉じない）
                        setState(() {
                          if (_selectedTags.contains(tag)) {
                            _selectedTags.remove(tag);
                          } else {
                            _selectedTags.add(tag);
                          }
                          _isTagFilterActive = _selectedTags.isNotEmpty;
                        });
                      },
                      selectedColor: Colors.pink.shade100,
                      checkmarkColor: Colors.pink.shade700,
                    );
                  }).toList(),
                ),
              const SizedBox(height: 16),
              if (_selectedTags.isNotEmpty) ...[
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  '選択中のタグ: ${_selectedTags.length}個',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '※ 選択したタグのいずれかが含まれる記録が表示されます（OR検索）',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              // OKボタン
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // OKをタップしたらシートを閉じてフィルターを適用
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFC4A7F),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('OK'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdviceItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 16,
            color: Colors.purple.shade700,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.pink),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  // タグの色を取得
  Color _getTagColor(String tag) {
    final colorMap = {
      '肉': Colors.red,
      '魚': Colors.blue,
      '野菜': Colors.green,
      '炭水化物': Colors.orange,
      '乳製品': Colors.purple,
      '果物': Colors.pink,
      '豆類': Colors.brown,
      '卵': Colors.yellow.shade700,
    };
    return colorMap[tag] ?? Colors.grey;
  }

  // 円グラフのセクションを作成
  List<PieChartSectionData> _buildPieChartSections(Map<String, double> tagPercentages) {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.brown,
      Colors.yellow.shade700,
      Colors.teal,
      Colors.indigo,
    ];

    int colorIndex = 0;
    return tagPercentages.entries.map((entry) {
      final color = _getTagColor(entry.key);
      final section = PieChartSectionData(
        value: entry.value,
        title: '${entry.value.toStringAsFixed(1)}%',
        color: color,
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
      colorIndex++;
      return section;
    }).toList();
  }
}

