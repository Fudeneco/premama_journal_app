#!/usr/bin/env python3
"""
JSONファイルからDartコードを更新するスクリプト
menu_data_with_tags.jsonを読み込んで、food_calorie.dartとentry_detail_screen.dartを更新します。
"""

import json
import re
from pathlib import Path

def update_food_calorie_dart(json_file_path, dart_file_path):
    """food_calorie.dartの_caloriesマップを更新"""
    with open(json_file_path, 'r', encoding='utf-8') as f:
        data = json.load(f)
    
    menus = data['menus']
    
    # Dartファイルを読み込む
    with open(dart_file_path, 'r', encoding='utf-8') as f:
        dart_content = f.read()
    
    # _caloriesマップの開始位置を探す
    start_pattern = r'static final Map<String, double> _calories = \{'
    end_pattern = r'\};'
    
    start_match = re.search(start_pattern, dart_content)
    if not start_match:
        print("エラー: _caloriesマップの開始位置が見つかりません")
        return False
    
    # マップの開始位置から、対応する閉じ括弧を探す
    start_pos = start_match.end()
    brace_count = 1
    end_pos = start_pos
    
    for i, char in enumerate(dart_content[start_pos:], start_pos):
        if char == '{':
            brace_count += 1
        elif char == '}':
            brace_count -= 1
            if brace_count == 0:
                end_pos = i + 1
                break
    
    # コメントを保持しながら、メニューデータを生成
    # カテゴリごとにグループ化
    categories = {
        '主食': [],
        '肉類': [],
        '魚類': [],
        '野菜': [],
        '果物': [],
        '乳製品': [],
        '卵・豆類': [],
        'パスタ・麺類メニュー': [],
        'ご飯物メニュー': [],
        '定食メニュー': [],
        'カレー・シチュー系': [],
        'その他メニュー': [],
        'その他（既存のもの）': [],
    }
    
    # メニューをカテゴリに分類（簡易版）
    for menu in menus:
        name = menu['name']
        calories = menu['calories']
        
        # カテゴリ判定（簡易版）
        if any(x in name for x in ['ごはん', '白米', 'おにぎり', '玄米', 'パン', '食パン', 'フランスパン', 'うどん', 'そば', 'ラーメン', 'パスタ', 'おかゆ']):
            if 'ごはん' in name or '白米' in name or 'おにぎり' in name or '玄米' in name or 'パン' in name or 'おかゆ' in name:
                categories['主食'].append((name, calories))
            elif 'うどん' in name or 'そば' in name or 'ラーメン' in name or 'パスタ' in name:
                categories['パスタ・麺類メニュー'].append((name, calories))
        elif any(x in name for x in ['鶏', '牛', '豚', 'ハム', 'ベーコン', 'ソーセージ', '肉']):
            if '定食' in name:
                categories['定食メニュー'].append((name, calories))
            elif any(x in name for x in ['カレー', 'シチュー', 'ハヤシ']):
                categories['カレー・シチュー系'].append((name, calories))
            else:
                categories['肉類'].append((name, calories))
        elif any(x in name for x in ['さば', 'さんま', 'あじ', 'いわし', 'まぐろ', 'サーモン', 'たら', 'しらす', '魚', '刺身', '寿司', 'すし', 'エビ', 'えび', 'イカ', 'タコ', 'たこ', 'カニ', 'うなぎ', '明太子', 'たらこ', 'あさり', 'ホタテ']):
            if '定食' in name:
                categories['定食メニュー'].append((name, calories))
            elif '丼' in name or '重' in name:
                categories['ご飯物メニュー'].append((name, calories))
            else:
                categories['魚類'].append((name, calories))
        elif any(x in name for x in ['キャベツ', 'レタス', 'トマト', 'きゅうり', 'にんじん', '玉ねぎ', 'ほうれん草', 'ブロッコリー', 'もやし', 'きのこ', 'しいたけ', 'えのき', '野菜', 'サラダ']):
            categories['野菜'].append((name, calories))
        elif any(x in name for x in ['りんご', 'バナナ', 'みかん', 'いちご', 'ぶどう', '果物', 'フルーツ']):
            categories['果物'].append((name, calories))
        elif any(x in name for x in ['牛乳', 'ミルク', 'チーズ', 'ヨーグルト', 'バター', '生クリーム', 'アイス']):
            categories['乳製品'].append((name, calories))
        elif any(x in name for x in ['卵', 'たまご', '玉子', '豆腐', '納豆', '豆乳', '豆', '味噌', 'みそ']):
            if '卵' in name or 'たまご' in name or '玉子' in name:
                categories['卵・豆類'].append((name, calories))
            else:
                categories['卵・豆類'].append((name, calories))
        elif '丼' in name or '重' in name or 'チャーハン' in name or 'ピラフ' in name or 'オムライス' in name:
            categories['ご飯物メニュー'].append((name, calories))
        elif '定食' in name:
            categories['定食メニュー'].append((name, calories))
        elif 'カレー' in name or 'シチュー' in name or 'ハヤシ' in name:
            categories['カレー・シチュー系'].append((name, calories))
        else:
            categories['その他メニュー'].append((name, calories))
    
    # 新しい_caloriesマップを生成
    new_calories_map = "  static final Map<String, double> _calories = {\n"
    
    # カテゴリごとに出力
    for category, items in categories.items():
        if items:
            new_calories_map += f"    // {category}\n"
            for name, calories in sorted(items, key=lambda x: x[0]):
                # コメントがある場合は保持（簡易版ではスキップ）
                new_calories_map += f"    '{name}': {calories},\n"
            new_calories_map += "\n"
    
    new_calories_map += "  };"
    
    # 元のマップを置き換え
    new_dart_content = (
        dart_content[:start_match.start()] +
        new_calories_map +
        dart_content[end_pos:]
    )
    
    # ファイルに書き込む
    with open(dart_file_path, 'w', encoding='utf-8') as f:
        f.write(new_dart_content)
    
    print(f"✓ {dart_file_path} を更新しました")
    return True

def update_tag_generation_dart(json_file_path, dart_file_path):
    """entry_detail_screen.dartのタグ生成ロジックを更新"""
    with open(json_file_path, 'r', encoding='utf-8') as f:
        data = json.load(f)
    
    menus = data['menus']
    
    # Dartファイルを読み込む
    with open(dart_file_path, 'r', encoding='utf-8') as f:
        dart_content = f.read()
    
    # complexDishesマップの開始位置を探す
    start_pattern = r'final complexDishes = \{'
    end_pattern = r'\};'
    
    start_match = re.search(start_pattern, dart_content)
    if not start_match:
        print("エラー: complexDishesマップの開始位置が見つかりません")
        return False
    
    # マップの開始位置から、対応する閉じ括弧を探す
    start_pos = start_match.end()
    brace_count = 1
    end_pos = start_pos
    
    for i, char in enumerate(dart_content[start_pos:], start_pos):
        if char == '{':
            brace_count += 1
        elif char == '}':
            brace_count -= 1
            if brace_count == 0:
                end_pos = i + 1
                break
    
    # タグがあるメニューを抽出
    menus_with_tags = [(m['name'], m['tags']) for m in menus if m['tags']]
    
    # 複合料理名のマッピングを生成
    new_complex_dishes = "      final complexDishes = {\n"
    
    # カテゴリごとにグループ化（コメント付き）
    categories_comments = {
        '餃子系': ['餃子', 'ぎょうざ', '焼き餃子', '水餃子', '春巻き', 'シュウマイ'],
        'チャーハン系': ['チャーハン', '炒飯', 'ピラフ', 'パエリア'],
        'ハンバーグ系': ['ハンバーグ', 'ハンバーガー', 'ミートボール'],
        '親子丼系': ['親子丼', 'カツ丼', '天ぷら', 'とんかつ', 'カツカレー'],
        'カレー系': ['カレー', 'カレーライス', 'ドライカレー'],
        'ラーメン系': ['ラーメン', 'つけ麺', '担々麺', '冷やし中華', '味噌ラーメン', '醤油ラーメン', '塩ラーメン', '豚骨ラーメン', 'とんこつラーメン', 'チャーシュー麺'],
        'うどん・そば系': ['うどん', 'かけうどん', 'きつねうどん', '天ぷらうどん', 'カレーうどん', '月見うどん', '鍋焼きうどん', 'そば', 'かけそば', '天ぷらそば', 'きつねそば', 'もりそば', 'ざるそば', '五目そば', '五目うどん', '焼きそば'],
        'パスタ系': ['パスタ', 'スパゲッティ', 'カルボナーラ', 'ペペロンチーノ', 'ミートソース', 'ナポリタン', '明太子パスタ', 'たらこパスタ', 'めんたいこパスタ', 'バジルパスタ', 'ジェノベーゼ', 'ボンゴレ', 'ボンゴレビアンコ', 'クリームパスタ', '和風パスタ'],
        'オムライス系': ['オムライス', 'オムレツ'],
        'トースト系': ['フレンチトースト', 'トースト'],
        'サンドイッチ系': ['サンドイッチ', 'ホットドッグ'],
        'ピザ系': ['ピザ'],
        '寿司系': ['寿司', 'すし', 'ちらし寿司', '海鮮丼'],
        '丼物系': ['牛丼', '豚丼', '鶏丼', 'うな丼', 'うな重', '鰻重', 'かつ丼', '天丼', '鉄火丼', 'マグロ丼', '中華丼', 'そぼろ丼', '玉子丼', 'たまご丼'],
        '定食系': ['定食', 'とんかつ定食', 'から揚げ定食', '魚定食'],
        'その他の複合料理': ['肉じゃが', 'ポテトサラダ', 'コロッケ', 'メンチカツ', 'エビフライ', 'フライドチキン', '唐揚げ', 'からあげ', 'チキンカツ', 'チキン南蛮', 'エビチリ', '麻婆豆腐', 'マーボー豆腐', '麻婆茄子', '回鍋肉', '青椒肉絲', '酢豚', '八宝菜', '焼売', '生姜焼き', 'チキン照り焼き', '天津飯', 'お好み焼き', 'たこ焼き', 'もんじゃ焼き', 'クレープ', 'パンケーキ'],
    }
    
    # メニュー名とタグのマッピングを作成
    menu_tag_map = {name: tags for name, tags in menus_with_tags}
    
    # カテゴリごとに出力
    processed_menus = set()  # 処理済みメニューを追跡
    
    for category, menu_names in categories_comments.items():
        # カテゴリ内のメニューでタグがあるものを抽出
        category_menus = [(name, menu_tag_map.get(name, [])) for name in menu_names if name in menu_tag_map and menu_tag_map.get(name, [])]
        
        if category_menus:
            # カテゴリのタグを推測（最初の3つのメニューから）
            sample_tags = set()
            for name, tags in category_menus[:3]:
                sample_tags.update(tags)
            tag_list = [t for t in ['肉', '野菜', '炭水化物', '魚', '卵', '乳製品', '豆類'] if t in sample_tags]
            tag_str = ', '.join(tag_list) if tag_list else ''
            
            new_complex_dishes += f"        // {category}"
            if tag_str:
                new_complex_dishes += f"（{tag_str}）"
            new_complex_dishes += "\n"
            
            for menu_name, tags in category_menus:
                if tags:
                    tags_str = ', '.join([f"'{tag}'" for tag in tags])
                    new_complex_dishes += f"        '{menu_name}': [{tags_str}],\n"
                    processed_menus.add(menu_name)
            new_complex_dishes += "\n"
    
    # カテゴリに含まれていないが、タグがあるメニューを追加
    unprocessed_menus = [(name, tags) for name, tags in menus_with_tags if name not in processed_menus and tags]
    if unprocessed_menus:
        new_complex_dishes += "        // その他のメニュー\n"
        for menu_name, tags in sorted(unprocessed_menus, key=lambda x: x[0]):
            tags_str = ', '.join([f"'{tag}'" for tag in tags])
            new_complex_dishes += f"        '{menu_name}': [{tags_str}],\n"
        new_complex_dishes += "\n"
    
    new_complex_dishes += "      };"
    
    # 元のマップを置き換え
    new_dart_content = (
        dart_content[:start_match.start()] +
        new_complex_dishes +
        dart_content[end_pos:]
    )
    
    # ファイルに書き込む
    with open(dart_file_path, 'w', encoding='utf-8') as f:
        f.write(new_dart_content)
    
    print(f"✓ {dart_file_path} のタグ生成ロジックを更新しました")
    return True

def main():
    """メイン処理"""
    project_root = Path(__file__).parent.parent
    json_file = project_root / 'menu_data_with_tags.json'
    food_calorie_dart = project_root / 'lib' / 'models' / 'food_calorie.dart'
    entry_detail_dart = project_root / 'lib' / 'screens' / 'entry_detail_screen.dart'
    
    if not json_file.exists():
        print(f"エラー: {json_file} が見つかりません")
        return
    
    if not food_calorie_dart.exists():
        print(f"エラー: {food_calorie_dart} が見つかりません")
        return
    
    if not entry_detail_dart.exists():
        print(f"エラー: {entry_detail_dart} が見つかりません")
        return
    
    print("JSONファイルからDartコードを更新しています...")
    print()
    
    # food_calorie.dartを更新
    if update_food_calorie_dart(json_file, food_calorie_dart):
        print()
    
    # entry_detail_screen.dartを更新
    if update_tag_generation_dart(json_file, entry_detail_dart):
        print()
    
    print("✓ 更新が完了しました！")
    print()
    print("注意: 生成されたコードを確認し、必要に応じて手動で調整してください。")

if __name__ == '__main__':
    main()

