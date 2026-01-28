# スクリーンショット撮影ガイド

## 必要なデバイスサイズ

App Store Connectに提出するには、以下の2つのサイズが必要です：

1. **iPhone 14 Pro Max**（6.7インチ）
   - 解像度: 1290 x 2796 ピクセル

2. **iPhone 11 Pro Max**（6.5インチ）
   - 解像度: 1242 x 2688 ピクセル

## シミュレーターでデバイスを追加する方法

### 方法1: Xcodeから追加（推奨）

1. **Xcodeを開く**
2. **メニューバーから選択**
   - `Xcode` → `Settings`（または `Preferences`）
   - `Platforms` タブを選択
   - または、`Window` → `Devices and Simulators`

3. **シミュレーターを追加**
   - `Devices and Simulators` ウィンドウが開く
   - 左側の `Simulators` タブを選択
   - 左下の `+` ボタンをクリック
   - 以下のデバイスを追加：
     - **Device Type**: iPhone 14 Pro Max
     - **OS Version**: 利用可能な最新のiOSバージョン
     - **Device Type**: iPhone 11 Pro Max
     - **OS Version**: 利用可能な最新のiOSバージョン

### 方法2: コマンドラインから追加

ターミナルで以下のコマンドを実行：

```bash
# 利用可能なデバイスタイプを確認
xcrun simctl list devicetypes

# iPhone 14 Pro Maxを追加
xcrun simctl create "iPhone 14 Pro Max" "iPhone 14 Pro Max" "iOS 17.0"

# iPhone 11 Pro Maxを追加
xcrun simctl create "iPhone 11 Pro Max" "iPhone 11 Pro Max" "iOS 17.0"
```

（iOSのバージョンは、インストールされているバージョンに合わせて変更してください）

### 方法3: シミュレーターアプリから直接選択

1. **シミュレーターを開く**
2. **メニューバーから選択**
   - `File` → `New Simulator...`
   - または、`Device` → `Manage Devices...`
3. **デバイスを追加**
   - `+` ボタンをクリック
   - Device Typeで「iPhone 14 Pro Max」または「iPhone 11 Pro Max」を選択
   - Runtimeで利用可能なiOSバージョンを選択
   - `Create` をクリック

## デバイスが見つからない場合

### iOSバージョンがインストールされていない場合

1. **Xcodeを開く**
2. **Xcode** → **Settings** → **Platforms** タブ
3. 必要なiOSバージョンをダウンロード

### 代替デバイス

もしiPhone 14 Pro MaxやiPhone 11 Pro Maxが利用できない場合、以下の代替デバイスも使用できます：

- **iPhone 15 Pro Max**（6.7インチ）- iPhone 14 Pro Maxの代替
- **iPhone 13 Pro Max**（6.7インチ）- iPhone 14 Pro Maxの代替
- **iPhone XS Max**（6.5インチ）- iPhone 11 Pro Maxの代替

## スクリーンショットの撮影方法

1. **シミュレーターでデバイスを起動**
   - `Device` → 目的のデバイスを選択

2. **アプリを実行**
   - Xcodeから実行するか、既にインストールされているアプリを起動

3. **スクリーンショットを撮影**
   - `Cmd + S` を押す
   - または、`Device` → `Screenshot` を選択
   - 保存先を選択

## 注意事項

- スクリーンショットは自動的に正しい解像度で保存されます
- 各デバイスサイズで同じ画面を撮影してください
- ステータスバーの時刻は固定（9:41など）になりますが、問題ありません
