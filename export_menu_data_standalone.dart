import 'dart:convert';
import 'dart:io';

// メニューデータとタグ情報を直接生成してJSONファイルに書き出す
void main() async {
  // タグ生成ロジック
  List<String> generateTagsFromFoodName(String foodName) {
    final lowerFoodName = foodName.toLowerCase();
    final tags = <String>{};

    final foodItems = lowerFoodName.split(RegExp(r'[\s　、,]+'));

    for (var item in foodItems) {
      item = item.trim();
      if (item.isEmpty) continue;

      final complexDishes = {
        '餃子': ['肉', '野菜', '炭水化物'],
        'ぎょうざ': ['肉', '野菜', '炭水化物'],
        '焼き餃子': ['肉', '野菜', '炭水化物'],
        '水餃子': ['肉', '野菜', '炭水化物'],
        '春巻き': ['肉', '野菜', '炭水化物'],
        'シュウマイ': ['肉', '野菜', '炭水化物'],
        'チャーハン': ['炭水化物', '肉', '野菜', '卵'],
        '炒飯': ['炭水化物', '肉', '野菜', '卵'],
        'ピラフ': ['炭水化物', '肉', '野菜'],
        'パエリア': ['炭水化物', '肉', '魚', '野菜'],
        'ハンバーグ': ['肉', '野菜', '炭水化物'],
        'ハンバーガー': ['肉', '野菜', '炭水化物'],
        'ミートボール': ['肉', '野菜'],
        '親子丼': ['炭水化物', '肉', '卵'],
        'カツ丼': ['炭水化物', '肉', '卵'],
        '天ぷら': ['魚', '野菜', '炭水化物'],
        'とんかつ': ['肉', '野菜', '炭水化物'],
        'カツカレー': ['炭水化物', '肉', '野菜'],
        'カレー': ['炭水化物', '肉', '野菜'],
        'カレーライス': ['炭水化物', '肉', '野菜'],
        'ドライカレー': ['炭水化物', '肉', '野菜'],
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
        'オムライス': ['炭水化物', '卵', '肉', '野菜'],
        'オムレツ': ['卵', '肉', '野菜'],
        'フレンチトースト': ['炭水化物', '卵', '乳製品'],
        'トースト': ['炭水化物'],
        'サンドイッチ': ['炭水化物', '肉', '野菜'],
        'ホットドッグ': ['炭水化物', '肉', '野菜'],
        'ピザ': ['炭水化物', '肉', '野菜', '乳製品'],
        '寿司': ['炭水化物', '魚'],
        'すし': ['炭水化物', '魚'],
        'ちらし寿司': ['炭水化物', '魚', '野菜'],
        '海鮮丼': ['炭水化物', '魚', '野菜'],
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
        '定食': ['炭水化物', '肉', '野菜'],
        'とんかつ定食': ['炭水化物', '肉', '野菜'],
        'から揚げ定食': ['炭水化物', '肉', '野菜'],
        '魚定食': ['炭水化物', '魚', '野菜'],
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

      bool foundComplexDish = false;
      for (var entry in complexDishes.entries) {
        if (item.contains(entry.key)) {
          tags.addAll(entry.value);
          foundComplexDish = true;
          break;
        }
      }

      if (!foundComplexDish) {
        if (item.contains('ごはん') || item.contains('ご飯') || item.contains('米') || item.contains('ライス') ||
            item.contains('パン') || item.contains('うどん') || item.contains('そば') || item.contains('ラーメン') ||
            item.contains('おにぎり') || item.contains('お茶漬け') || item.contains('チャーハン') || item.contains('丼') ||
            item.contains('カレー') || item.contains('ピザ') || item.contains('サンドイッチ') || item.contains('トースト') ||
            item.contains('おかゆ') || item.contains('雑炊') || item.contains('麺') || item.contains('めん') || item.contains('食パン')) {
          tags.add('炭水化物');
        }
        if (item.contains('パスタ') || item.contains('スパゲッティ')) {
          tags.add('炭水化物');
        }
        if (item.contains('肉') || item.contains('ハンバーグ') || item.contains('ステーキ') || item.contains('焼肉') ||
            item.contains('とんかつ') || item.contains('唐揚げ') || item.contains('からあげ') || item.contains('チキン') ||
            item.contains('鶏') || item.contains('牛') || item.contains('豚') || item.contains('レバー') ||
            item.contains('ソーセージ') || item.contains('ウィンナー') || item.contains('ベーコン') || item.contains('ハム') ||
            item.contains('ミート') || item.contains('meat')) {
          tags.add('肉');
        }
        if (item.contains('魚') || item.contains('さかな') || item.contains('サバ') || item.contains('サケ') ||
            item.contains('鮭') || item.contains('マグロ') || item.contains('イワシ') || item.contains('アジ') ||
            item.contains('サンマ') || item.contains('ブリ') || item.contains('カツオ') || item.contains('タラ') ||
            item.contains('しらす') || item.contains('シラス') || item.contains('刺身') || item.contains('さしみ') ||
            item.contains('寿司') || item.contains('すし') || item.contains('海鮮') || item.contains('魚介') ||
            item.contains('エビ') || item.contains('えび') || item.contains('イカ') || item.contains('いか') ||
            item.contains('タコ') || item.contains('たこ') || item.contains('カニ') || item.contains('かに') ||
            item.contains('うなぎ') || item.contains('ウナギ') || item.contains('アナゴ') || item.contains('あなご') ||
            item.contains('明太子') || item.contains('めんたいこ') || item.contains('たらこ') || item.contains('タラコ') ||
            item.contains('あさり') || item.contains('アサリ') || item.contains('しじみ') || item.contains('シジミ') ||
            item.contains('ホタテ') || item.contains('ほたて')) {
          tags.add('魚');
        }
        if (item.contains('豆') || item.contains('納豆') || item.contains('豆腐') || item.contains('味噌') ||
            item.contains('みそ') || item.contains('枝豆') || item.contains('きなこ') || item.contains('おから') ||
            item.contains('厚揚げ') || item.contains('油揚げ')) {
          tags.add('豆類');
        }
        if (item.contains('卵') || item.contains('たまご') || item.contains('玉子') || item.contains('卵焼き') ||
            item.contains('オムレツ') || item.contains('スクランブル') || item.contains('目玉焼き') || item.contains('親子丼') ||
            item.contains('egg') || item.contains('エッグ')) {
          tags.add('卵');
        }
        if (item.contains('牛乳') || item.contains('ミルク') || item.contains('チーズ') || item.contains('ヨーグルト') ||
            item.contains('バター') || item.contains('生クリーム') || item.contains('アイス') || item.contains('アイスクリーム') ||
            item.contains('cheese') || item.contains('milk')) {
          tags.add('乳製品');
        }
        if (item.contains('野菜') || item.contains('サラダ') || item.contains('キャベツ') || item.contains('レタス') ||
            item.contains('トマト') || item.contains('きゅうり') || item.contains('にんじん') || item.contains('玉ねぎ') ||
            item.contains('ほうれん草') || item.contains('ブロッコリー') || item.contains('もやし') || item.contains('きのこ') ||
            item.contains('しいたけ') || item.contains('えのき') || item.contains('ピーマン') || item.contains('ナス') ||
            item.contains('茄子') || item.contains('オクラ') || item.contains('モロヘイヤ') || item.contains('つるむらさき')) {
          tags.add('野菜');
        }
        if (item.contains('果物') || item.contains('フルーツ') || item.contains('りんご') || item.contains('バナナ') ||
            item.contains('いちご') || item.contains('みかん') || item.contains('オレンジ') || item.contains('ぶどう') ||
            item.contains('キウイ') || item.contains('パイナップル') || item.contains('メロン') || item.contains('スイカ') ||
            item.contains('もも') || item.contains('さくらんぼ') || item.contains('ブルーベリー') || item.contains('レモン')) {
          tags.add('果物');
        }
      }
    }

    return tags.toList()..sort();
  }

  // メニューデータ（food_calorie.dartから取得）
  final menuData = <Map<String, dynamic>>[];
  
  // 全てのメニュー名とカロリーのリスト
  final allMenus = [
    {'name': 'ごはん', 'calories': 168},
    {'name': '白米', 'calories': 168},
    {'name': 'おにぎり', 'calories': 200},
    {'name': '玄米', 'calories': 165},
    {'name': 'パン', 'calories': 264},
    {'name': '食パン', 'calories': 264},
    {'name': 'フランスパン', 'calories': 279},
    {'name': 'うどん', 'calories': 105},
    {'name': 'そば', 'calories': 132},
    {'name': 'ラーメン', 'calories': 149},
    {'name': 'パスタ', 'calories': 149},
    {'name': 'おかゆ', 'calories': 71},
    {'name': '鶏肉', 'calories': 200},
    {'name': '鶏もも肉', 'calories': 200},
    {'name': '鶏むね肉', 'calories': 191},
    {'name': '鶏ささみ', 'calories': 105},
    {'name': '牛肉', 'calories': 259},
    {'name': '豚肉', 'calories': 263},
    {'name': 'ハム', 'calories': 196},
    {'name': 'ベーコン', 'calories': 405},
    {'name': 'ソーセージ', 'calories': 321},
    {'name': 'さば', 'calories': 247},
    {'name': 'さんま', 'calories': 310},
    {'name': 'あじ', 'calories': 126},
    {'name': 'いわし', 'calories': 169},
    {'name': 'まぐろ', 'calories': 144},
    {'name': 'サーモン', 'calories': 204},
    {'name': 'たら', 'calories': 88},
    {'name': 'しらす', 'calories': 113},
    {'name': 'キャベツ', 'calories': 23},
    {'name': 'レタス', 'calories': 12},
    {'name': 'トマト', 'calories': 19},
    {'name': 'きゅうり', 'calories': 14},
    {'name': 'にんじん', 'calories': 37},
    {'name': '玉ねぎ', 'calories': 37},
    {'name': 'ほうれん草', 'calories': 20},
    {'name': 'ブロッコリー', 'calories': 33},
    {'name': 'もやし', 'calories': 14},
    {'name': 'きのこ', 'calories': 18},
    {'name': 'しいたけ', 'calories': 18},
    {'name': 'えのき', 'calories': 22},
    {'name': 'りんご', 'calories': 54},
    {'name': 'バナナ', 'calories': 86},
    {'name': 'みかん', 'calories': 46},
    {'name': 'いちご', 'calories': 34},
    {'name': 'ぶどう', 'calories': 59},
    {'name': '牛乳', 'calories': 67},
    {'name': 'ヨーグルト', 'calories': 62},
    {'name': 'チーズ', 'calories': 356},
    {'name': 'バター', 'calories': 745},
    {'name': '卵', 'calories': 151},
    {'name': '豆腐', 'calories': 72},
    {'name': '納豆', 'calories': 200},
    {'name': '豆乳', 'calories': 46},
    {'name': 'カルボナーラ', 'calories': 350},
    {'name': 'ペペロンチーノ', 'calories': 280},
    {'name': 'ミートソース', 'calories': 320},
    {'name': 'ナポリタン', 'calories': 380},
    {'name': 'クリームパスタ', 'calories': 420},
    {'name': '和風パスタ', 'calories': 300},
    {'name': 'ボンゴレ', 'calories': 450},
    {'name': 'ボンゴレビアンコ', 'calories': 450},
    {'name': 'バジルパスタ', 'calories': 400},
    {'name': 'ジェノベーゼ', 'calories': 400},
    {'name': '明太子パスタ', 'calories': 450},
    {'name': 'たらこパスタ', 'calories': 450},
    {'name': 'かけうどん', 'calories': 350},
    {'name': 'きつねうどん', 'calories': 450},
    {'name': '天ぷらうどん', 'calories': 550},
    {'name': 'カレーうどん', 'calories': 420},
    {'name': '月見うどん', 'calories': 380},
    {'name': 'かけそば', 'calories': 380},
    {'name': '天ぷらそば', 'calories': 580},
    {'name': 'きつねそば', 'calories': 480},
    {'name': 'もりそば', 'calories': 350},
    {'name': 'ざるそば', 'calories': 350},
    {'name': '味噌ラーメン', 'calories': 550},
    {'name': '醤油ラーメン', 'calories': 480},
    {'name': '塩ラーメン', 'calories': 450},
    {'name': '豚骨ラーメン', 'calories': 600},
    {'name': 'チャーシュー麺', 'calories': 600},
    {'name': 'つけ麺', 'calories': 650},
    {'name': '冷やし中華', 'calories': 450},
    {'name': '五目そば', 'calories': 500},
    {'name': '五目うどん', 'calories': 500},
    {'name': '焼きそば', 'calories': 550},
    {'name': '鍋焼きうどん', 'calories': 500},
    {'name': 'チャーハン', 'calories': 550},
    {'name': 'ピラフ', 'calories': 400},
    {'name': 'オムライス', 'calories': 650},
    {'name': '親子丼', 'calories': 600},
    {'name': '牛丼', 'calories': 650},
    {'name': 'カツ丼', 'calories': 750},
    {'name': '天丼', 'calories': 700},
    {'name': 'うなぎ丼', 'calories': 650},
    {'name': '鰻重', 'calories': 800},
    {'name': 'うな重', 'calories': 800},
    {'name': '海鮮丼', 'calories': 500},
    {'name': '中華丼', 'calories': 600},
    {'name': 'そぼろ丼', 'calories': 550},
    {'name': '豚丼', 'calories': 650},
    {'name': '鉄火丼', 'calories': 500},
    {'name': 'マグロ丼', 'calories': 500},
    {'name': '玉子丼', 'calories': 550},
    {'name': 'たまご丼', 'calories': 550},
    {'name': 'ちらし寿司', 'calories': 450},
    {'name': 'いなり寿司', 'calories': 200},
    {'name': 'お茶漬け', 'calories': 250},
    {'name': '雑炊', 'calories': 200},
    {'name': 'にぎり寿司', 'calories': 550},
    {'name': '巻き寿司', 'calories': 350},
    {'name': '手巻き寿司', 'calories': 250},
    {'name': '押し寿司', 'calories': 350},
    {'name': 'とんかつ定食', 'calories': 900},
    {'name': 'から揚げ定食', 'calories': 750},
    {'name': '焼き魚定食', 'calories': 550},
    {'name': '刺身定食', 'calories': 450},
    {'name': '天ぷら定食', 'calories': 800},
    {'name': 'エビフライ定食', 'calories': 750},
    {'name': 'ハンバーグ定食', 'calories': 700},
    {'name': '生姜焼き定食', 'calories': 650},
    {'name': '唐揚げ定食', 'calories': 750},
    {'name': 'サバの味噌煮定食', 'calories': 600},
    {'name': 'さば定食', 'calories': 600},
    {'name': 'カレーライス', 'calories': 650},
    {'name': 'ドライカレー', 'calories': 550},
    {'name': 'ビーフシチュー', 'calories': 450},
    {'name': 'クリームシチュー', 'calories': 500},
    {'name': 'ハヤシライス', 'calories': 600},
    {'name': 'オムレツ', 'calories': 250},
    {'name': 'スクランブルエッグ', 'calories': 200},
    {'name': '目玉焼き', 'calories': 180},
    {'name': 'ハンバーグ', 'calories': 350},
    {'name': 'エビフライ', 'calories': 300},
    {'name': 'フライドチキン', 'calories': 280},
    {'name': 'からあげ', 'calories': 250},
    {'name': 'コロッケ', 'calories': 200},
    {'name': 'メンチカツ', 'calories': 250},
    {'name': 'チキンカツ', 'calories': 300},
    {'name': 'チキン南蛮', 'calories': 400},
    {'name': '酢豚', 'calories': 350},
    {'name': '麻婆豆腐', 'calories': 250},
    {'name': '回鍋肉', 'calories': 400},
    {'name': '青椒肉絲', 'calories': 350},
    {'name': '餃子', 'calories': 200},
    {'name': 'シュウマイ', 'calories': 150},
    {'name': '春巻き', 'calories': 150},
    {'name': '焼売', 'calories': 120},
    {'name': '天津飯', 'calories': 500},
    {'name': '八宝菜', 'calories': 350},
    {'name': 'エビチリ', 'calories': 300},
    {'name': '麻婆茄子', 'calories': 250},
    {'name': 'マーボー豆腐', 'calories': 250},
    {'name': 'お好み焼き', 'calories': 400},
    {'name': 'たこ焼き', 'calories': 350},
    {'name': 'もんじゃ焼き', 'calories': 350},
    {'name': 'クレープ', 'calories': 300},
    {'name': 'パンケーキ', 'calories': 350},
    {'name': 'フレンチトースト', 'calories': 300},
    {'name': 'ハムサンド', 'calories': 280},
    {'name': 'ツナサンド', 'calories': 300},
    {'name': 'エッグサンド', 'calories': 320},
    {'name': 'BLTサンド', 'calories': 350},
    {'name': 'チキンサンド', 'calories': 400},
    {'name': 'チーズバーガー', 'calories': 350},
    {'name': 'フィッシュバーガー', 'calories': 380},
    {'name': 'チキンバーガー', 'calories': 420},
    {'name': 'マルゲリータ', 'calories': 250},
    {'name': 'マリナーラ', 'calories': 280},
    {'name': 'ペパロニ', 'calories': 320},
    {'name': 'シーフードピザ', 'calories': 350},
    {'name': 'コールスロー', 'calories': 30},
    {'name': 'ポテトサラダ', 'calories': 120},
    {'name': 'マカロニサラダ', 'calories': 150},
    {'name': 'シーザーサラダ', 'calories': 200},
    {'name': 'グリーンサラダ', 'calories': 20},
    {'name': '豚汁', 'calories': 80},
    {'name': 'けんちん汁', 'calories': 60},
    {'name': 'コーンスープ', 'calories': 80},
    {'name': 'クラムチャウダー', 'calories': 120},
    {'name': 'ミネストローネ', 'calories': 60},
    {'name': 'オニオンスープ', 'calories': 50},
    {'name': 'コンソメスープ', 'calories': 30},
    {'name': '中華スープ', 'calories': 40},
    {'name': 'わかめスープ', 'calories': 20},
    {'name': 'もずくスープ', 'calories': 15},
    {'name': 'おでん', 'calories': 250},
    {'name': '鍋物', 'calories': 200},
    {'name': 'しゃぶしゃぶ', 'calories': 300},
    {'name': 'すき焼き', 'calories': 500},
    {'name': '水炊き', 'calories': 250},
    {'name': 'キムチ鍋', 'calories': 200},
    {'name': 'もつ鍋', 'calories': 350},
    {'name': 'ちゃんこ鍋', 'calories': 300},
    {'name': '焼肉', 'calories': 400},
    {'name': '焼き鳥', 'calories': 150},
    {'name': '串カツ', 'calories': 100},
    {'name': '刺身', 'calories': 100},
    {'name': '寿司', 'calories': 550},
    {'name': '肉じゃが', 'calories': 250},
    {'name': '生姜焼き', 'calories': 350},
    {'name': 'しょうが焼き', 'calories': 350},
    {'name': 'チキン照り焼き', 'calories': 400},
    {'name': 'チキンてりやき', 'calories': 400},
    {'name': '漬物', 'calories': 10},
    {'name': 'つけもの', 'calories': 10},
    {'name': '梅干し', 'calories': 5},
    {'name': 'うめぼし', 'calories': 5},
    {'name': 'サラダ', 'calories': 25},
    {'name': '味噌汁', 'calories': 30},
    {'name': 'スープ', 'calories': 30},
    {'name': 'サンドイッチ', 'calories': 250},
    {'name': 'ハンバーガー', 'calories': 295},
    {'name': 'ピザ', 'calories': 266},
    {'name': 'カレー', 'calories': 119},
    {'name': 'シチュー', 'calories': 109},
    {'name': '天ぷら', 'calories': 163},
    {'name': 'とんかつ', 'calories': 404},
    {'name': '唐揚げ', 'calories': 226},
    {'name': '焼き魚', 'calories': 200},
    {'name': '煮魚', 'calories': 150},
  ];

  for (final menu in allMenus) {
    final tags = generateTagsFromFoodName(menu['name'] as String);
    menuData.add({
      'name': menu['name'],
      'calories': menu['calories'],
      'tags': tags,
    });
  }

  menuData.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  final jsonData = {
    'generated_at': DateTime.now().toIso8601String(),
    'total_items': menuData.length,
    'menus': menuData,
  };

  final jsonString = const JsonEncoder.withIndent('  ').convert(jsonData);
  final file = File('menu_data_with_tags.json');
  await file.writeAsString(jsonString);

  print('メニューデータを ${file.path} に書き出しました。');
  print('総メニュー数: ${menuData.length}');
}
