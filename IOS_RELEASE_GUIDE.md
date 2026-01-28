# iOS版リリース準備ガイド

## ✅ 現在の設定状況

### 設定済み
- **Bundle Identifier**: `com.rikaneco.premamaGohanDiary` ✅
- **Development Team**: `J72YSSCL34` ✅
- **アプリ名**: `プレママごはん日記` ✅
- **バージョン**: `1.0.0+1` ✅
- **最小iOSバージョン**: `13.0` ✅

### 変更が必要
- **AdMob App ID**: テストID → 本番IDに変更が必要
- **AdMob Banner Ad Unit ID**: テストID → 本番IDに変更が必要

---

## 🔴 必須作業（リリース前に必ず実施）

### 1. AdMob設定

#### 1-1. Google AdMobアカウントでアプリを登録
1. [Google AdMob](https://apps.admob.com/)にログイン
2. 「アプリ」タブを開く
3. 「アプリを追加」をクリック
4. プラットフォーム: **iOS** を選択
5. アプリ名: `プレママごはん日記`
6. Bundle ID: `com.rikaneco.premamaGohanDiary`
7. 「アプリを追加」をクリック
8. **iOS App ID**をコピー（形式: `ca-app-pub-XXXXXXXX~XXXXXXXX`）

#### 1-2. バナー広告ユニットIDを作成
1. AdMobで作成したアプリを選択
2. 「広告ユニット」タブを開く
3. 「広告ユニットを作成」をクリック
4. 広告形式: **バナー** を選択
5. 広告ユニット名: `iOS Banner`（任意）
6. 「広告ユニットを作成」をクリック
7. **広告ユニットID**をコピー（形式: `ca-app-pub-XXXXXXXX/XXXXXXXX`）

#### 1-3. ファイルを更新

**① `ios/Runner/Info.plist`**
```xml
<key>GADApplicationIdentifier</key>
<string>ca-app-pub-XXXXXXXX~XXXXXXXX</string>  <!-- 本番のApp IDに変更 -->
```

**② `lib/services/ad_service.dart`**
```dart
String get _bannerAdUnitId {
  if (kDebugMode) {
    return defaultTargetPlatform == TargetPlatform.iOS
        ? 'ca-app-pub-3940256099942544/2934735716' // iOS テスト広告（デバッグ時のみ）
        : 'ca-app-pub-3940256099942544/6300978111'; // Android テスト広告
  }
  return 'ca-app-pub-XXXXXXXX/XXXXXXXX'; // 本番のiOS Banner Ad Unit IDに変更
}
```

---

### 2. App Store Connectでの準備

#### 2-1. アプリ情報の登録
1. [App Store Connect](https://appstoreconnect.apple.com/)にログイン
2. 「マイApp」を開く
3. 「+」ボタンから「新しいApp」を選択
4. 以下の情報を入力：
   - **プラットフォーム**: iOS
   - **名前**: `プレママごはん日記`
   - **プライマリ言語**: 日本語
   - **Bundle ID**: `com.rikaneco.premamaGohanDiary`
   - **SKU**: 任意の一意の文字列（例: `premama-gohan-diary-001`）
   - **ユーザーアクセス**: 完全アクセス（または制限付きアクセス）

#### 2-2. アプリ情報の入力
- **カテゴリ**: ヘルスケア/フィットネス、ライフスタイル
- **年齢制限**: 4+（または適切な年齢）
- **プライバシーポリシーURL**: 公開済みのURLを入力（必須）

#### 2-3. 価格と販売地域
- **価格**: 無料
- **販売地域**: 希望する地域を選択

#### 2-4. アプリ内課金の設定（プレミアム機能がある場合）
1. 「機能」>「App内課金」を開く
2. サブスクリプション商品を作成
3. 商品ID、価格、期間を設定

---

### 3. Xcodeでの設定確認

#### 3-1. 署名と機能の確認
1. Xcodeでプロジェクトを開く
   ```bash
   open ios/Runner.xcworkspace
   ```
2. 左側のプロジェクトナビゲーターで「Runner」を選択
3. 「Signing & Capabilities」タブを開く
4. 以下を確認：
   - **Team**: 正しい開発チームが選択されている
   - **Bundle Identifier**: `com.rikaneco.premamaGohanDiary`
   - **Automatically manage signing**: チェックが入っている

#### 3-2. ビルド設定の確認
1. 「Build Settings」タブを開く
2. 以下を確認：
   - **iOS Deployment Target**: `13.0`以上
   - **Version**: `1.0.0`
   - **Build**: `1`

---

### 4. アーカイブとアップロード

#### 4-1. アーカイブの作成
1. Xcodeのメニューから「Product」>「Scheme」>「Runner」を選択
2. 「Product」>「Destination」>「Any iOS Device」を選択
3. 「Product」>「Archive」を選択
4. アーカイブが完了するまで待つ

#### 4-2. App Store Connectへのアップロード
1. アーカイブが完了すると「Organizer」ウィンドウが開く
2. 作成したアーカイブを選択
3. 「Distribute App」をクリック
4. 「App Store Connect」を選択
5. 「Upload」を選択
6. 配布オプションを確認（通常はデフォルトでOK）
7. 「Upload」をクリック
8. アップロードが完了するまで待つ（数分〜数十分）

---

### 5. App Store Connectでの審査提出

#### 5-1. ビルドの選択
1. App Store Connectでアプリを開く
2. 「TestFlight」タブを開く
3. アップロードしたビルドが表示されるまで待つ（数分〜1時間）
4. ビルドが表示されたら、そのビルドを選択

#### 5-2. 審査情報の入力
1. 「App Store」タブを開く
2. 「1.0 の準備ができました」セクションで「審査用に提出」をクリック
3. 以下の情報を入力：
   - **スクリーンショット**: 各デバイスサイズで必要
   - **説明**: アプリの説明文
   - **キーワード**: 検索用キーワード
   - **サポートURL**: サポートページのURL
   - **マーケティングURL**: オプション
   - **プライバシーポリシーURL**: 必須

#### 5-3. 審査提出
1. すべての情報を入力
2. 「審査に提出」をクリック
3. 審査完了まで待つ（通常1〜7日）

---

## 🟡 推奨作業

### 1. SKAdNetwork識別子の追加
`ios/Runner/Info.plist`に以下を追加（AdMob用）：
```xml
<key>SKAdNetworkItems</key>
<array>
  <dict>
    <key>SKAdNetworkIdentifier</key>
    <string>cstr6suwn9.skadnetwork</string>
  </dict>
  <!-- 他のAdMob SKAdNetwork IDも追加 -->
</array>
```

### 2. TestFlightでのテスト
1. App Store Connectで「TestFlight」タブを開く
2. 内部テスターを追加
3. ビルドを配布
4. 実機でテスト

### 3. スクリーンショットの準備
- iPhone 6.7インチ（iPhone 14 Pro Maxなど）
- iPhone 6.5インチ（iPhone 11 Pro Maxなど）
- iPhone 5.5インチ（iPhone 8 Plusなど）
- iPad Pro 12.9インチ（オプション）

---

## 📝 チェックリスト

### リリース前
- [ ] AdMob App IDを本番IDに変更
- [ ] AdMob Banner Ad Unit IDを本番IDに変更
- [ ] App Store Connectでアプリを登録
- [ ] プライバシーポリシーを公開
- [ ] スクリーンショットを準備
- [ ] アプリ説明文を準備
- [ ] Xcodeで署名設定を確認
- [ ] アーカイブを作成
- [ ] App Store Connectにアップロード
- [ ] TestFlightでテスト（推奨）

### 審査提出前
- [ ] すべての必須情報を入力
- [ ] スクリーンショットをアップロード
- [ ] プライバシーポリシーURLを設定
- [ ] サポートURLを設定
- [ ] 審査提出

---

## ⚠️ 注意事項

1. **AdMob ID**: テストIDのままリリースしないこと
2. **Bundle ID**: 一度リリースすると変更できないため、慎重に確認
3. **プライバシーポリシー**: 必須項目なので必ず公開すること
4. **審査**: 初回審査は通常1〜7日かかります
5. **バージョン**: 次回更新時は`1.0.1+2`のようにバージョンを上げる

---

## 🆘 トラブルシューティング

### アーカイブが作成できない
- Xcodeのバージョンを確認
- 署名設定を確認
- クリーンビルドを試す（Product > Clean Build Folder）

### アップロードが失敗する
- インターネット接続を確認
- Xcodeを最新版に更新
- 証明書の有効期限を確認

### ビルドがApp Store Connectに表示されない
- アップロードから反映まで時間がかかることがある（最大1時間）
- メール通知を確認
- App Store Connectの「処理中」を確認
