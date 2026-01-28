// 食事記録のデータモデル
class FoodEntry {
  final String id;
  final DateTime date; // 記録日
  final String foodName; // 食べたもの
  final DateTime? mealTime; // 食べた時間（朝・昼・夜・間食など）
  final String? mealType; // 朝食、昼食、夕食、間食など
  final String? memo; // メモ（レシピなど）
  final List<String> tags; // タグ（任意）
  final List<String> photoPaths; // 写真のパス（1〜数枚）
  final double? calories; // カロリー（kcal）
  final String? portionSize; // 分量（少/普/多）

  FoodEntry({
    required this.id,
    required this.date,
    required this.foodName,
    this.mealTime,
    this.mealType,
    this.memo,
    this.tags = const [],
    this.photoPaths = const [],
    this.calories,
    this.portionSize,
  });

  // 同じ日に食事記録があるかチェック用
  bool isSameDate(DateTime other) {
    return date.year == other.year &&
        date.month == other.month &&
        date.day == other.day;
  }
}

