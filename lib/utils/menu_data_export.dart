import 'dart:convert';
import 'dart:io';
import '../models/food_calorie.dart';

/// メニューデータとタグ情報をJSONファイルに書き出す
Future<void> exportMenuDataWithTags() async {
  // タグ生成ロジック（entry_detail_screen.dartの_generateTagsFromFoodNameから抽出）
  List<String> generateTagsFromFoodName(String foodName) {
    final lowerFoodName = foodName.toLowerCase();
    final tags = <String>{};

    // スペースや区切り文字で分割して、それぞれを解析
    final foodItems = lowerFoodName.split(RegExp(r'[\s　、,]+'));

    for (var item in foodItems) {
      item = item.trim();
      if (item.isEmpty) continue;

      // 複合的な料理名とタグのマッピング（優先度が高い順にチェック）
      final complexDishes = {
        // 餃子系（肉、野菜、炭水化物）
        '餃子': ['肉', '野菜', '炭水化物'],
        'ぎょうざ': ['肉', '野菜', '炭水化物'],
        '焼き餃子': ['肉', '野菜', '炭水化物'],
        '水餃子': ['肉', '野菜', '炭水化物'],
        '春巻き': ['肉', '野菜', '炭水化物'],
        'シュウマイ': ['肉', '野菜', '炭水化物'],
        
        // チャーハン系（炭水化物、肉、野菜、卵）
        'チャーハン': ['炭水化物', '肉', '野菜', '卵'],
        '炒飯': ['炭水化物', '肉', '野菜', '卵'],
        'ピラフ': ['炭水化物', '肉', '野菜'],
        'パエリア': ['炭水化物', '肉', '魚', '野菜'],
        
        // ハンバーグ系（肉、野菜、炭水化物）
        'ハンバーグ': ['肉', '野菜', '炭水化物'],
        'ハンバーガー': ['肉', '野菜', '炭水化物'],
        'ミートボール': ['肉', '野菜'],
        
        // 親子丼系（炭水化物、肉、卵）
        '親子丼': ['炭水化物', '肉', '卵'],
        'カツ丼': ['炭水化物', '肉', '卵'],
        '天ぷら': ['魚', '野菜', '炭水化物'],
        'とんかつ': ['肉', '野菜', '炭水化物'],
        'カツカレー': ['炭水化物', '肉', '野菜'],
        
        // カレー系（炭水化物、肉、野菜）
        'カレー': ['炭水化物', '肉', '野菜'],
        'カレーライス': ['炭水化物', '肉', '野菜'],
        'ドライカレー': ['炭水化物', '肉', '野菜'],
        
        // ラーメン系
        'ラーメン': ['炭水化物', '肉', '野菜'],
        'つけ麺': ['炭水化物', '肉', '野菜'],
        '担々麺': ['炭水化物', '肉', '野菜'],
        '冷やし中華': ['炭水化物', '肉', '野菜'],
        '味噌ラーメン': ['炭水化物', '肉', '野菜'],
        '醤油ラーメン': ['炭水化物', '肉', '野菜'],
        '塩ラーメン': ['炭水化物', '肉', '野菜'],
        '豚骨ラーメン': ['炭水化物', '肉', '野菜'],
        'とんこつラーメン': ['炭水化物', '肉', '野菜'],
        'チャーシュー麺': ['炭水化物', '肉', '野菜'],
        
        // うどん・そば系
        'うどん': ['炭水化物'],
        'かけうどん': ['炭水化物'],
        'きつねうどん': ['炭水化物', '野菜'],
        '天ぷらうどん': ['炭水化物', '魚', '野菜'],
        'カレーうどん': ['炭水化物', '肉', '野菜'],
        '月見うどん': ['炭水化物', '卵'],
        '鍋焼きうどん': ['炭水化物', '肉', '野菜', '卵'],
        'そば': ['炭水化物'],
        'かけそば': ['炭水化物'],
        '天ぷらそば': ['炭水化物', '魚', '野菜'],
        'きつねそば': ['炭水化物', '野菜'],
        'もりそば': ['炭水化物'],
        'ざるそば': ['炭水化物'],
        '五目そば': ['炭水化物', '肉', '野菜'],
        '五目うどん': ['炭水化物', '肉', '野菜'],
        '焼きそば': ['炭水化物', '肉', '野菜'],
        
        // パスタ系
        'パスタ': ['炭水化物', '野菜'],
        'スパゲッティ': ['炭水化物', '野菜'],
        'カルボナーラ': ['炭水化物', '肉', '乳製品', '卵'],
        'ペペロンチーノ': ['炭水化物', '野菜'],
        'ミートソース': ['炭水化物', '肉', '野菜'],
        'ナポリタン': ['炭水化物', '肉', '野菜'],
        '明太子パスタ': ['炭水化物', '魚'],
        'たらこパスタ': ['炭水化物', '魚'],
        'めんたいこパスタ': ['炭水化物', '魚'],
        'バジルパスタ': ['炭水化物', '野菜'],
        'ジェノベーゼ': ['炭水化物', '野菜'],
        'ボンゴレ': ['炭水化物', '魚'],
        'ボンゴレビアンコ': ['炭水化物', '魚'],
        'クリームパスタ': ['炭水化物', '乳製品'],
        '和風パスタ': ['炭水化物', '野菜'],
        
        // オムライス系（炭水化物、卵、肉、野菜）
        'オムライス': ['炭水化物', '卵', '肉', '野菜'],
        'オムレツ': ['卵', '肉', '野菜'],
        
        // トースト系
        'フレンチトースト': ['炭水化物', '卵', '乳製品'],
        'トースト': ['炭水化物'],
        
        // サンドイッチ系（炭水化物、肉、野菜）
        'サンドイッチ': ['炭水化物', '肉', '野菜'],
        'ホットドッグ': ['炭水化物', '肉', '野菜'],
        
        // ピザ系（炭水化物、肉、野菜、乳製品）
        'ピザ': ['炭水化物', '肉', '野菜', '乳製品'],
        
        // 寿司系（炭水化物、魚）
        '寿司': ['炭水化物', '魚'],
        'すし': ['炭水化物', '魚'],
        'ちらし寿司': ['炭水化物', '魚', '野菜'],
        '海鮮丼': ['炭水化物', '魚', '野菜'],
        
        // 丼物系
        '牛丼': ['炭水化物', '肉', '野菜'],
        '豚丼': ['炭水化物', '肉', '野菜'],
        '鶏丼': ['炭水化物', '肉', '野菜'],
        'うな丼': ['炭水化物', '魚', '野菜'],
        'うな重': ['炭水化物', '魚', '野菜'],
        '鰻重': ['炭水化物', '魚', '野菜'],
        'かつ丼': ['炭水化物', '肉', '卵'],
        '天丼': ['炭水化物', '魚', '野菜'],
        '鉄火丼': ['炭水化物', '魚'],
        'マグロ丼': ['炭水化物', '魚'],
        '中華丼': ['炭水化物', '肉', '魚', '野菜'],
        'そぼろ丼': ['炭水化物', '肉'],
        '玉子丼': ['炭水化物', '卵'],
        'たまご丼': ['炭水化物', '卵'],
        
        // 定食系
        '定食': ['炭水化物', '肉', '野菜'],
        'とんかつ定食': ['炭水化物', '肉', '野菜'],
        'から揚げ定食': ['炭水化物', '肉', '野菜'],
        '魚定食': ['炭水化物', '魚', '野菜'],
        
        // その他の複合料理
        '肉じゃが': ['肉', '野菜', '炭水化物'],
        'ポテトサラダ': ['野菜', '炭水化物'],
        'コロッケ': ['肉', '野菜', '炭水化物'],
        'メンチカツ': ['肉', '野菜', '炭水化物'],
        'エビフライ': ['魚', '野菜', '炭水化物'],
        'フライドチキン': ['肉', '野菜', '炭水化物'],
        '唐揚げ': ['肉', '野菜'],
        'からあげ': ['肉', '野菜'],
        'チキンカツ': ['肉', '野菜', '炭水化物'],
        'チキン南蛮': ['肉', '野菜', '炭水化物'],
        'エビチリ': ['魚', '野菜'],
        '麻婆豆腐': ['豆類', '肉', '野菜'],
        'マーボー豆腐': ['豆類', '肉', '野菜'],
        '麻婆茄子': ['豆類', '肉', '野菜'],
        '回鍋肉': ['肉', '野菜'],
        '青椒肉絲': ['肉', '野菜'],
        '酢豚': ['肉', '野菜'],
        '八宝菜': ['肉', '魚', '野菜'],
        '焼売': ['肉', '野菜', '炭水化物'],
        '生姜焼き': ['肉', '野菜'],
        'チキン照り焼き': ['肉', '野菜'],
        '天津飯': ['炭水化物', '卵', '野菜'],
        'お好み焼き': ['炭水化物', '肉', '野菜', '卵'],
        'たこ焼き': ['炭水化物', '魚', '野菜'],
        'もんじゃ焼き': ['炭水化物', '肉', '野菜'],
        'クレープ': ['炭水化物', '卵', '乳製品'],
        'パンケーキ': ['炭水化物', '卵', '乳製品'],
      };

      // 複合的な料理名をチェック
      bool foundComplexDish = false;
      for (var entry in complexDishes.entries) {
        if (item.contains(entry.key)) {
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
            item.contains('おにぎり') || item.contains('お茶漬け') ||
            item.contains('チャーハン') || item.contains('丼') ||
            item.contains('カレー') || item.contains('ピザ') ||
            item.contains('サンドイッチ') || item.contains('トースト') ||
            item.contains('おかゆ') || item.contains('雑炊') ||
            item.contains('麺') || item.contains('めん') ||
            item.contains('食パン')) {
          tags.add('炭水化物');
        }
        
        // パスタは個別にチェック（複合料理名でない場合のみ）
        if (item.contains('パスタ') || item.contains('スパゲッティ')) {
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
            item.contains('cheese') || item.contains('milk')) {
          tags.add('乳製品');
        }

        // 野菜
        if (item.contains('野菜') || item.contains('サラダ') ||
            item.contains('キャベツ') || item.contains('レタス') ||
            item.contains('トマト') || item.contains('きゅうり') ||
            item.contains('にんじん') || item.contains('玉ねぎ') ||
            item.contains('ほうれん草') || item.contains('ブロッコリー') ||
            item.contains('もやし') || item.contains('きのこ') ||
            item.contains('しいたけ') || item.contains('えのき') ||
            item.contains('ピーマン') || item.contains('ナス') ||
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
        }
      }
    }

    return tags.toList()..sort();
  }

  // メニューデータを取得
  final allFoodNames = FoodCalorieDictionary.getAllFoodNames();
  
  // メニューデータとタグ情報を生成
  final menuData = <Map<String, dynamic>>[];
  
  for (final foodName in allFoodNames) {
    final calories = FoodCalorieDictionary.getCalories(foodName);
    final tags = generateTagsFromFoodName(foodName);
    
    menuData.add({
      'name': foodName,
      'calories': calories,
      'tags': tags,
    });
  }
  
  // 名前でソート
  menuData.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));
  
  // JSON形式で出力
  final jsonData = {
    'generated_at': DateTime.now().toIso8601String(),
    'total_items': menuData.length,
    'menus': menuData,
  };
  
  final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);
  
  // ファイルに書き出し
  final file = File('menu_data_with_tags.json');
  await file.writeAsString(jsonString);
  
  print('メニューデータを ${file.path} に書き出しました。');
  print('総メニュー数: ${menuData.length}');
}
