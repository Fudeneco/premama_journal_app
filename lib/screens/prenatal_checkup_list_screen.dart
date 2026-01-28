import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/prenatal_checkup.dart';
import '../main.dart';
import 'prenatal_checkup_screen.dart';

class PrenatalCheckupListScreen extends StatefulWidget {
  const PrenatalCheckupListScreen({super.key});

  @override
  State<PrenatalCheckupListScreen> createState() => _PrenatalCheckupListScreenState();
}

class _PrenatalCheckupListScreenState extends State<PrenatalCheckupListScreen> {
  final appData = AppData();

  @override
  Widget build(BuildContext context) {
    final checkups = appData.prenatalCheckups;
    // 日付の古い順にソート（昇順）
    checkups.sort((a, b) => a.date.compareTo(b.date));

    // 過去の予定と今後の予定に分ける
    final now = DateTime.now();
    final pastCheckups = checkups.where((c) => c.date.isBefore(now)).toList();
    final upcomingCheckups = checkups.where((c) => !c.date.isBefore(now)).toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('健診予定一覧'),
      ),
      body: checkups.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.local_hospital_outlined,
                    size: 80,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '健診予定がありません',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'カレンダー画面の右下のボタンから\n予定を追加してください',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                setState(() {});
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (upcomingCheckups.isNotEmpty) ...[
                    _buildSectionHeader('今後の予定', Colors.blue.shade700),
                    const SizedBox(height: 8),
                    ...upcomingCheckups.map((checkup) => _buildCheckupCard(checkup)),
                    const SizedBox(height: 24),
                  ],
                  if (pastCheckups.isNotEmpty) ...[
                    _buildSectionHeader('過去の予定', Colors.grey.shade600),
                    const SizedBox(height: 8),
                    ...pastCheckups.map((checkup) => _buildCheckupCard(checkup)),
                  ],
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PrenatalCheckupScreen(),
            ),
          );
          if (result == true) {
            setState(() {});
          }
        },
        backgroundColor: const Color(0xFFFC4A7F),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildCheckupCard(PrenatalCheckup checkup) {
    final dateFormat = DateFormat('yyyy年MM月dd日');
    final weekdayNames = ['月', '火', '水', '木', '金', '土', '日'];
    final weekday = weekdayNames[checkup.date.weekday - 1];
    final timeFormat = DateFormat('HH:mm');
    final isPast = checkup.date.isBefore(DateTime.now());
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PrenatalCheckupScreen(checkup: checkup),
            ),
          );
          if (result == true) {
            setState(() {});
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.max,
            children: [
              // アイコン
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isPast 
                      ? Colors.grey.shade300 
                      : const Color(0xFFFC4A7F).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.local_hospital,
                  color: isPast 
                      ? Colors.grey.shade600 
                      : const Color(0xFFFC4A7F),
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              // 情報
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // タイトル
                    Text(
                      checkup.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isPast ? Colors.grey.shade600 : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // 日付
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${dateFormat.format(checkup.date)}($weekday)',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    // 時間
                    if (checkup.time != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            timeFormat.format(
                              DateTime(
                                checkup.date.year,
                                checkup.date.month,
                                checkup.date.day,
                                checkup.time!.hour,
                                checkup.time!.minute,
                              ),
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ],
                    // 場所
                    if (checkup.location != null && checkup.location!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              checkup.location!,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    // メモ
                    if (checkup.memo != null && checkup.memo!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        checkup.memo!,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    // リマインダー
                    if (checkup.reminderEnabled) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.notifications_active,
                            size: 16,
                            color: Colors.blue.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${checkup.reminderMinutesBefore}分前に通知',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              // 編集・削除アイコン
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    color: Colors.grey.shade400,
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PrenatalCheckupScreen(checkup: checkup),
                        ),
                      );
                      if (result == true) {
                        setState(() {});
                      }
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    color: Colors.red.shade400,
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: () => _deleteCheckup(checkup),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteCheckup(PrenatalCheckup checkup) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('削除'),
        content: Text('「${checkup.title}」を削除しますか？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                await appData.deletePrenatalCheckup(checkup.id);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('健診予定を削除しました')),
                  );
                  setState(() {});
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('削除に失敗しました: $e')),
                  );
                }
              }
            },
            child: const Text('削除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

