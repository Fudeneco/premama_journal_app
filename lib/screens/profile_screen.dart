import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/user_profile.dart';
import '../main.dart';
import '../services/premium_service.dart';
import 'reminder_settings_screen.dart';
import 'backup_settings_screen.dart';
import 'premium_screen.dart';
import 'help_screen.dart';

// 小数点を含む数値入力用のフォーマッター
class DecimalTextInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    
    // 空文字列は許可
    if (text.isEmpty) {
      return newValue;
    }
    
    // 数値と小数点のみを許可（小数点は1つのみ）
    final regex = RegExp(r'^\d*\.?\d*$');
    if (regex.hasMatch(text)) {
      // 小数点が複数ある場合は、最初の小数点のみを許可
      final dotCount = '.'.allMatches(text).length;
      if (dotCount <= 1) {
        return newValue;
      }
    }
    
    // 無効な入力の場合は古い値を返す
    return oldValue;
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> with SingleTickerProviderStateMixin {
  final _ageController = TextEditingController();
  final _pregnancyWeekController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _goalsController = TextEditingController();
  final _currentWeightController = TextEditingController();
  final _targetWeightController = TextEditingController();
  DateTime? _dueDate;
  DateTime? _birthday;
  late AnimationController _penguinAnimationController;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    
    // ペンギンの羽ばたきアニメーションを初期化
    _penguinAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800), // 0.8秒で1サイクル（2枚の画像を切り替え、速度を半分に）
      vsync: this,
    );
    
    // アニメーションを繰り返し実行（ウィジェットツリーが構築された後に開始）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _penguinAnimationController.repeat(reverse: true);
        // プロフィール情報を再読み込み（createdDateが設定される可能性があるため）
        setState(() {
          _loadProfile();
        });
      }
    });
  }

  void _loadProfile() {
    final profile = AppData().userProfile;
    if (profile != null) {
      _ageController.text = profile.age?.toString() ?? '';
      _pregnancyWeekController.text = profile.pregnancyWeek?.toString() ?? '';
      _allergiesController.text = profile.allergies ?? '';
      _goalsController.text = profile.goals ?? '';
      _currentWeightController.text = profile.currentWeight?.toString() ?? '';
      _targetWeightController.text = profile.targetWeight?.toString() ?? '';
      _dueDate = profile.dueDate;
      _birthday = profile.birthday;
    }
  }

  @override
  void dispose() {
    _ageController.dispose();
    _pregnancyWeekController.dispose();
    _allergiesController.dispose();
    _goalsController.dispose();
    _currentWeightController.dispose();
    _targetWeightController.dispose();
    _penguinAnimationController.dispose();
    super.dispose();
  }

  Future<void> _selectDueDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 180)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _dueDate = picked;
        // 出産予定日が変更されたら週数を再計算
        final now = DateTime.now();
        final daysDiff = picked.difference(now).inDays;
        final weeksRemaining = daysDiff / 7;
        final currentWeek = (40 - weeksRemaining).ceil();
        if (currentWeek >= 0 && currentWeek <= 40) {
          _pregnancyWeekController.text = currentWeek.toString();
        }
      });
    }
  }

  Future<void> _selectBirthday() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime.now().subtract(const Duration(days: 365 * 30)),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _birthday = picked;
        // 誕生日から年齢を自動計算
        final now = DateTime.now();
        int age = now.year - picked.year;
        if (now.month < picked.month ||
            (now.month == picked.month && now.day < picked.day)) {
          age--;
        }
        _ageController.text = age.toString();
      });
    }
  }

  // 年齢選択ダイアログを表示
  Future<void> _showAgePicker() async {
    final currentValue = _ageController.text.isNotEmpty
        ? int.tryParse(_ageController.text) ?? 25
        : 25;
    
    final selectedAge = currentValue.clamp(15, 50);
    
    final result = await showDialog<int>(
      context: context,
      builder: (context) => _IntegerPickerDialog(
        title: '年齢を選択',
        minValue: 15,
        maxValue: 50,
        initialValue: selectedAge,
      ),
    );
    
    if (result != null) {
      _ageController.text = result.toString();
      _saveProfile();
    }
  }

  // 現在の体重選択ダイアログを表示
  Future<void> _showCurrentWeightPicker() async {
    final currentValue = _currentWeightController.text.isNotEmpty
        ? double.tryParse(_currentWeightController.text) ?? 60.0
        : 60.0;
    
    final integerPart = currentValue.floor();
    final decimalPart = ((currentValue - integerPart) * 10).round();
    
    int selectedInteger = integerPart.clamp(30, 150);
    int selectedDecimal = decimalPart.clamp(0, 9);
    
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _NumberPickerDialog(
        title: '現在の体重を選択',
        unit: 'kg',
        minInteger: 30,
        maxInteger: 150,
        initialInteger: selectedInteger,
        initialDecimal: selectedDecimal,
      ),
    );
    
    if (result != null) {
      final value = result['integer']! + result['decimal']! / 10.0;
      _currentWeightController.text = value.toStringAsFixed(1);
      setState(() {}); // 理想の出産時の体重を再計算
      _saveProfile();
    }
  }

  // 妊娠週数選択ダイアログを表示
  Future<void> _showPregnancyWeekPicker() async {
    final currentValue = _pregnancyWeekController.text.isNotEmpty
        ? int.tryParse(_pregnancyWeekController.text) ?? 0
        : 0;
    
    final selectedWeek = currentValue.clamp(0, 40);
    
    final result = await showDialog<int>(
      context: context,
      builder: (context) => _IntegerPickerDialog(
        title: '妊娠週数を選択',
        minValue: 0,
        maxValue: 40,
        initialValue: selectedWeek,
      ),
    );
    
    if (result != null) {
      _pregnancyWeekController.text = result.toString();
      setState(() {}); // 理想の出産時の体重を再計算
      _saveProfile();
    }
  }

  // 目標体重選択ダイアログを表示
  Future<void> _showTargetWeightPicker() async {
    final currentValue = _targetWeightController.text.isNotEmpty
        ? double.tryParse(_targetWeightController.text) ?? 65.0
        : 65.0;
    
    final integerPart = currentValue.floor();
    final decimalPart = ((currentValue - integerPart) * 10).round();
    
    int selectedInteger = integerPart.clamp(30, 150);
    int selectedDecimal = decimalPart.clamp(0, 9);
    
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => _NumberPickerDialog(
        title: '目標体重を選択',
        unit: 'kg',
        minInteger: 30,
        maxInteger: 150,
        initialInteger: selectedInteger,
        initialDecimal: selectedDecimal,
      ),
    );
    
    if (result != null) {
      final value = result['integer']! + result['decimal']! / 10.0;
      _targetWeightController.text = value.toStringAsFixed(1);
      _saveProfile();
    }
  }

  Future<void> _saveProfile() async {
    // 出産予定日から自動計算した週数を取得
    int? calculatedWeek;
    if (_dueDate != null) {
      final now = DateTime.now();
      final daysDiff = _dueDate!.difference(now).inDays;
      final weeksRemaining = daysDiff / 7;
      final currentWeek = (40 - weeksRemaining).ceil();
      if (currentWeek >= 0 && currentWeek <= 40) {
        calculatedWeek = currentWeek;
      }
    }

    final profile = UserProfile(
      age: _ageController.text.isNotEmpty
          ? int.tryParse(_ageController.text)
          : null,
      pregnancyWeek: calculatedWeek ?? (_pregnancyWeekController.text.isNotEmpty
          ? int.tryParse(_pregnancyWeekController.text)
          : null),
      dueDate: _dueDate,
      birthday: _birthday,
      allergies: _allergiesController.text.trim().isEmpty
          ? null
          : _allergiesController.text.trim(),
      goals: _goalsController.text.trim().isEmpty
          ? null
          : _goalsController.text.trim(),
      currentWeight: _currentWeightController.text.isNotEmpty
          ? double.tryParse(_currentWeightController.text)
          : null,
      targetWeight: _targetWeightController.text.isNotEmpty
          ? double.tryParse(_targetWeightController.text)
          : null,
    );

    await AppData().saveUserProfile(profile);
    
    // 週数が自動計算された場合は表示を更新
    if (calculatedWeek != null) {
      setState(() {
        _pregnancyWeekController.text = calculatedWeek.toString();
      });
    }
    
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('プロフィールを保存しました')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('プロフィール'),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '基本情報',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // プロフィール作成日
            Builder(
              builder: (context) {
                final profile = AppData().userProfile;
                final createdDate = profile?.createdDate;
                
                if (createdDate != null) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Text(
                      'プロフィール作成日: ${DateFormat('yyyy年MM月dd日').format(createdDate)}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            const SizedBox(height: 16),
            
            // 誕生日
            ListTile(
              title: const Text('誕生日'),
              subtitle: Text(
                _birthday != null
                    ? DateFormat('yyyy年MM月dd日').format(_birthday!)
                    : '日付を選択',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectBirthday,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            
            // 年齢
            InkWell(
              onTap: _showAgePicker,
              child: TextField(
                controller: _ageController,
                decoration: const InputDecoration(
                  labelText: '年齢',
                  hintText: 'タップして選択',
                  border: OutlineInputBorder(),
                ),
                readOnly: true,
                enabled: true,
                onTap: _showAgePicker,
              ),
            ),
            const SizedBox(height: 16),
            
            // 出産予定日
            ListTile(
              title: const Text('出産予定日'),
              subtitle: Text(
                _dueDate != null
                    ? DateFormat('yyyy年MM月dd日').format(_dueDate!)
                    : '日付を選択',
              ),
              trailing: const Icon(Icons.calendar_today),
              onTap: _selectDueDate,
              shape: RoundedRectangleBorder(
                side: BorderSide(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            
            // 妊娠週数
            InkWell(
              onTap: _showPregnancyWeekPicker,
              child: TextField(
                controller: _pregnancyWeekController,
                decoration: const InputDecoration(
                  labelText: '妊娠週数',
                  hintText: 'タップして選択',
                  border: OutlineInputBorder(),
                ),
                readOnly: true,
                enabled: true,
                onTap: _showPregnancyWeekPicker,
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              '体重管理',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // 現在の体重
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _showCurrentWeightPicker,
                    child: TextField(
                      controller: _currentWeightController,
                      decoration: const InputDecoration(
                        labelText: '現在の体重（kg）',
                        hintText: 'タップして選択',
                        border: OutlineInputBorder(),
                      ),
                      readOnly: true,
                      enabled: true,
                      onTap: _showCurrentWeightPicker,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Builder(
                  builder: (context) {
                    final profile = AppData().userProfile;
                    final createdDate = profile?.createdDate;
                    
                    if (createdDate != null) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '作成日',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              DateFormat('MM/dd').format(createdDate),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // 理想の出産時の体重を自動計算して表示
            Builder(
              builder: (context) {
                final currentWeight = _currentWeightController.text.isNotEmpty
                    ? double.tryParse(_currentWeightController.text)
                    : null;
                
                if (currentWeight == null || currentWeight <= 0) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, size: 18, color: Colors.grey.shade600),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '現在の体重を入力すると、理想の出産時の体重が表示されます',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
                
                // 妊娠週数を取得
                final profile = AppData().userProfile;
                final pregnancyWeek = profile?.getCurrentPregnancyWeek() ?? 
                    (_pregnancyWeekController.text.isNotEmpty
                        ? int.tryParse(_pregnancyWeekController.text)
                        : null) ?? 0;
                
                // 出産時（40週）までの理想的な体重増加量を計算
                // 初期（0-12週）：1-2kg（平均1.5kg）
                // 中期（13-27週）：4-5kg（平均4.5kg）
                // 後期（28-40週）：7-12kg（週数に応じて線形に増加）
                // 出産時（40週）の理想的な増加量は12kg
                
                // 現在の週数に応じて、すでに増加した理想的な体重増加量を計算
                double idealIncreaseSoFar = 0;
                String stage = '';
                
                if (pregnancyWeek <= 12) {
                  // 初期：1-2kg（平均1.5kg）
                  // 週数に応じて線形に増加（0週で0kg、12週で1.5kg）
                  idealIncreaseSoFar = (pregnancyWeek / 12.0) * 1.5;
                  stage = '初期';
                } else if (pregnancyWeek <= 27) {
                  // 中期：4-5kg（平均4.5kg）
                  // 初期の1.5kg + 中期の増加量（12週で0kg、27週で4.5kg）
                  idealIncreaseSoFar = 1.5 + ((pregnancyWeek - 12) / 15.0) * 4.5;
                  stage = '中期';
                } else {
                  // 後期：7-12kg（週数に応じて線形に増加）
                  // 初期1.5kg + 中期4.5kg = 6kg + 後期の増加量（28週で1kg、40週で6kg）
                  idealIncreaseSoFar = 6.0 + ((pregnancyWeek - 28) / 12.0) * 6.0;
                  if (idealIncreaseSoFar > 12.0) idealIncreaseSoFar = 12.0;
                  stage = '後期';
                }
                
                // 出産時（40週）までの残りの理想的な増加量
                final idealIncreaseRemaining = 12.0 - idealIncreaseSoFar;
                
                // 出産時（40週）の理想的な体重 = 現在の体重 + 残りの理想的な増加量
                final idealTargetWeight = currentWeight + idealIncreaseRemaining;
                
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.favorite, size: 18, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Text(
                            '理想の出産時の体重',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '現在の体重: ${currentWeight.toStringAsFixed(1)} kg',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '理想の出産時の体重: ${idealTargetWeight.toStringAsFixed(1)} kg',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '（出産時までの推奨増加量: +${idealIncreaseRemaining.toStringAsFixed(1)} kg・現在${pregnancyWeek}週・${stage}）',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () {
                          _targetWeightController.text = idealTargetWeight.toStringAsFixed(1);
                          setState(() {});
                        },
                        icon: const Icon(Icons.check, size: 16),
                        label: const Text('この値を目標体重に設定'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue.shade700,
                          side: BorderSide(color: Colors.blue.shade300),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            
            // 目標体重
            InkWell(
              onTap: _showTargetWeightPicker,
              child: TextField(
                controller: _targetWeightController,
                decoration: const InputDecoration(
                  labelText: '目標体重（kg）',
                  hintText: 'タップして選択',
                  border: OutlineInputBorder(),
                ),
                readOnly: true,
                enabled: true,
                onTap: _showTargetWeightPicker,
              ),
            ),
            const SizedBox(height: 24),
            
            const Text(
              'その他',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // リマインダー設定（プレミアム版のみ）
            Builder(
              builder: (context) {
                final premiumService = PremiumService();
                final isPremium = premiumService.isPremium;
                
                return Card(
                  elevation: 2,
                  child: Opacity(
                    opacity: isPremium ? 1.0 : 0.6,
                    child: ListTile(
                      leading: const Icon(Icons.notifications_active, color: Color(0xFFFC4A7F)),
                      title: Row(
                        children: [
                          const Text('リマインダー設定'),
                          if (!isPremium) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.lock, size: 16, color: Colors.grey),
                          ],
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: isPremium
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const ReminderSettingsScreen(),
                                ),
                              );
                            }
                          : () {
                              // 無料版の場合はプレミアム画面に誘導
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => PremiumScreen(),
                                ),
                              );
                            },
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            
            // バックアップ設定
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.cloud_upload, color: Color(0xFFFC4A7F)),
                title: const Text('バックアップ設定'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const BackupSettingsScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            
            // ヘルプ・使い方
            Card(
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.help_outline, color: Color(0xFFFC4A7F)),
                title: const Text('ヘルプ・使い方'),
                subtitle: const Text('アプリの使い方とよくある質問'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const HelpScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            
            // アレルギー情報
            TextField(
              controller: _allergiesController,
              decoration: const InputDecoration(
                labelText: 'アレルギー情報（オプション）',
                hintText: '例：卵、乳製品',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            
            // 目標
            TextField(
              controller: _goalsController,
              decoration: const InputDecoration(
                labelText: '目標（オプション）',
                hintText: '例：栄養バランス、体重管理',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 24),
            
            // 保存ボタン
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveProfile,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: const Color(0xFFFC4A7F),
                  foregroundColor: Colors.white,
                ),
                child: const Text('保存'),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // テスト用：プレミアム機能の有効化/無効化
            Builder(
              builder: (context) {
                final premiumService = PremiumService();
                final isPremium = premiumService.isPremium;
                
                return Card(
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'テスト用：プレミアム機能',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isPremium ? '現在：有効' : '現在：無効',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  await premiumService.setPremium(true);
                                  if (context.mounted) {
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('プレミアム機能を有効にしました（テスト用）'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('有効化'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () async {
                                  await premiumService.setPremium(false);
                                  if (context.mounted) {
                                    setState(() {});
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('プレミアム機能を無効にしました（テスト用）'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('無効化'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
          // ペンギンの羽ばたきアニメーション
          Positioned(
            top: 20,
            right: 20,
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _penguinAnimationController,
                builder: (context, child) {
                  // フレームに応じて画像を切り替え（0=penguin_center1.png, 1=penguin_center2.png, 2=penguin_center3.png）
                  // AnimationControllerの値に応じて3枚の画像を切り替え
                  try {
                    final controllerValue = _penguinAnimationController.value;
                    int frame;
                    if (controllerValue < 0.33) {
                      frame = 0; // penguin_center1.png
                    } else if (controllerValue < 0.66) {
                      frame = 1; // penguin_center2.png
                    } else {
                      frame = 2; // penguin_center3.png
                    }
                    
                    final imagePath = frame == 0 
                        ? 'assets/images/penguin_center1.png'
                        : frame == 1
                            ? 'assets/images/penguin_center2.png'
                            : 'assets/images/penguin_center3.png';
                    
                    return Image.asset(
                      imagePath,
                      width: 80,
                      height: 80,
                    );
                  } catch (e) {
                    // 初期化エラーが発生した場合は最初の画像を表示
                    return Image.asset(
                      'assets/images/penguin_center1.png',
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
}

// 整数選択ダイアログ
class _IntegerPickerDialog extends StatefulWidget {
  final String title;
  final int minValue;
  final int maxValue;
  final int initialValue;

  const _IntegerPickerDialog({
    required this.title,
    required this.minValue,
    required this.maxValue,
    required this.initialValue,
  });

  @override
  State<_IntegerPickerDialog> createState() => _IntegerPickerDialogState();
}

class _IntegerPickerDialogState extends State<_IntegerPickerDialog> {
  late FixedExtentScrollController _controller;
  late int _selectedValue;

  @override
  void initState() {
    super.initState();
    _selectedValue = widget.initialValue;
    _controller = FixedExtentScrollController(
      initialItem: widget.initialValue - widget.minValue,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = List.generate(
      widget.maxValue - widget.minValue + 1,
      (index) => widget.minValue + index,
    );

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        height: 200,
        child: CupertinoPicker(
          scrollController: _controller,
          itemExtent: 40,
          onSelectedItemChanged: (index) {
            setState(() {
              _selectedValue = items[index];
            });
          },
          children: items.map((value) {
            return Center(
              child: Text(
                value.toString(),
                style: const TextStyle(fontSize: 24),
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('キャンセル'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, _selectedValue);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFC4A7F),
            foregroundColor: Colors.white,
          ),
          child: const Text('決定'),
        ),
      ],
    );
  }
}

// 数値選択ダイアログ
class _NumberPickerDialog extends StatefulWidget {
  final String title;
  final String unit;
  final int minInteger;
  final int maxInteger;
  final int initialInteger;
  final int initialDecimal;

  const _NumberPickerDialog({
    required this.title,
    required this.unit,
    required this.minInteger,
    required this.maxInteger,
    required this.initialInteger,
    required this.initialDecimal,
  });

  @override
  State<_NumberPickerDialog> createState() => _NumberPickerDialogState();
}

class _NumberPickerDialogState extends State<_NumberPickerDialog> {
  late FixedExtentScrollController _integerController;
  late FixedExtentScrollController _decimalController;
  late int _selectedInteger;
  late int _selectedDecimal;

  @override
  void initState() {
    super.initState();
    _selectedInteger = widget.initialInteger;
    _selectedDecimal = widget.initialDecimal;
    _integerController = FixedExtentScrollController(
      initialItem: widget.initialInteger - widget.minInteger,
    );
    _decimalController = FixedExtentScrollController(
      initialItem: widget.initialDecimal,
    );
  }

  @override
  void dispose() {
    _integerController.dispose();
    _decimalController.dispose();
    super.dispose();
  }  @override
  Widget build(BuildContext context) {
    final integerItems = List.generate(
      widget.maxInteger - widget.minInteger + 1,
      (index) => widget.minInteger + index,
    );
    final decimalItems = List.generate(10, (index) => index);    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        height: 200,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 整数部分のピッカー
            Expanded(
              child: CupertinoPicker(
                scrollController: _integerController,
                itemExtent: 40,
                onSelectedItemChanged: (index) {
                  setState(() {
                    _selectedInteger = integerItems[index];
                  });
                },
                children: integerItems.map((value) {
                  return Center(
                    child: Text(
                      value.toString(),
                      style: const TextStyle(fontSize: 24),
                    ),
                  );
                }).toList(),
              ),
            ),
            // 小数点
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '.',
                style: TextStyle(fontSize: 24),
              ),
            ),
            // 小数点部分のピッカー
            Expanded(
              child: CupertinoPicker(
                scrollController: _decimalController,
                itemExtent: 40,
                onSelectedItemChanged: (index) {
                  setState(() {
                    _selectedDecimal = decimalItems[index];
                  });
                },
                children: decimalItems.map((value) {
                  return Center(
                    child: Text(
                      value.toString(),
                      style: const TextStyle(fontSize: 24),
                    ),
                  );
                }).toList(),
              ),
            ),
            // 単位
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                widget.unit,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('キャンセル'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'integer': _selectedInteger,
              'decimal': _selectedDecimal,
            });
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFC4A7F),
            foregroundColor: Colors.white,
          ),
          child: const Text('決定'),
        ),
      ],
    );
  }
}