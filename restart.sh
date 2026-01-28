#!/bin/bash
# アプリを完全に再起動するスクリプト（CocoaPodsも再インストール）

cd ~/Documents/Development/food_journal_app

echo "既存のFlutterプロセスを終了しています..."
# 実行中のFlutterプロセスを終了
pkill -f "flutter run" 2>/dev/null
pkill -f "flutter_tools" 2>/dev/null
sleep 2

echo "CocoaPodsを再インストールしています..."
# CocoaPodsを再インストール
cd ios
eval "$(/opt/homebrew/bin/brew shellenv)"
pod install
cd ..

echo "ビルドキャッシュをクリーンアップしています..."
# Flutter環境の設定
export PATH="$HOME/flutter/bin:$PATH"
eval "$(/opt/homebrew/bin/brew shellenv)"
export LANG=en_US.UTF-8
flutter clean

echo "アプリを起動しています..."
# デバイスを確認
DEVICE_ID=$(flutter devices | grep "iPhone" | head -1 | awk '{print $5}')

if [ -z "$DEVICE_ID" ]; then
    echo "iOSシミュレーターが見つかりません。デフォルトで実行します。"
    flutter run
else
    echo "デバイス $DEVICE_ID で実行します..."
    flutter run -d "$DEVICE_ID"
fi

