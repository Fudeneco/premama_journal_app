# AdMob設定ガイド

## 📋 現在の設定状況

### iOS
- **App ID（テスト）**: `ca-app-pub-3940256099942544~1458002511`
- **Banner Ad Unit ID（テスト）**: `ca-app-pub-3940256099942544/2934735716`

### Android
- **App ID（テスト）**: `ca-app-pub-3940256099942544~3347511713`
- **Banner Ad Unit ID（テスト）**: `ca-app-pub-3940256099942544/6300978111`

---

## 🚀 AdMob設定手順

### ステップ1: Google AdMobアカウントの準備

#### 1-1. AdMobアカウントにログイン
1. [Google AdMob](https://apps.admob.com/)にアクセス
2. Googleアカウントでログイン
3. 初回の場合は、AdMobアカウントの作成手順に従う

#### 1-2. 支払い情報の設定（初回のみ）
- AdMobで収益を得るには、支払い情報の登録が必要
- 「設定」>「支払い」から設定
- 初回リリース時点では必須ではないが、後で必要になる

---

### ステップ2: iOSアプリの登録

#### 2-1. アプリを追加
1. AdMobのダッシュボードで「アプリ」タブを開く
2. 「アプリを追加」ボタンをクリック
3. プラットフォームで「**iOS**」を選択
4. 以下の情報を入力：
   - **アプリ名**: `プレママごはん日記`
   - **Bundle ID**: `com.rikaneco.premamaGohanDiary`
5. 「アプリを追加」をクリック

#### 2-2. iOS App IDを取得
1. 作成したアプリをクリック
2. 「アプリ設定」セクションで「**App ID**」を確認
3. 形式: `ca-app-pub-XXXXXXXX~XXXXXXXX`
4. **このApp IDをコピーして保存してください**

#### 2-3. バナー広告ユニットを作成
1. 同じアプリページで「広告ユニット」タブを開く
2. 「広告ユニットを作成」ボタンをクリック
3. 広告形式で「**バナー**」を選択
4. 広告ユニット名: `iOS Banner`（任意の名前）
5. 「広告ユニットを作成」をクリック
6. 「広告ユニットID」を確認
7. 形式: `ca-app-pub-XXXXXXXX/XXXXXXXX`
8. **この広告ユニットIDをコピーして保存してください**

---

### ステップ3: Androidアプリの登録（後で実施）

#### 3-1. アプリを追加
1. 「アプリ」タブで「アプリを追加」をクリック
2. プラットフォームで「**Android**」を選択
3. 以下の情報を入力：
   - **アプリ名**: `プレママごはん日記`
   - **パッケージ名**: `com.rikaneco.premamaGohanDiary`（または実際のAndroidパッケージ名）
4. 「アプリを追加」をクリック

#### 3-2. Android App IDと広告ユニットIDを取得
- iOSと同様の手順で取得
- **後でAndroid版をリリースする際に使用します**

---

### ステップ4: ファイルの更新

#### 4-1. iOS App IDを更新

**ファイル**: `ios/Runner/Info.plist`

**変更箇所**（27-28行目）:
```xml
<!-- 変更前（テストID） -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-3940256099942544~1458002511</string>

<!-- 変更後（本番ID） -->
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXX~XXXXXXXX</string>  <!-- AdMobで取得したiOS App IDに置き換え -->
```

#### 4-2. iOS Banner Ad Unit IDを更新

**ファイル**: `lib/services/ad_service.dart`

**変更箇所**（17-24行目）:
```dart
String get _bannerAdUnitId {
  if (kDebugMode) {
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-3940256099942544/2934735716' // iOS テスト広告（デバッグ時のみ）
        : 'ca-app-pub-3940256099942544/6300978111'; // Android テスト広告
  }
  // 変更前
  return 'YOUR_BANNER_AD_UNIT_ID'; // 本番環境では実際の広告ユニットIDを設定
  
  // 変更後
  return defaultTargetPlatform == TargetPlatform.iOS
      ? 'ca-app-pub-XXXXXXXX/XXXXXXXX'  // AdMobで取得したiOS Banner Ad Unit ID
      : 'ca-app-pub-XXXXXXXX/XXXXXXXX';  // AdMobで取得したAndroid Banner Ad Unit ID（後で設定）
}
```

**完全なコード例**:
```dart
String get _bannerAdUnitId {
  if (kDebugMode) {
    // デバッグ時はテスト広告を使用
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-3940256099942544/2934735716' // iOS テスト広告
        : 'ca-app-pub-3940256099942544/6300978111'; // Android テスト広告
  }
  // 本番環境では実際の広告ユニットIDを使用
  return defaultTargetPlatform == TargetPlatform.iOS
      ? 'ca-app-pub-XXXXXXXX/XXXXXXXX'  // 本番のiOS Banner Ad Unit ID
      : 'ca-app-pub-XXXXXXXX/XXXXXXXX';  // 本番のAndroid Banner Ad Unit ID（後で設定）
}
```

---

## 📝 チェックリスト

### AdMobでの作業
- [ ] Google AdMobアカウントにログイン
- [ ] iOSアプリを登録
- [ ] iOS App IDを取得・保存
- [ ] iOS Banner広告ユニットを作成
- [ ] iOS Banner Ad Unit IDを取得・保存
- [ ] （後で）Androidアプリを登録
- [ ] （後で）Android App IDと広告ユニットIDを取得

### ファイルの更新
- [ ] `ios/Runner/Info.plist`の`GADApplicationIdentifier`を本番IDに変更
- [ ] `lib/services/ad_service.dart`の`_bannerAdUnitId`を本番IDに変更

### 動作確認
- [ ] デバッグモードでテスト広告が表示されることを確認
- [ ] リリースビルドで本番広告が表示されることを確認（リリース前に）

---

## ⚠️ 重要な注意事項

### 1. テストIDと本番IDの使い分け
- **デバッグモード（`kDebugMode == true`）**: テスト広告IDを使用
- **リリースビルド（`kDebugMode == false`）**: 本番広告IDを使用
- この設定により、開発中はテスト広告、リリース後は本番広告が自動的に表示されます

### 2. 広告の表示について
- 本番IDを設定しても、AdMobの審査が完了するまでテスト広告が表示される場合があります
- 通常、アプリリリース後24〜48時間以内に本番広告に切り替わります

### 3. 広告収益について
- 広告が表示されても、すぐに収益化されるわけではありません
- AdMobの収益化ポリシーを満たす必要があります
- 支払い情報の登録が必要です

### 4. テスト広告について
- テスト広告は収益化されません
- 開発中はテスト広告を使用することを推奨します
- 本番IDを設定しても、デバッグモードではテスト広告が表示されます

---

## 🔍 トラブルシューティング

### 広告が表示されない
1. AdMobでアプリが正しく登録されているか確認
2. App IDと広告ユニットIDが正しく設定されているか確認
3. デバッグモードの場合は、テスト広告IDが使用されていることを確認
4. ネットワーク接続を確認
5. AdMobのダッシュボードで広告リクエストが記録されているか確認

### テスト広告が表示されない
1. `kDebugMode`が`true`になっているか確認
2. テスト広告IDが正しく設定されているか確認
3. AdMobのテストデバイスに登録されているか確認（オプション）

### 本番広告が表示されない
1. リリースビルドで実行しているか確認（`kDebugMode == false`）
2. 本番IDが正しく設定されているか確認
3. AdMobの審査が完了しているか確認（通常24〜48時間）

---

## 📞 次のステップ

AdMob設定が完了したら：
1. ファイルを更新
2. 動作確認
3. App Store Connectでの準備に進む
