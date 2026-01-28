# リリース前チェックリスト

## 🔴 必須項目（リリース前に必ず対応）

### 1. AdMob設定
- [ ] Google AdMobアカウントの作成・確認
- [ ] アプリの登録とApp IDの取得
  - iOS App ID: `ca-app-pub-XXXXXXXX~XXXXXXXX`
  - Android App ID: `ca-app-pub-XXXXXXXX~XXXXXXXX`
- [ ] バナー広告ユニットIDの作成
  - iOS Banner Ad Unit ID: `ca-app-pub-XXXXXXXX/XXXXXXXX`
  - Android Banner Ad Unit ID: `ca-app-pub-XXXXXXXX/XXXXXXXX`

**変更が必要なファイル:**
- [ ] `ios/Runner/Info.plist` - `GADApplicationIdentifier`を本番IDに変更
- [ ] `android/app/src/main/AndroidManifest.xml` - `com.google.android.gms.ads.APPLICATION_ID`を本番IDに変更
- [ ] `lib/services/ad_service.dart` - `_bannerAdUnitId`の本番IDを設定

**現在の設定（テストID）:**
- iOS App ID: `ca-app-pub-3940256099942544~1458002511`
- Android App ID: `ca-app-pub-3940256099942544~3347511713`
- iOS Banner: `ca-app-pub-3940256099942544/2934735716`
- Android Banner: `ca-app-pub-3940256099942544/6300978111`

### 2. アプリID（Bundle Identifier）の設定
- [ ] 独自のアプリIDを決定
  - 推奨形式: `com.yourcompany.premamamafoodjournal`
  - または: `jp.yourcompany.premamamafoodjournal`
- [ ] iOS: XcodeでBundle Identifierを変更
  - Xcode > Target > General > Identity > Bundle Identifier
- [ ] Android: `android/app/build.gradle.kts`の`applicationId`を変更

**現在の設定:**
- Android: `com.example.food_journal_app`（プレースホルダー）

### 3. アプリ内課金の実装確認
- [ ] App Store Connectでサブスクリプション商品の登録
- [ ] Google Play Consoleでサブスクリプション商品の登録
- [ ] 購入フローの動作確認
- [ ] レシート検証の実装確認
- [ ] 購入状態の復元機能の動作確認

### 4. Android署名設定
- [ ] リリース用キーストアの作成
  ```bash
  keytool -genkey -v -keystore ~/release-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias release
  ```
- [ ] `android/key.properties`ファイルの作成（gitignoreに追加）
  ```properties
  storePassword=your_store_password
  keyPassword=your_key_password
  keyAlias=release
  storeFile=/path/to/release-keystore.jks
  ```
- [ ] `android/app/build.gradle.kts`に署名設定を追加
- [ ] キーストアファイルを安全に保管（バックアップ推奨）

### 5. プライバシーポリシー
- [ ] プライバシーポリシーをWebサイトに公開
- [ ] URLを取得
- [ ] App Store ConnectにURLを登録
- [ ] Google Play ConsoleにURLを登録

### 6. バージョン情報
- [ ] `pubspec.yaml`のバージョン番号を確認
  - 現在: `version: 1.0.0+1`
  - 初回リリースとして適切

---

## 🟡 推奨項目（リリース前に確認推奨）

### 1. SKAdNetwork識別子（iOS）
- [ ] `Info.plist`にSKAdNetwork識別子を追加
- [ ] AdMobのSKAdNetwork IDを追加
- [ ] 警告を解消（現在49個の識別子が不足）

### 2. アプリ説明文・スクリーンショット
- [ ] App Store Connect用の説明文を準備
- [ ] スクリーンショットの準備（各デバイスサイズ）
- [ ] アプリアイコンの最終確認

### 3. テスト
- [ ] TestFlight（iOS）での最終テスト
- [ ] 内部テスト（Android）での最終テスト
- [ ] 主要機能の動作確認
- [ ] パフォーマンステスト

### 4. その他
- [ ] アプリ名の最終確認: `プレママごはん日記`
- [ ] カテゴリの選択（App Store / Google Play）
- [ ] 年齢制限の設定
- [ ] コンテンツレーティング

---

## 📝 変更が必要なファイル一覧

### iOS
1. `ios/Runner/Info.plist`
   - `GADApplicationIdentifier`を本番IDに変更
   - SKAdNetwork識別子の追加（推奨）

### Android
1. `android/app/build.gradle.kts`
   - `applicationId`を本番IDに変更
   - 署名設定の追加

2. `android/app/src/main/AndroidManifest.xml`
   - `com.google.android.gms.ads.APPLICATION_ID`を本番IDに変更

3. `android/key.properties`（新規作成）
   - 署名情報を設定

### Dart
1. `lib/services/ad_service.dart`
   - `_bannerAdUnitId`の本番IDを設定

---

## 🚀 リリース手順

### iOS
1. Xcodeでプロジェクトを開く
2. Bundle Identifierを設定
3. Signing & Capabilitiesで配布証明書を設定
4. Product > Archiveでアーカイブを作成
5. App Store Connectにアップロード
6. App Store Connectで審査情報を入力
7. 審査提出

### Android
1. リリースビルドを作成
   ```bash
   flutter build appbundle --release
   ```
2. Google Play Consoleにアップロード
3. ストア情報を入力
4. 審査提出

---

## ⚠️ 注意事項

1. **AdMob ID**: テストIDのままリリースしないこと
2. **アプリID**: プレースホルダーのままリリースできない
3. **署名**: Androidのキーストアは必ずバックアップを取ること
4. **プライバシーポリシー**: 必須項目なので必ず公開すること
5. **テスト**: 実機での最終確認を必ず行うこと

---

## 📞 サポート

問題が発生した場合は、以下を確認してください：
- Flutterのバージョン
- Xcode/Android Studioのバージョン
- エラーログ
- 設定ファイルの内容
