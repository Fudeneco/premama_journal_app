// 星座占いのユーティリティクラス
import 'package:flutter/material.dart';

class ZodiacInfo {
  final String name;
  final String luckyColor;
  final String luckyItem;
  final String emoji;

  ZodiacInfo({
    required this.name,
    required this.luckyColor,
    required this.luckyItem,
    required this.emoji,
  });
}

class ZodiacUtils {
  // 誕生日から星座を取得
  static ZodiacInfo? getZodiacFromBirthday(DateTime? birthday) {
    if (birthday == null) return null;

    final month = birthday.month;
    final day = birthday.day;

    // 星座の判定（一般的な境界日）
    if ((month == 3 && day >= 21) || (month == 4 && day <= 19)) {
      return _getZodiacInfo('牡羊座');
    } else if ((month == 4 && day >= 20) || (month == 5 && day <= 20)) {
      return _getZodiacInfo('牡牛座');
    } else if ((month == 5 && day >= 21) || (month == 6 && day <= 21)) {
      return _getZodiacInfo('双子座');
    } else if ((month == 6 && day >= 22) || (month == 7 && day <= 22)) {
      return _getZodiacInfo('蟹座');
    } else if ((month == 7 && day >= 23) || (month == 8 && day <= 22)) {
      return _getZodiacInfo('獅子座');
    } else if ((month == 8 && day >= 23) || (month == 9 && day <= 22)) {
      return _getZodiacInfo('乙女座');
    } else if ((month == 9 && day >= 23) || (month == 10 && day <= 23)) {
      return _getZodiacInfo('天秤座');
    } else if ((month == 10 && day >= 24) || (month == 11 && day <= 22)) {
      return _getZodiacInfo('蠍座');
    } else if ((month == 11 && day >= 23) || (month == 12 && day <= 21)) {
      return _getZodiacInfo('射手座');
    } else if ((month == 12 && day >= 22) || (month == 1 && day <= 19)) {
      return _getZodiacInfo('山羊座');
    } else if ((month == 1 && day >= 20) || (month == 2 && day <= 18)) {
      return _getZodiacInfo('水瓶座');
    } else {
      return _getZodiacInfo('魚座');
    }
  }

  // 星座情報を取得
  static ZodiacInfo _getZodiacInfo(String zodiacName) {
    final zodiacData = {
      '牡羊座': ZodiacInfo(
        name: '牡羊座',
        luckyColor: 'レッド',
        luckyItem: 'ハートのアクセサリー',
        emoji: '♈',
      ),
      '牡牛座': ZodiacInfo(
        name: '牡牛座',
        luckyColor: 'グリーン',
        luckyItem: '植物や花',
        emoji: '♉',
      ),
      '双子座': ZodiacInfo(
        name: '双子座',
        luckyColor: 'イエロー',
        luckyItem: '本やノート',
        emoji: '♊',
      ),
      '蟹座': ZodiacInfo(
        name: '蟹座',
        luckyColor: 'シルバー',
        luckyItem: '月のモチーフ',
        emoji: '♋',
      ),
      '獅子座': ZodiacInfo(
        name: '獅子座',
        luckyColor: 'ゴールド',
        luckyItem: '太陽のモチーフ',
        emoji: '♌',
      ),
      '乙女座': ZodiacInfo(
        name: '乙女座',
        luckyColor: 'ベージュ',
        luckyItem: '整理整頓グッズ',
        emoji: '♍',
      ),
      '天秤座': ZodiacInfo(
        name: '天秤座',
        luckyColor: 'ピンク',
        luckyItem: 'バランスの取れたもの',
        emoji: '♎',
      ),
      '蠍座': ZodiacInfo(
        name: '蠍座',
        luckyColor: 'ダークレッド',
        luckyItem: '神秘的なアクセサリー',
        emoji: '♏',
      ),
      '射手座': ZodiacInfo(
        name: '射手座',
        luckyColor: 'パープル',
        luckyItem: '旅のモチーフ',
        emoji: '♐',
      ),
      '山羊座': ZodiacInfo(
        name: '山羊座',
        luckyColor: 'ブラウン',
        luckyItem: '実用的なアイテム',
        emoji: '♑',
      ),
      '水瓶座': ZodiacInfo(
        name: '水瓶座',
        luckyColor: 'アクアブルー',
        luckyItem: '水のモチーフ',
        emoji: '♒',
      ),
      '魚座': ZodiacInfo(
        name: '魚座',
        luckyColor: 'シーグリーン',
        luckyItem: '海のモチーフ',
        emoji: '♓',
      ),
    };

    return zodiacData[zodiacName] ?? zodiacData['牡羊座']!;
  }
}


