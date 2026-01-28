sßßßß¥®7#!/bin/bash
# アプリを実行するスクリプト（自動で既存プロセスを終了してから起動）

cd ~/Documents/Development/food_journal_app

echo "既存のFlutterプロセスを終了しています..."
# 実行中のFlutterプロセスを終了
pkill -f "flutter run" 2>/dev/null
pkill -f "flutter_tools" 2>/dev/null
sleep 2

# Flutter環境の設定
export PATH="$HOME/flutter/bin:$PATH"
eval "$(/opt/homebrew/bin/brew shellenv)"
export LANG=en_US.UTF-8

# デバイスを確認
echo "デバイスを確認しています..."
DEVICE_ID=$(flutter devices | grep "iPhone" | head -1 | awk '{print $5}')

if [ -z "$DEVICE_ID" ]; then
    echo "iOSシミュレーターが見つかりません。デフォルトで実行します。"
    flutter run
else
    echo "デバイス $DEVICE_ID で実行します..."
    flutter run -d "$DEVICE_ID"
fi

