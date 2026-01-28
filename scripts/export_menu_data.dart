import 'dart:io';
import '../lib/utils/menu_data_export.dart';

/// メニューデータとタグ情報をJSONファイルに書き出すスクリプト
void main() async {
  try {
    await exportMenuDataWithTags();
    exit(0);
  } catch (e, stackTrace) {
    print('エラーが発生しました: $e');
    print('スタックトレース: $stackTrace');
    exit(1);
  }
}

