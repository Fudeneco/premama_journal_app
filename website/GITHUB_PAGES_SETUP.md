# GitHub PagesでのWebサイト公開ガイド

## 📋 作成したファイル

以下のファイルが `website/` ディレクトリに作成されています：

- `index.html` - トップページ（アプリ紹介）
- `how-to-use.html` - 使い方ガイド
- `privacy-policy.html` - プライバシーポリシー
- `support.html` - サポートページ
- `css/style.css` - スタイルシート
- `README.md` - 説明ファイル

## 🚀 GitHub Pagesでの公開手順

### ステップ1: GitHubアカウントの作成（未登録の場合）

1. [GitHub](https://github.com/)にアクセス
2. 「Sign up」をクリック
3. ユーザー名、メールアドレス、パスワードを入力
4. アカウントを作成

### ステップ2: リポジトリの作成

1. GitHubにログイン
2. 右上の「+」ボタンをクリック
3. 「New repository」を選択
4. 以下の情報を入力：
   - **Repository name**: `premama-app-website`（任意の名前）
   - **Description**: 「プレママごはん日記 アプリ公式サイト」（任意）
   - **Public** を選択（GitHub PagesはPublicリポジトリで無料）
   - 「Add a README file」はチェック不要
5. 「Create repository」をクリック

### ステップ3: ファイルのアップロード

#### 方法1: Webブラウザからアップロード（簡単）

1. 作成したリポジトリのページで「uploading an existing file」をクリック
2. `website/` ディレクトリ内のすべてのファイルとフォルダをドラッグ&ドロップ：
   - `index.html`
   - `how-to-use.html`
   - `privacy-policy.html`
   - `support.html`
   - `css/` フォルダ（`style.css`を含む）
3. ページ下部の「Commit changes」をクリック

#### 方法2: Gitコマンドを使用（上級者向け）

```bash
cd /Users/fudeneco/Documents/Development/food_journal_app/website
git init
git add .
git commit -m "Initial commit: Add website files"
git branch -M main
git remote add origin https://github.com/yourusername/premama-app-website.git
git push -u origin main
```

### ステップ4: GitHub Pagesの有効化

1. リポジトリの「Settings」タブを開く
2. 左側のメニューから「Pages」を選択
3. 「Source」セクションで：
   - 「Deploy from a branch」を選択
   - 「Branch」で「main」（または「master」）を選択
   - 「/ (root)」を選択
4. 「Save」をクリック

### ステップ5: URLの確認

1. 数分待つ（GitHub Pagesの設定が反映されるまで、通常1〜5分）
2. 「Pages」設定ページに表示されるURLを確認
3. URL形式: `https://yourusername.github.io/premama-app-website/`

## 📝 各ページのURL

公開後のURL例（`yourusername`と`premama-app-website`は実際の値に置き換え）：

- **トップページ**: `https://yourusername.github.io/premama-app-website/`
- **使い方**: `https://yourusername.github.io/premama-app-website/how-to-use.html`
- **プライバシーポリシー**: `https://yourusername.github.io/premama-app-website/privacy-policy.html`
- **サポート**: `https://yourusername.github.io/premama-app-website/support.html`

## ✅ App Store Connectで使用するURL

以下のURLをApp Store Connectに入力してください：

- **プライバシーポリシーURL**: `https://yourusername.github.io/premama-app-website/privacy-policy.html`
- **サポートURL**: `https://yourusername.github.io/premama-app-website/support.html`

## 🔄 ファイルの更新方法

### Webブラウザから更新

1. GitHubのリポジトリでファイルを開く
2. 鉛筆アイコン（Edit）をクリック
3. 内容を編集
4. 「Commit changes」をクリック
5. 数分で自動的に反映されます

### Gitコマンドで更新

```bash
cd /Users/fudeneco/Documents/Development/food_journal_app/website
git add .
git commit -m "Update website content"
git push
```

## 🎨 カスタマイズ

### 連絡先情報の追加

`support.html`の「お問い合わせ方法」セクションに、メールアドレスやお問い合わせフォームのURLを追加してください。

### スクリーンショットの追加

1. スクリーンショット画像を準備
2. `website/` ディレクトリに `images/` フォルダを作成
3. 画像をアップロード
4. `index.html`の「アプリの画面」セクションに画像を追加

### App Storeリンクの追加

`index.html`の「App Storeでダウンロード」ボタンに、実際のApp Storeのリンクを追加してください。

## ⚠️ 注意事項

1. **リポジトリ名**: 一度設定すると変更できますが、URLも変わるため注意
2. **公開設定**: Publicリポジトリでないと、GitHub Pagesの無料プランは使用できません
3. **反映時間**: ファイルをアップロードしてから、反映まで数分かかる場合があります
4. **ファイル名**: 大文字小文字を区別するため、リンクのURLと一致させる必要があります

## 🆘 トラブルシューティング

### ページが表示されない

1. GitHub Pagesが有効になっているか確認
2. ブランチ名が正しいか確認（main または master）
3. 数分待ってから再度アクセス
4. ブラウザのキャッシュをクリア

### スタイルが適用されない

1. `css/style.css`が正しくアップロードされているか確認
2. HTMLファイル内のパスが正しいか確認（`css/style.css`）

### 404エラーが表示される

1. ファイル名が正しいか確認
2. ファイルがリポジトリにアップロードされているか確認
3. URLの大文字小文字が正しいか確認

## 📞 次のステップ

Webサイトが公開できたら：
1. URLを確認して、各ページが正しく表示されることを確認
2. App Store ConnectでプライバシーポリシーURLとサポートURLを入力
3. 必要に応じて、内容をカスタマイズ
