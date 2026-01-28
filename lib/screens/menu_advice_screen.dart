import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/menu_suggestion.dart';

class MenuAdviceScreen extends StatefulWidget {
  const MenuAdviceScreen({super.key});

  @override
  State<MenuAdviceScreen> createState() => _MenuAdviceScreenState();
}

class _MenuAdviceScreenState extends State<MenuAdviceScreen> with SingleTickerProviderStateMixin {
  final _ingredientController = TextEditingController();
  List<String> _selectedIngredients = [];
  bool? _hasMorningSickness;
  String? _selectedMealType;
  List<MenuSuggestion> _suggestions = [];
  late AnimationController _penguinAnimationController;

  final List<String> _commonIngredients = [
    '米',
    'パン',
    'うどん',
    '卵',
    '鶏肉',
    '牛肉',
    '豚肉',
    '魚',
    '豆腐',
    '野菜',
    '納豆',
    'ヨーグルト',
  ];

  final List<String> _mealTypes = [
    '朝食',
    '昼食',
    '夕食',
  ];

  @override
  void initState() {
    super.initState();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400), // 0.4秒で1サイクル（2枚の画像を切り替え）
      vsync: this,
    );
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _penguinAnimationController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _ingredientController.dispose();
    _penguinAnimationController.dispose();
    super.dispose();
  }

  void _searchMenus() {
    setState(() {
      _suggestions = MenuSuggestionDatabase.getSuggestions(
        preferredIngredients: _selectedIngredients.isEmpty ? null : _selectedIngredients,
        morningSickness: _hasMorningSickness,
        mealType: _selectedMealType,
      );
    });
  }

  void _addIngredient(String ingredient) {
    if (!_selectedIngredients.contains(ingredient)) {
      setState(() {
        _selectedIngredients.add(ingredient);
      });
    }
  }

  void _removeIngredient(String ingredient) {
    setState(() {
      _selectedIngredients.remove(ingredient);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('献立アドバイス'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // リクエスト入力セクション
            Card(
              color: Colors.pink.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'リクエストを入力',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 希望の食材
                    const Text(
                      '希望の食材',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _commonIngredients.map((ingredient) {
                        final isSelected = _selectedIngredients.contains(ingredient);
                        return FilterChip(
                          label: Text(ingredient),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              _addIngredient(ingredient);
                            } else {
                              _removeIngredient(ingredient);
                            }
                          },
                          selectedColor: Colors.pink.shade200,
                          checkmarkColor: Colors.pink.shade700,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _ingredientController,
                            decoration: const InputDecoration(
                              hintText: 'その他の食材を入力',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: (value) {
                              if (value.trim().isNotEmpty) {
                                _addIngredient(value.trim());
                                _ingredientController.clear();
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.add),
                          onPressed: () {
                            if (_ingredientController.text.trim().isNotEmpty) {
                              _addIngredient(_ingredientController.text.trim());
                              _ingredientController.clear();
                            }
                          },
                        ),
                      ],
                    ),
                    if (_selectedIngredients.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: _selectedIngredients.map((ingredient) {
                          return Chip(
                            label: Text(ingredient),
                            onDeleted: () => _removeIngredient(ingredient),
                            deleteIcon: const Icon(Icons.close, size: 16),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // つわりの有無
                    const Text(
                      'つわりの症状',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('あり'),
                            selected: _hasMorningSickness == true,
                            onSelected: (selected) {
                              setState(() {
                                _hasMorningSickness = selected ? true : null;
                              });
                            },
                            selectedColor: Colors.pink.shade200,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('なし'),
                            selected: _hasMorningSickness == false,
                            onSelected: (selected) {
                              setState(() {
                                _hasMorningSickness = selected ? false : null;
                              });
                            },
                            selectedColor: Colors.pink.shade200,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 食事タイプ
                    const Text(
                      '食事タイプ',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _mealTypes.map((mealType) {
                        final isSelected = _selectedMealType == mealType;
                        return FilterChip(
                          label: Text(mealType),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedMealType = selected ? mealType : null;
                            });
                          },
                          selectedColor: Colors.pink.shade200,
                          checkmarkColor: Colors.pink.shade700,
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // 検索ボタン
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _searchMenus,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('おすすめメニューを検索'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // レシピサイトへのリンクセクション（常に表示）
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.link, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        const Text(
                          'レシピサイトで詳しく調べる',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'メニュー名を入力して、レシピサイトで詳しい作り方を調べることができます。',
                      style: TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openRecipeSiteWithInput('cookpad'),
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('クックパッド'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.orange.shade700,
                              side: BorderSide(color: Colors.orange.shade700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _openRecipeSiteWithInput('delish'),
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('DELISH KITCHEN'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red.shade700,
                              side: BorderSide(color: Colors.red.shade700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 検索結果
            if (_suggestions.isNotEmpty) ...[
              Text(
                'おすすめメニュー（${_suggestions.length}件）',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ..._suggestions.map((menu) => _buildMenuCard(menu)),
            ] else if (_suggestions.isEmpty && _hasMorningSickness != null || _selectedMealType != null || _selectedIngredients.isNotEmpty) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.search_off,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        '条件に合うメニューが見つかりませんでした',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '条件を変更して再度検索してください',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
          // ペンギンの羽ばたきアニメーション
          Positioned(
            top: 100,
            right: 20,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _penguinAnimationController,
                builder: (context, child) {
                  // フレームに応じて画像を切り替え（0=penguin_left1.png, 1=penguin_left2.png）
                  // AnimationControllerの値が0.5未満なら0、0.5以上なら1
                  try {
                    final controllerValue = _penguinAnimationController.value;
                    final frame = controllerValue < 0.5 ? 0 : 1;
                    final imagePath = frame == 0 
                        ? 'assets/images/penguin_left1.png'
                        : 'assets/images/penguin_left2.png';
                    
                    return Image.asset(
                      imagePath,
                      width: 80,
                      height: 80,
                    );
                  } catch (e) {
                    // 初期化エラーが発生した場合は最初の画像を表示
                    return Image.asset(
                      'assets/images/penguin_left1.png',
                      width: 80,
                      height: 80,
                    );
                  }
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuCard(MenuSuggestion menu) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(
          menu.isMorningSicknessFriendly ? Icons.favorite : Icons.restaurant,
          color: menu.isMorningSicknessFriendly ? Colors.pink : Colors.grey,
        ),
        title: Text(
          menu.name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: menu.mealTypes.map((type) {
                return Chip(
                  label: Text(
                    type,
                    style: const TextStyle(fontSize: 11),
                  ),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
            if (menu.isMorningSicknessFriendly) ...[
              const SizedBox(height: 4),
              Text(
                'つわり対応',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.pink.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu.description,
                  style: const TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 12),
                const Text(
                  '主な食材',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: menu.ingredients.map((ingredient) {
                    return Chip(
                      label: Text(
                        ingredient,
                        style: const TextStyle(fontSize: 11),
                      ),
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    );
                  }).toList(),
                ),
                if (menu.cookingTip != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '作り方のヒント',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    menu.cookingTip!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
                if (menu.nutritionInfo != null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    '栄養情報',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    menu.nutritionInfo!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ],
                const SizedBox(height: 16),
                // レシピサイトへのリンク
                const Text(
                  'レシピサイトで詳しく見る',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _openRecipeSite('cookpad', menu.name),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('クックパッド'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange.shade700,
                        side: BorderSide(color: Colors.orange.shade700),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openRecipeSite('delish', menu.name),
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('DELISH KITCHEN'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(color: Colors.red.shade700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openRecipeSite(String site, String menuName) async {
    try {
      String url;
      
      // URLエンコード
      final encodedMenuName = Uri.encodeComponent(menuName);
      
      switch (site) {
        case 'cookpad':
          // クックパッドの検索URL
          url = 'https://cookpad.com/search/$encodedMenuName';
          break;
        case 'delish':
          // DELISH KITCHENの検索URL
          url = 'https://delishkitchen.tv/search?q=$encodedMenuName';
          break;
        default:
          return;
      }

      final uri = Uri.parse(url);
      
      // canLaunchUrlのチェックをスキップして、直接launchUrlを試す
      try {
        // プラットフォームデフォルトで開く（シミュレーターでも動作する）
        final launched = await launchUrl(
          uri,
          mode: LaunchMode.platformDefault,
        );
        
        if (!launched && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('URLを開けませんでした。もう一度お試しください。'),
              duration: Duration(seconds: 5),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('エラー: $e\n\nURL: $url'),
              duration: const Duration(seconds: 10),
              action: SnackBarAction(
                label: '閉じる',
                onPressed: () {},
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('予期しないエラー: $e'),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: '閉じる',
              onPressed: () {},
            ),
          ),
        );
      }
    }
  }

  Future<void> _openRecipeSiteWithInput(String site) async {
    // 選択された食材を初期値として設定
    final initialValue = _selectedIngredients.isNotEmpty
        ? _selectedIngredients.join(' ')
        : '';
    final controller = TextEditingController(text: initialValue);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(site == 'cookpad' ? 'クックパッドで検索' : 'DELISH KITCHENで検索'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'メニュー名を入力',
            hintText: '例：親子丼、ハンバーグ',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              Navigator.pop(context);
              _openRecipeSite(site, value.trim());
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context);
                _openRecipeSite(site, controller.text.trim());
              }
            },
            child: const Text('検索'),
          ),
        ],
      ),
    );
  }
}

