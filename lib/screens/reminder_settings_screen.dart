import 'package:flutter/material.dart';
import '../services/notification_service.dart';

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  final NotificationService _notificationService = NotificationService();
  
  Map<String, bool> _reminderSettings = {};
  Map<String, Map<String, int>> _reminderTimes = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    
    final settings = await _notificationService.getReminderSettings();
    final times = await _notificationService.getReminderTimes();
    
    setState(() {
      _reminderSettings = settings;
      _reminderTimes = times;
      _isLoading = false;
    });
  }

  Future<void> _updateReminderSetting(String key, bool value) async {
    setState(() {
      _reminderSettings[key] = value;
    });
    await _notificationService.saveReminderSettings(_reminderSettings);
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(value ? 'リマインダーを有効にしました' : 'リマインダーを無効にしました'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _selectTime(String key, String mealName) async {
    final currentTimeData = _reminderTimes[key] ?? {'hour': 8, 'minute': 0};
    final currentTime = TimeOfDay(
      hour: currentTimeData['hour'] ?? 8,
      minute: currentTimeData['minute'] ?? 0,
    );

    final selectedTime = await showTimePicker(
      context: context,
      initialTime: currentTime,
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

    if (selectedTime != null) {
      setState(() {
        _reminderTimes[key] = {
          'hour': selectedTime.hour,
          'minute': selectedTime.minute,
        };
      });
      await _notificationService.saveReminderTimes(_reminderTimes);
      
      if (mounted) {
        final hourStr = selectedTime.hour.toString().padLeft(2, '0');
        final minuteStr = selectedTime.minute.toString().padLeft(2, '0');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$mealNameのリマインダー時刻を${hourStr}:${minuteStr}に設定しました'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _requestPermission() async {
    final granted = await _notificationService.requestPermission();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            granted
                ? '通知の許可が取得できました'
                : '通知の許可が必要です。設定アプリから許可してください',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('リマインダー設定'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('リマインダー設定'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 通知許可の説明
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue.shade700),
                        const SizedBox(width: 8),
                        Text(
                          '通知の許可',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'リマインダーを受け取るには、通知の許可が必要です。',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _requestPermission,
                        icon: const Icon(Icons.notifications_active),
                        label: const Text('通知の許可をリクエスト'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.blue.shade700,
                          side: BorderSide(color: Colors.blue.shade300),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // リマインダー設定
            const Text(
              '食事リマインダー',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),

            // 朝食
            _buildReminderCard(
              key: 'breakfast',
              title: '朝食',
              icon: Icons.wb_sunny,
              enabled: _reminderSettings['breakfast'] ?? false,
              timeData: _reminderTimes['breakfast'] ?? {'hour': 8, 'minute': 0},
            ),

            const SizedBox(height: 12),

            // 昼食
            _buildReminderCard(
              key: 'lunch',
              title: '昼食',
              icon: Icons.lunch_dining,
              enabled: _reminderSettings['lunch'] ?? false,
              timeData: _reminderTimes['lunch'] ?? {'hour': 12, 'minute': 0},
            ),

            const SizedBox(height: 12),

            // 夕食
            _buildReminderCard(
              key: 'dinner',
              title: '夕食',
              icon: Icons.dinner_dining,
              enabled: _reminderSettings['dinner'] ?? false,
              timeData: _reminderTimes['dinner'] ?? {'hour': 19, 'minute': 0},
            ),

            const SizedBox(height: 12),

            // おやつ
            _buildReminderCard(
              key: 'snack',
              title: 'おやつ',
              icon: Icons.cake,
              enabled: _reminderSettings['snack'] ?? false,
              timeData: _reminderTimes['snack'] ?? {'hour': 15, 'minute': 0},
            ),

            const SizedBox(height: 24),

            // 説明
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.help_outline, color: Colors.grey.shade700),
                        const SizedBox(width: 8),
                        Text(
                          'リマインダーについて',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• リマインダーは毎日指定した時刻に通知されます\n'
                      '• 通知をタップするとアプリが開きます\n'
                      '• 設定を変更すると、次回の通知から反映されます',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderCard({
    required String key,
    required String title,
    required IconData icon,
    required bool enabled,
    required Map<String, int> timeData,
  }) {
    final hour = timeData['hour'] ?? 8;
    final minute = timeData['minute'] ?? 0;
    final hourStr = hour.toString().padLeft(2, '0');
    final minuteStr = minute.toString().padLeft(2, '0');
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFFFC4A7F)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Switch(
                  value: enabled,
                  onChanged: (value) => _updateReminderSetting(key, value),
                  activeColor: const Color(0xFFFC4A7F),
                ),
              ],
            ),
            if (enabled) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _selectTime(key, title),
                child: Row(
                  children: [
                    const Icon(Icons.access_time, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '通知時刻: $hourStr:$minuteStr',
                      style: const TextStyle(fontSize: 14),
                    ),
                    const Spacer(),
                    const Icon(Icons.chevron_right, size: 20),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

