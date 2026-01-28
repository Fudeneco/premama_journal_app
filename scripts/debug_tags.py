#!/usr/bin/env python3
"""
タグ生成のデバッグ用スクリプト
メニュー名を入力すると、期待されるタグと実際のタグを比較できます
"""
import json
import sys

def load_menu_data():
    """menu_data_with_tags.jsonを読み込む"""
    with open('menu_data_with_tags.json', 'r', encoding='utf-8') as f:
        return json.load(f)

def find_menu_tags(menu_name, menu_data):
    """メニュー名からタグを検索"""
    for menu in menu_data['menus']:
        if menu['name'] == menu_name:
            return menu.get('tags', [])
    return None

def main():
    menu_data = load_menu_data()
    
    # テストするメニューリスト
    test_menus = [
        'BLTサンド',
        'いなり寿司',
        'きつねうどん',
        'きつねそば',
        'さば定食',
        'たらこパスタ',
        'とんかつ定食',
        'エビフライ定食',
        'クリームパスタ',
        # 表記の揺らぎ
        'トンカツ',
        'とんカツ',
        'みかん',
        '蜜柑',
        'ミカン',
        'エッグサンド',
        '卵サンド',
        'たまごサンド',
        'エビフライ',
        '海老フライ',
        'カツ丼',
        'かつ丼',
    ]
    
    print("=" * 60)
    print("タグ生成デバッグ結果")
    print("=" * 60)
    
    for menu_name in test_menus:
        tags = find_menu_tags(menu_name, menu_data)
        if tags:
            print(f"✓ {menu_name}: {tags}")
        else:
            print(f"✗ {menu_name}: タグが見つかりません")
    
    print("\n" + "=" * 60)
    print("エイリアス確認")
    print("=" * 60)
    
    # エイリアスを確認
    aliases_to_check = {
        'トンカツ': 'とんかつ',
        'とんカツ': 'とんかつ',
        'みかん': 'みかん',
        '蜜柑': 'みかん',
        'ミカン': 'みかん',
        'エッグサンド': 'エッグサンド',
        '卵サンド': 'エッグサンド',
        'たまごサンド': 'エッグサンド',
        'エビフライ': 'エビフライ',
        '海老フライ': 'エビフライ',
        'カツ丼': 'カツ丼',
        'かつ丼': 'カツ丼',
    }
    
    for alias, standard in aliases_to_check.items():
        alias_tags = find_menu_tags(alias, menu_data)
        standard_tags = find_menu_tags(standard, menu_data)
        
        if alias_tags:
            print(f"✓ {alias} → 直接マッチ: {alias_tags}")
        elif standard_tags:
            print(f"→ {alias} → {standard} にエイリアス必要: {standard_tags}")
        else:
            print(f"✗ {alias}: タグが見つかりません")

if __name__ == '__main__':
    main()

