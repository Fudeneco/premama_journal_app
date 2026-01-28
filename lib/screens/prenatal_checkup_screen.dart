import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/prenatal_checkup.dart';
import '../main.dart';
import '../services/notification_service.dart';
import '../services/premium_service.dart';
import 'premium_screen.dart';

class PrenatalCheckupScreen extends StatefulWidget {
  final PrenatalCheckup? checkup;
  final DateTime? initialDate;

  const PrenatalCheckupScreen({
    super.key,
    this.checkup,
    this.initialDate,
  });

  @override
  State<PrenatalCheckupScreen> createState() => _PrenatalCheckupScreenState();
}

class _PrenatalCheckupScreenState extends State<PrenatalCheckupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _memoController = TextEditingController();
  final _locationController = TextEditingController();
  
  DateTime _selectedDate = DateTime.now();
  TimeOfDay? _selectedTime;
  bool _reminderEnabled = true;
  int _reminderMinutesBefore = 60;
  
  // 健診内容の選択肢
  static const List<String> _checkupTypes = [
    '定期検診',
    'エコー検査',
    'その他',
  ];
  
  String? _selectedCheckupType;
  bool _showCustomInput = false;
  
  final AppData _appData = AppData();
  final NotificationService _notificationService = NotificationService();

  @override
  void initState() {
    super.initState();
    if (widget.checkup != null) {
      final title = widget.checkup!.title;
      // 既存の健診内容が選択肢に含まれているか確認
      if (_checkupTypes.contains(title)) {
        _selectedCheckupType = title;
        _showCustomInput = false;
      } else {
        _selectedCheckupType = 'その他';
        _showCustomInput = true;
        _titleController.text = title;
      }
      _memoController.text = widget.checkup!.memo ?? '';
      _locationController.text = widget.checkup!.location ?? '';
      _selectedDate = widget.checkup!.date;
      _selectedTime = widget.checkup!.time;
      _reminderEnabled = widget.checkup!.reminderEnabled;
      _reminderMinutesBefore = widget.checkup!.reminderMinutesBefore;
    } else if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _memoController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFFFC4A7F),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _saveCheckup() async {
    if (!_formKey.currentState!.validate()) return;
    
    // 健診内容を取得
    String title;
    if (_selectedCheckupType == 'その他' && _showCustomInput) {
      title = _titleController.text.trim();
      if (title.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('健診内容を入力してください')),
        );
        return;
      }
    } else if (_selectedCheckupType != null) {
      title = _selectedCheckupType!;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('健診内容を選択してください')),
      );
      return;
    }

    final checkup = PrenatalCheckup(
      id: widget.checkup?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      date: _selectedDate,
      time: _selectedTime,
      title: title,
      memo: _memoController.text.trim().isEmpty ? null : _memoController.text.trim(),
      location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
      reminderEnabled: PremiumService().isPremium ? _reminderEnabled : false, // プレミアム版のみ有効
      reminderMinutesBefore: _reminderMinutesBefore,
    );

    try {
      if (widget.checkup == null) {
        await _appData.addPrenatalCheckup(checkup);
      } else {
        // 更新時は既存のリマインダーをキャンセル
        await _notificationService.cancelPrenatalCheckupReminder(checkup.id);
        await _appData.updatePrenatalCheckup(checkup);
      }

      // リマインダーをスケジュール（プレミアム版のみ）
      if (PremiumService().isPremium && _reminderEnabled && _selectedTime != null) {
        await _scheduleReminder(checkup);
      } else {
        // リマインダーが無効な場合はキャンセル
        await _notificationService.cancelPrenatalCheckupReminder(checkup.id);
      }

      if (mounted) {
        Navigator.pop(context, true); // trueを返して、カレンダー画面を更新
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.checkup == null ? '健診予定を追加しました' : '健診予定を更新しました'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('保存中にエラーが発生しました: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _scheduleReminder(PrenatalCheckup checkup) async {
    try {
      // 通知サービスを初期化
      await _notificationService.initialize();
      
      // 統一されたメソッドを使用
      await _notificationService.schedulePrenatalCheckupReminder(checkup);
    } catch (e) {
      // エラーが発生した場合はユーザーに通知（オプション）
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('リマインダーの設定中にエラーが発生しました: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _deleteCheckup() async {
    if (widget.checkup == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('削除確認'),
        content: const Text('この健診予定を削除しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('削除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // リマインダーをキャンセル
        await _notificationService.cancelPrenatalCheckupReminder(widget.checkup!.id);
        
        // データベースから削除
        await _appData.deletePrenatalCheckup(widget.checkup!.id);
        
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('健診予定を削除しました')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('削除中にエラーが発生しました: $e'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.checkup == null ? '健診予定を追加' : '健診予定を編集'),
        actions: widget.checkup != null
            ? [
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: _deleteCheckup,
                  color: Colors.red,
                ),
              ]
            : null,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 健診内容（選択式）
              const Text(
                '健診内容 *',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedCheckupType,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: '健診内容を選択',
                ),
                items: _checkupTypes.map((type) {
                  return DropdownMenuItem<String>(
                    value: type,
                    child: Text(type),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCheckupType = value;
                    _showCustomInput = value == 'その他';
                    if (!_showCustomInput) {
                      _titleController.clear();
                    }
                  });
                },
                validator: (value) {
                  if (value == null) {
                    return '健診内容を選択してください';
                  }
                  return null;
                },
              ),
              // その他を選択した場合のカスタム入力
              if (_showCustomInput) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: '健診内容を入力 *',
                    hintText: '例：NIPT検査、羊水検査',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return '健診内容を入力してください';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 16),

              // 日付
              ListTile(
                title: const Text('日付 *'),
                subtitle: Text(DateFormat('yyyy年MM月dd日').format(_selectedDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _selectDate,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),

              // 時刻
              ListTile(
                title: const Text('時刻（オプション）'),
                subtitle: Text(
                  _selectedTime != null
                      ? '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}'
                      : '時刻を選択',
                ),
                trailing: const Icon(Icons.access_time),
                onTap: _selectTime,
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),

              // 場所
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: '場所（オプション）',
                  hintText: '例：〇〇病院、〇〇クリニック',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // メモ
              TextFormField(
                controller: _memoController,
                decoration: const InputDecoration(
                  labelText: 'メモ（オプション）',
                  hintText: '質問事項や持ち物など',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              // リマインダー設定（プレミアム版のみ）
              Builder(
                builder: (context) {
                  final premiumService = PremiumService();
                  final isPremium = premiumService.isPremium;
                  
                  return Card(
                    color: Colors.blue.shade50,
                    child: Opacity(
                      opacity: isPremium ? 1.0 : 0.6,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.notifications_active, color: Color(0xFFFC4A7F)),
                                const SizedBox(width: 8),
                                const Text(
                                  'リマインダー',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (!isPremium) ...[
                                  const SizedBox(width: 8),
                                  const Icon(Icons.lock, size: 16, color: Colors.grey),
                                ],
                                const Spacer(),
                                Switch(
                                  value: isPremium ? _reminderEnabled : false,
                                  onChanged: isPremium
                                      ? (value) {
                                          setState(() {
                                            _reminderEnabled = value;
                                          });
                                        }
                                      : (value) {
                                          // 無料版の場合はプレミアム画面に誘導
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => PremiumScreen(),
                                            ),
                                          );
                                        },
                                  activeColor: const Color(0xFFFC4A7F),
                                ),
                              ],
                            ),
                            if (!isPremium) ...[
                              const SizedBox(height: 8),
                              Text(
                                'プレミアム版の機能です',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                            if (isPremium && _reminderEnabled && _selectedTime != null) ...[
                              const SizedBox(height: 16),
                              const Text('通知タイミング'),
                              const SizedBox(height: 8),
                              SegmentedButton<int>(
                                segments: const [
                                  ButtonSegment(value: 30, label: Text('30分前')),
                                  ButtonSegment(value: 60, label: Text('1時間前')),
                                  ButtonSegment(value: 120, label: Text('2時間前')),
                                ],
                                selected: {_reminderMinutesBefore},
                                onSelectionChanged: (Set<int> newSelection) {
                                  setState(() {
                                    _reminderMinutesBefore = newSelection.first;
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // 保存ボタン
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveCheckup,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFFFC4A7F),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

