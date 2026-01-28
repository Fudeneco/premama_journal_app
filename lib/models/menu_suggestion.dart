// メニュー提案のデータモデル
class MenuSuggestion {
  final String name; // メニュー名
  final List<String> ingredients; // 主な食材
  final bool isMorningSicknessFriendly; // つわり対応
  final List<String> mealTypes; // 食事タイプ（朝食、昼食、夕食）
  final String description; // 説明
  final String? cookingTip; // 作り方のヒント
  final String? nutritionInfo; // 栄養情報

  MenuSuggestion({
    required this.name,
    required this.ingredients,
    required this.isMorningSicknessFriendly,
    required this.mealTypes,
    required this.description,
    this.cookingTip,
    this.nutritionInfo,
  });
}

// メニュー提案のデータベース
class MenuSuggestionDatabase {
  static final List<MenuSuggestion> _menus = [
    // 朝食
    MenuSuggestion(
      name: 'おかゆ',
      ingredients: ['米', '水'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食'],
      description: '消化が良く、つわり時にも食べやすい定番メニューです。',
      cookingTip: 'お米1に対して水5〜7の割合で炊きます。塩を少し加えると食べやすくなります。',
      nutritionInfo: '炭水化物が中心で、エネルギー補給に最適です。',
    ),
    MenuSuggestion(
      name: 'トーストとスクランブルエッグ',
      ingredients: ['パン', '卵', 'バター'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食'],
      description: '手軽に作れて、タンパク質も摂れる朝食メニューです。',
      cookingTip: '卵はしっかり加熱調理してください。バターの代わりにマーガリンでもOKです。',
      nutritionInfo: 'タンパク質と炭水化物のバランスが良いです。',
    ),
    MenuSuggestion(
      name: 'バナナとヨーグルト',
      ingredients: ['バナナ', 'ヨーグルト'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食'],
      description: 'さっぱりしていて、つわり時にも食べやすい組み合わせです。',
      cookingTip: 'バナナはスライスして、ヨーグルトと混ぜても良いです。',
      nutritionInfo: 'カルシウムとカリウムが摂れます。',
    ),
    MenuSuggestion(
      name: 'おにぎり',
      ingredients: ['米', 'のり', '梅干し'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食', '昼食'],
      description: '手軽に作れて、持ち運びも便利です。',
      cookingTip: '梅干しはつわり時の吐き気を抑える効果があります。',
      nutritionInfo: '炭水化物が中心で、エネルギー補給に最適です。',
    ),
    
    // 昼食
    MenuSuggestion(
      name: 'うどん',
      ingredients: ['うどん', 'だし', 'ねぎ'],
      isMorningSicknessFriendly: true,
      mealTypes: ['昼食'],
      description: '消化が良く、温かくて食べやすいメニューです。',
      cookingTip: '具材は天ぷらや卵など、好みで追加できます。',
      nutritionInfo: '炭水化物が中心で、消化が良いです。',
    ),
    MenuSuggestion(
      name: 'サンドイッチ',
      ingredients: ['パン', 'ハム', 'レタス', 'トマト'],
      isMorningSicknessFriendly: true,
      mealTypes: ['昼食'],
      description: '手軽に作れて、野菜も摂れるメニューです。',
      cookingTip: 'ハムはしっかり加熱調理したものを使用してください。',
      nutritionInfo: 'タンパク質とビタミンが摂れます。',
    ),
    MenuSuggestion(
      name: '親子丼',
      ingredients: ['米', '鶏肉', '卵', '玉ねぎ'],
      isMorningSicknessFriendly: false,
      mealTypes: ['昼食', '夕食'],
      description: 'タンパク質が豊富で、栄養バランスの良いメニューです。',
      cookingTip: '卵はしっかり加熱調理してください。',
      nutritionInfo: 'タンパク質と炭水化物のバランスが良いです。',
    ),
    MenuSuggestion(
      name: '冷やし中華',
      ingredients: ['中華麺', 'きゅうり', 'ハム', '卵'],
      isMorningSicknessFriendly: true,
      mealTypes: ['昼食'],
      description: 'さっぱりしていて、暑い日にも食べやすいメニューです。',
      cookingTip: '具材は好みで変更できます。',
      nutritionInfo: '炭水化物とタンパク質が摂れます。',
    ),
    
    // 夕食
    MenuSuggestion(
      name: '白身魚の煮付け',
      ingredients: ['白身魚', '大根', 'しょうが'],
      isMorningSicknessFriendly: true,
      mealTypes: ['夕食'],
      description: '消化が良く、タンパク質も摂れるメニューです。',
      cookingTip: 'しょうがはつわり時の吐き気を抑える効果があります。',
      nutritionInfo: 'タンパク質とDHAが摂れます。',
    ),
    MenuSuggestion(
      name: '鶏のから揚げ',
      ingredients: ['鶏肉', '片栗粉', 'しょうゆ'],
      isMorningSicknessFriendly: false,
      mealTypes: ['夕食'],
      description: 'タンパク質が豊富で、満足感のあるメニューです。',
      cookingTip: 'しっかり加熱調理してください。',
      nutritionInfo: 'タンパク質が豊富です。',
    ),
    MenuSuggestion(
      name: '野菜スープ',
      ingredients: ['にんじん', '玉ねぎ', 'キャベツ', 'だし'],
      isMorningSicknessFriendly: true,
      mealTypes: ['夕食'],
      description: '温かくて、野菜も摂れるメニューです。',
      cookingTip: '野菜は柔らかく煮込むと食べやすくなります。',
      nutritionInfo: 'ビタミンとミネラルが摂れます。',
    ),
    MenuSuggestion(
      name: 'ハンバーグ',
      ingredients: ['ひき肉', '玉ねぎ', 'パン粉', '卵'],
      isMorningSicknessFriendly: false,
      mealTypes: ['夕食'],
      description: 'タンパク質が豊富で、満足感のあるメニューです。',
      cookingTip: 'しっかり加熱調理してください。',
      nutritionInfo: 'タンパク質と鉄分が摂れます。',
    ),
    MenuSuggestion(
      name: 'サバの味噌煮',
      ingredients: ['サバ', '味噌', 'しょうが'],
      isMorningSicknessFriendly: true,
      mealTypes: ['夕食'],
      description: 'DHAが豊富で、妊娠中におすすめのメニューです。',
      cookingTip: 'しっかり加熱調理してください。',
      nutritionInfo: 'DHAとタンパク質が豊富です。',
    ),
    MenuSuggestion(
      name: '肉じゃが',
      ingredients: ['牛肉', 'じゃがいも', 'にんじん', '玉ねぎ'],
      isMorningSicknessFriendly: false,
      mealTypes: ['夕食'],
      description: 'タンパク質と野菜が摂れる、栄養バランスの良いメニューです。',
      cookingTip: '野菜は柔らかく煮込むと食べやすくなります。',
      nutritionInfo: 'タンパク質、炭水化物、ビタミンが摂れます。',
    ),
    MenuSuggestion(
      name: '冷ややっこ',
      ingredients: ['豆腐', 'しょうゆ', 'ねぎ'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食', '昼食', '夕食'],
      description: 'さっぱりしていて、タンパク質も摂れるメニューです。',
      cookingTip: '豆腐は冷たくして食べると、つわり時にも食べやすくなります。',
      nutritionInfo: 'タンパク質とカルシウムが摂れます。',
    ),
    MenuSuggestion(
      name: '茶碗蒸し',
      ingredients: ['卵', 'だし', 'しいたけ', '鶏肉'],
      isMorningSicknessFriendly: true,
      mealTypes: ['夕食'],
      description: '消化が良く、タンパク質も摂れるメニューです。',
      cookingTip: '卵はしっかり加熱調理してください。',
      nutritionInfo: 'タンパク質が豊富です。',
    ),
    MenuSuggestion(
      name: '野菜炒め',
      ingredients: ['キャベツ', 'にんじん', 'もやし', '豚肉'],
      isMorningSicknessFriendly: false,
      mealTypes: ['夕食'],
      description: '野菜とタンパク質が摂れる、栄養バランスの良いメニューです。',
      cookingTip: 'しっかり加熱調理してください。',
      nutritionInfo: 'ビタミンとタンパク質が摂れます。',
    ),
    MenuSuggestion(
      name: 'みそ汁',
      ingredients: ['味噌', 'だし', 'わかめ', '豆腐'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食', '昼食', '夕食'],
      description: '温かくて、消化が良いメニューです。',
      cookingTip: '具材は好みで変更できます。',
      nutritionInfo: 'タンパク質とミネラルが摂れます。',
    ),
    MenuSuggestion(
      name: 'フルーツサラダ',
      ingredients: ['りんご', 'バナナ', 'オレンジ', 'ヨーグルト'],
      isMorningSicknessFriendly: true,
      mealTypes: ['朝食', '昼食'],
      description: 'さっぱりしていて、ビタミンも摂れるメニューです。',
      cookingTip: 'フルーツは好みで変更できます。',
      nutritionInfo: 'ビタミンと食物繊維が摂れます。',
    ),
    MenuSuggestion(
      name: '納豆ごはん',
      ingredients: ['米', '納豆', 'ねぎ'],
      isMorningSicknessFriendly: false,
      mealTypes: ['朝食', '昼食'],
      description: 'タンパク質と食物繊維が摂れるメニューです。',
      cookingTip: '納豆は混ぜてから食べると、より美味しくなります。',
      nutritionInfo: 'タンパク質と食物繊維が豊富です。',
    ),
    MenuSuggestion(
      name: 'お好み焼き',
      ingredients: ['キャベツ', '小麦粉', '卵', '豚肉'],
      isMorningSicknessFriendly: false,
      mealTypes: ['昼食', '夕食'],
      description: '野菜とタンパク質が摂れる、満足感のあるメニューです。',
      cookingTip: 'しっかり加熱調理してください。',
      nutritionInfo: '炭水化物、タンパク質、ビタミンが摂れます。',
    ),
  ];

  // フィルタリングしてメニューを取得
  static List<MenuSuggestion> getSuggestions({
    List<String>? preferredIngredients,
    bool? morningSickness,
    String? mealType,
  }) {
    var results = List<MenuSuggestion>.from(_menus);

    // つわり対応でフィルタリング
    if (morningSickness != null) {
      results = results.where((menu) {
        return menu.isMorningSicknessFriendly == morningSickness;
      }).toList();
    }

    // 食事タイプでフィルタリング
    if (mealType != null && mealType.isNotEmpty) {
      results = results.where((menu) {
        return menu.mealTypes.contains(mealType);
      }).toList();
    }

    // 希望の食材でフィルタリング
    if (preferredIngredients != null && preferredIngredients.isNotEmpty) {
      results = results.where((menu) {
        return preferredIngredients.any((ingredient) {
          return menu.ingredients.any((menuIngredient) {
            return menuIngredient.contains(ingredient) ||
                ingredient.contains(menuIngredient);
          });
        });
      }).toList();
    }

    return results;
  }

  // すべてのメニューを取得
  static List<MenuSuggestion> getAllMenus() {
    return List<MenuSuggestion>.from(_menus);
  }
}


