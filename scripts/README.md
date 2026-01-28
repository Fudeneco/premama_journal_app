# メニューデータ更新スクリプト

## 概要

`menu_data_with_tags.json`を編集してから、Dartコードに反映させるためのスクリプトです。

## 使い方

### 1. JSONファイルを編集

`menu_data_with_tags.json`を開いて、メニューのカロリーやタグを編集します。

```json
{
  "name": "フレンチトースト",
  "calories": 300,
  "tags": ["炭水化物", "卵", "乳製品"]
}
```

### 2. スクリプトを実行

プロジェクトルートで以下のコマンドを実行します：

```bash
python3 scripts/update_dart_from_json.py
```

### 3. アプリを再ビルド

Dartコードが更新されたので、アプリを再ビルドしてください：

```bash
flutter run
```

## 更新されるファイル

- `lib/models/food_calorie.dart` - カロリーデータ（`_calories`マップ）
- `lib/screens/entry_detail_screen.dart` - タグ生成ロジック（`complexDishes`マップ）

## 注意事項

- スクリプト実行後、生成されたコードを確認し、必要に応じて手動で調整してください
- JSONファイルの形式が正しくない場合、エラーが発生する可能性があります
- タグ情報は複合料理名のマッピングに反映されますが、個別の食材チェックロジックは変更されません

## JSONファイルの形式

```json
{
  "generated_at": "2026-01-08T16:47:16.919637",
  "total_items": 221,
  "menus": [
    {
      "name": "メニュー名",
      "calories": カロリー数,
      "tags": ["タグ1", "タグ2", ...]
    }
  ]
}
```

## タグの種類

- `肉`
- `魚`
- `野菜`
- `炭水化物`
- `乳製品`
- `果物`
- `豆類`
- `卵`

