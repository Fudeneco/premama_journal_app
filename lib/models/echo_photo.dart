// エコー写真のデータモデル
class EchoPhoto {
  final String id;
  final DateTime date; // 撮影日
  final String photoPath; // 写真のパス
  final String? memo; // メモ（妊娠週数、赤ちゃんの様子など）
  final int? pregnancyWeek; // 妊娠週数（オプション）

  EchoPhoto({
    required this.id,
    required this.date,
    required this.photoPath,
    this.memo,
    this.pregnancyWeek,
  });
}


