# プレママごはん日記 - Webサイト

このディレクトリには、アプリ用のWebサイトのファイルが含まれています。

## ファイル構成

```
website/
├── index.html              # トップページ（アプリ紹介）
├── how-to-use.html         # 使い方ガイド
├── privacy-policy.html     # プライバシーポリシー
├── support.html            # サポートページ
├── css/
│   └── style.css          # スタイルシート
└── README.md              # このファイル
```

## GitHub Pagesでの公開手順

### 1. GitHubアカウントの作成（未登録の場合）
1. [GitHub](https://github.com/)にアクセス
2. アカウントを作成

### 2. リポジトリの作成
1. GitHubにログイン
2. 右上の「+」ボタン > 「New repository」をクリック
3. リポジトリ名を入力（例: `premama-app-website`）
4. 「Public」を選択
5. 「Create repository」をクリック

### 3. ファイルのアップロード
1. 作成したリポジトリのページで「uploading an existing file」をクリック
2. このディレクトリ（`website/`）内のすべてのファイルをドラッグ&ドロップ
3. 「Commit changes」をクリック

### 4. GitHub Pagesの有効化
1. リポジトリの「Settings」タブを開く
2. 左側のメニューから「Pages」を選択
3. 「Source」で「Deploy from a branch」を選択
4. 「Branch」で「main」または「master」を選択
5. 「Save」をクリック

### 5. URLの取得
1. 数分待つ（GitHub Pagesの設定が反映されるまで）
2. 「Pages」設定ページに表示されるURLを確認
3. URL形式: `https://yourusername.github.io/premama-app-website/`

## 各ページのURL

公開後のURL例：
- トップページ: `https://yourusername.github.io/premama-app-website/`
- 使い方: `https://yourusername.github.io/premama-app-website/how-to-use.html`
- プライバシーポリシー: `https://yourusername.github.io/premama-app-website/privacy-policy.html`
- サポート: `https://yourusername.github.io/premama-app-website/support.html`

## App Store Connectで使用するURL

- **プライバシーポリシーURL**: `https://yourusername.github.io/premama-app-website/privacy-policy.html`
- **サポートURL**: `https://yourusername.github.io/premama-app-website/support.html`

## カスタマイズ

### 連絡先情報の追加
`support.html`の「お問い合わせ方法」セクションに、メールアドレスやお問い合わせフォームのURLを追加してください。

### スクリーンショットの追加
`index.html`の「アプリの画面」セクションに、実際のスクリーンショット画像を追加できます。

### App Storeバッジの追加
`index.html`の「App Storeでダウンロード」ボタンに、実際のApp Storeのリンクを追加してください。

## 更新方法

1. ファイルを編集
2. GitHubのリポジトリにアップロード（またはGitでコミット・プッシュ）
3. 数分で自動的に反映されます

## 注意事項

- GitHub Pagesは静的サイトのみ対応（サーバーサイドの処理は不可）
- ファイル名は小文字で統一することを推奨
- 日本語のファイル名も使用可能ですが、URLエンコードされる場合があります
