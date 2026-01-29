# ページヘッダー背景パターン画像のガイド

## 推奨サイズ

### 最適なサイズ: **200px × 200px**

**理由：**
- リピート時に自然な継ぎ目
- ファイルサイズが適切（パフォーマンス良好）
- 高解像度ディスプレイでも美しく表示
- モバイル・デスクトップ両方で適切

### その他の選択肢

- **100px × 100px**: 細かいパターン、より密なデザイン向け
- **300px × 300px**: 大きめのパターン、目立つデザイン向け
- **400px × 400px**: 非常に大きなパターン（ファイルサイズが大きくなる可能性）

## デザイン要件

### 形式
- **PNG形式**（透明背景推奨）
- または **SVG形式**（ベクター、スケーラブル）

### 色
- 現在のヘッダー背景色: `#FC4A7F`（ピンク）から `#ff6b9d`（明るいピンク）のグラデーション
- パターンは白または薄いピンク系が推奨（テキストの可読性を保つため）
- または、グラデーションと組み合わせて使用

### リピートパターンの作成ポイント

1. **継ぎ目のないデザイン**
   - 上下左右が滑らかに接続するように
   - タイル状に並べても違和感がないデザイン

2. **控えめなデザイン**
   - テキストの可読性を損なわない程度の透明度
   - 装飾的すぎないシンプルなパターン

3. **アプリのテーマに合うデザイン**
   - 丸みのあるフォントに合わせた柔らかいデザイン
   - 妊娠・マタニティアプリらしい優しい印象

## 実装方法

CSSで以下のように設定されます：

```css
.page-header {
    background: linear-gradient(135deg, #FC4A7F 0%, #ff6b9d 100%),
                url('images/header-pattern.png');
    background-size: auto, 200px 200px;
    background-repeat: repeat;
    color: white;
    padding: 3rem 0;
    text-align: center;
}
```

または、グラデーションなしでパターンのみ：

```css
.page-header {
    background-color: #FC4A7F;
    background-image: url('images/header-pattern.png');
    background-size: 200px 200px;
    background-repeat: repeat;
    color: white;
    padding: 3rem 0;
    text-align: center;
}
```

## ファイル名

推奨: `header-pattern.png` または `page-header-pattern.png`

保存場所: `website/images/` フォルダ
