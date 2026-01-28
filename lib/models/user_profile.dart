// ユーザープロフィールのデータモデル
class UserProfile {
  final int? age; // 年齢
  final int? pregnancyWeek; // 妊娠週数
  final DateTime? dueDate; // 出産予定日
  final DateTime? birthday; // 誕生日
  final String? allergies; // アレルギー情報（オプション）
  final String? goals; // 目標（例：栄養バランス、体重管理）
  final double? currentWeight; // 現在の体重
  final double? targetWeight; // 目標体重
  final DateTime? createdDate; // プロフィール作成日

  UserProfile({
    this.age,
    this.pregnancyWeek,
    this.dueDate,
    this.birthday,
    this.allergies,
    this.goals,
    this.currentWeight,
    this.targetWeight,
    this.createdDate,
  });

  // 誕生日から年齢を計算
  int? calculateAge() {
    if (birthday == null) return null;
    final now = DateTime.now();
    int age = now.year - birthday!.year;
    if (now.month < birthday!.month ||
        (now.month == birthday!.month && now.day < birthday!.day)) {
      age--;
    }
    return age;
  }

  // 妊娠週数を計算（出産予定日から）
  int? calculatePregnancyWeek() {
    if (dueDate == null) return pregnancyWeek; // 出産予定日がない場合は手動入力値を返す
    final now = DateTime.now();
    final daysDiff = dueDate!.difference(now).inDays;
    // 出産予定日は通常40週0日（280日後）
    // 現在の週数 = 40 - (残り日数 / 7)
    final weeksRemaining = daysDiff / 7;
    final currentWeek = (40 - weeksRemaining).ceil();
    // 0週未満や40週超は適切な範囲に制限
    if (currentWeek < 0) return 0;
    if (currentWeek > 40) return 40;
    return currentWeek;
  }

  // 現在の妊娠週数を取得（自動計算を優先）
  int? getCurrentPregnancyWeek() {
    final calculatedWeek = calculatePregnancyWeek();
    return calculatedWeek ?? pregnancyWeek;
  }
}

