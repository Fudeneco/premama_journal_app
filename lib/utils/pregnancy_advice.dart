// 妊娠週数に応じたアドバイスを提供するユーティリティクラス
import 'package:flutter/material.dart';

class PregnancyAdvice {
  final int week;
  final String period; // 初期、中期、後期
  final String title;
  final String description;
  final List<String> tips;
  final Color color;

  PregnancyAdvice({
    required this.week,
    required this.period,
    required this.title,
    required this.description,
    required this.tips,
    required this.color,
  });

  // 週数に応じたアドバイスを取得
  static PregnancyAdvice? getAdviceForWeek(int? week) {
    if (week == null) return null;

    if (week <= 12) {
      // 初期（～12週）
      return PregnancyAdvice(
        week: week,
        period: '初期',
        title: '妊娠初期の食事ポイント',
        description: '赤ちゃんの重要な器官が形成される大切な時期です。',
        tips: [
          '葉酸を積極的に摂取しましょう（緑黄色野菜、豆類、果物）',
          'つわりで食べられない時は、無理せず食べられるものを',
          '少量ずつ、こまめに食べるのがおすすめ',
          '水分補給を忘れずに',
          '生ものやアルコールは避けましょう',
        ],
        color: const Color(0xFFE8F5E9), // 薄い緑
      );
    } else if (week <= 27) {
      // 中期（13～27週）
      return PregnancyAdvice(
        week: week,
        period: '中期',
        title: '妊娠中期の食事ポイント',
        description: '安定期に入り、食欲も戻ってくる時期です。',
        tips: [
          '鉄分をしっかり摂取しましょう（肉、魚、豆類、野菜）',
          'タンパク質も重要です（肉、魚、卵、乳製品、豆類）',
          'カルシウムも意識して（乳製品、小魚、豆類）',
          'バランスの良い食事を心がけましょう',
          '適度な運動も取り入れて',
        ],
        color: const Color(0xFFE3F2FD), // 薄い青
      );
    } else {
      // 後期（28週～）
      return PregnancyAdvice(
        week: week,
        period: '後期',
        title: '妊娠後期の食事ポイント',
        description: '赤ちゃんが大きく成長し、出産に向けて準備する時期です。',
        tips: [
          '体重管理を意識しましょう',
          'むくみ対策：塩分を控えめに',
          '鉄分・タンパク質を継続して摂取',
          '消化の良いものを選びましょう',
          '便秘対策：食物繊維を積極的に',
        ],
        color: const Color(0xFFFFF3E0), // 薄いオレンジ
      );
    }
  }
}

