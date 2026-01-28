import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:path/path.dart' as path;
import 'package:googleapis/drive/v3.dart' as drive;
import '../services/backup_service.dart';

class BackupSettingsScreen extends StatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  final BackupService _backupService = BackupService();
  final GlobalKey _saveButtonKey = GlobalKey();
  bool _isBackupEnabled = true;
  int _autoBackupInterval = 1;
  DateTime? _lastBackupDate;
  int _backupCount = 0;
  bool _isLoading = false;
  bool _isSignedInToGoogleDrive = false;
  String? _backupDirectoryPath;
  List<dynamic> _backupFiles = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final enabled = await _backupService.isBackupEnabled();
      final interval = await _backupService.getAutoBackupInterval();
      final info = await _backupService.getBackupInfo();
      
      // Androidの場合、Google Driveへのサインイン状態を確認
      bool isSignedIn = false;
      if (Platform.isAndroid) {
        isSignedIn = await _backupService.isSignedInToGoogleDrive();
      }

      // バックアップファイルのリストを取得
      final backupFiles = await _backupService.getBackupFiles();

      setState(() {
        _isBackupEnabled = enabled;
        _autoBackupInterval = interval;
        _lastBackupDate = info['lastBackupDate'] != null
            ? DateTime.parse(info['lastBackupDate'])
            : null;
        _backupCount = info['backupCount'] as int;
        _isSignedInToGoogleDrive = isSignedIn;
        _backupDirectoryPath = info['backupDirectoryPath'] as String?;
        _backupFiles = backupFiles;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('設定の読み込み中にエラーが発生しました: $e')),
        );
      }
    }
  }

  Future<void> _performManualBackup() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Androidの場合、Google Driveへのサインインが必要
      if (Platform.isAndroid && !_isSignedInToGoogleDrive) {
        final signedIn = await _backupService.signInToGoogleDrive();
        if (!signedIn) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Google Driveへのサインインが必要です'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          await _loadSettings();
          return;
        }
        await _loadSettings(); // サインイン状態を更新
      }

      final success = await _backupService.performBackup();
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('バックアップが完了しました'),
              backgroundColor: Colors.green,
            ),
          );
          await _loadSettings(); // 設定を再読み込み
        } else {
          // エラーメッセージを取得
          final errorMessage = _backupService.getLastBackupError();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorMessage != null
                    ? 'バックアップに失敗しました: $errorMessage'
                    : 'バックアップに失敗しました。${Platform.isAndroid ? 'Google Driveへのサインインを確認してください。' : 'ストレージの空き容量を確認してください。'}',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('バックアップ中にエラーが発生しました: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _handleGoogleDriveSignIn() async {
    setState(() {
      _isLoading = true;
    });

    try {
      if (_isSignedInToGoogleDrive) {
        await _backupService.signOutFromGoogleDrive();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Google Driveからサインアウトしました'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        final signedIn = await _backupService.signInToGoogleDrive();
        if (mounted) {
          if (signedIn) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Google Driveにサインインしました'),
                backgroundColor: Colors.green,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Google Driveへのサインインに失敗しました'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
      await _loadSettings();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('エラーが発生しました: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _saveToICloudDrive() async {
    if (!Platform.isIOS) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // 最新のバックアップファイルを取得
      var backupFiles = await _backupService.getBackupFiles();
      
      // バックアップファイルがない場合は、自動的にバックアップを実行
      if (backupFiles.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('バックアップファイルが見つかりません。バックアップを実行します...'),
              backgroundColor: Colors.blue,
              duration: Duration(seconds: 2),
            ),
          );
        }
        
        // バックアップを実行
        final backupSuccess = await _backupService.performBackup();
        if (!backupSuccess) {
          final errorMessage = _backupService.getLastBackupError();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  errorMessage != null
                      ? 'バックアップに失敗しました: $errorMessage'
                      : 'バックアップに失敗しました。ストレージの空き容量を確認してください。',
                ),
                backgroundColor: Colors.red,
                duration: const Duration(seconds: 5),
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          await _loadSettings(); // 設定を再読み込み
          return;
        }
        
        // バックアップ成功後、設定を再読み込みしてバックアップファイルを取得
        await _loadSettings();
        backupFiles = await _backupService.getBackupFiles();
        
        if (backupFiles.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('バックアップファイルの取得に失敗しました'),
                backgroundColor: Colors.red,
              ),
            );
          }
          setState(() {
            _isLoading = false;
          });
          return;
        }
      }

      // 最新のバックアップファイル（最初のファイルが最新）
      final latestBackup = backupFiles.first as File;
      if (!await latestBackup.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('バックアップファイルが見つかりません'),
              backgroundColor: Colors.red,
            ),
          );
        }
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // share_plusを使用してiCloud Driveに保存
      final fileName = path.basename(latestBackup.path);
      
      // sharePositionOriginを取得（iOSで必要）
      // レンダリング完了後に位置を取得
      Rect? sharePositionOrigin;
      await Future.delayed(const Duration(milliseconds: 50));
      
      final renderBox = _saveButtonKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox != null && renderBox.hasSize && renderBox.attached) {
        // 位置とサイズを使用してRectを作成
        final position = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        // 位置とサイズが有効な値であることを確認
        if (size.width > 0 && size.height > 0) {
          sharePositionOrigin = Rect.fromLTWH(
            position.dx,
            position.dy,
            size.width,
            size.height,
          );
        }
      }
      
      // sharePositionOriginが取得できなかった場合は画面の中央を使用
      if (sharePositionOrigin == null && mounted) {
        final screenSize = MediaQuery.of(context).size;
        sharePositionOrigin = Rect.fromLTWH(
          screenSize.width / 2 - 100,
          screenSize.height / 2 - 50,
          200,
          100,
        );
      }
      
      // 共有画面を表示する前に確認ダイアログを表示
      final shouldProceed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('iCloud Driveに保存'),
          content: const Text(
            '共有画面が表示されます。「ファイルに保存」を選択してiCloud Driveに保存してください。',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('キャンセル'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFC4A7F),
                foregroundColor: Colors.white,
              ),
              child: const Text('共有画面を表示'),
            ),
          ],
        ),
      );
      
      // ユーザーがキャンセルした場合は処理を終了
      if (shouldProceed != true || !mounted) {
        setState(() {
          _isLoading = false;
        });
        return;
      }
      
      // 共有画面を表示
      await Share.shareXFiles(
        [XFile(latestBackup.path)],
        text: 'プレママごはん日記のバックアップファイル',
        subject: fileName,
        sharePositionOrigin: sharePositionOrigin,
      );

      // 共有画面が閉じられた後（保存完了後）に成功メッセージを表示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('iCloud Driveへの保存が完了しました'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('iCloud Driveへの保存中にエラーが発生しました: $e')),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('バックアップ設定'),
        backgroundColor: const Color(0xFFFC4A7F),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // バックアップ有効/無効の切り替え
                  Card(
                    elevation: 2,
                    child: SwitchListTile(
                      title: const Text('自動バックアップ'),
                      subtitle: const Text('定期的にデータを自動バックアップします'),
                      value: _isBackupEnabled,
                      onChanged: (value) async {
                        await _backupService.setBackupEnabled(value);
                        setState(() {
                          _isBackupEnabled = value;
                        });
                      },
                      secondary: const Icon(Icons.cloud_upload, color: Color(0xFFFC4A7F)),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Android用: Google Driveサインイン状態
                  if (Platform.isAndroid) ...[
                    Card(
                      elevation: 2,
                      child: ListTile(
                        leading: Icon(
                          _isSignedInToGoogleDrive ? Icons.cloud_done : Icons.cloud_off,
                          color: _isSignedInToGoogleDrive ? Colors.green : Colors.orange,
                        ),
                        title: Text(
                          _isSignedInToGoogleDrive ? 'Google Driveにサインイン済み' : 'Google Driveにサインインが必要',
                        ),
                        subtitle: Text(
                          _isSignedInToGoogleDrive
                              ? 'バックアップはGoogle Driveに保存されます'
                              : 'バックアップを使用するにはGoogle Driveへのサインインが必要です',
                        ),
                        trailing: ElevatedButton(
                          onPressed: _isLoading ? null : _handleGoogleDriveSignIn,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isSignedInToGoogleDrive
                                ? Colors.red.shade100
                                : const Color(0xFFFC4A7F),
                            foregroundColor: _isSignedInToGoogleDrive
                                ? Colors.red.shade900
                                : Colors.white,
                          ),
                          child: Text(_isSignedInToGoogleDrive ? 'サインアウト' : 'サインイン'),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 自動バックアップの間隔
                  if (_isBackupEnabled) ...[
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '自動バックアップの間隔',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            DropdownButton<int>(
                              value: _autoBackupInterval,
                              isExpanded: true,
                              items: [1, 3, 7, 14, 30].map((days) {
                                String label;
                                if (days == 1) {
                                  label = '毎日';
                                } else if (days < 7) {
                                  label = '$days日ごと';
                                } else if (days == 7) {
                                  label = '週1回';
                                } else if (days == 14) {
                                  label = '2週間ごと';
                                } else {
                                  label = '月1回';
                                }
                                return DropdownMenuItem<int>(
                                  value: days,
                                  child: Text(label),
                                );
                              }).toList(),
                              onChanged: (value) async {
                                if (value != null) {
                                  await _backupService.setAutoBackupInterval(value);
                                  setState(() {
                                    _autoBackupInterval = value;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // バックアップ情報
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'バックアップ情報',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildInfoRow(
                            '最後のバックアップ',
                            _lastBackupDate != null
                                ? DateFormat('yyyy年MM月dd日 HH:mm').format(_lastBackupDate!)
                                : 'まだバックアップしていません',
                          ),
                          const SizedBox(height: 8),
                          _buildInfoRow('バックアップファイル数', '$_backupCount個'),
                          if (Platform.isIOS && _backupDirectoryPath != null) ...[
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              '保存先',
                              _backupDirectoryPath!,
                            ),
                          ],
                          if (_lastBackupDate != null && _isBackupEnabled) ...[
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              '次回の自動バックアップ',
                              DateFormat('yyyy年MM月dd日').format(
                                _lastBackupDate!.add(Duration(days: _autoBackupInterval)),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 手動バックアップボタン
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _performManualBackup,
                      icon: const Icon(Icons.backup),
                      label: const Text('今すぐバックアップ'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFC4A7F),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  // iCloud Driveに保存ボタン（iOSのみ）
                  if (Platform.isIOS) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: _saveButtonKey,
                        onPressed: _isLoading ? null : _saveToICloudDrive,
                        icon: const Icon(Icons.cloud_upload),
                        label: const Text('iCloud Driveに保存'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFFC4A7F),
                          side: const BorderSide(color: Color(0xFFFC4A7F)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),

                  // バックアップファイルのリストと復元機能
                  if (_backupFiles.isNotEmpty) ...[
                    Card(
                      elevation: 2,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.restore, color: Color(0xFFFC4A7F)),
                                const SizedBox(width: 8),
                                const Text(
                                  'バックアップから復元',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            ..._backupFiles.asMap().entries.map((entry) {
                              final index = entry.key;
                              final backupFile = entry.value;
                              return _buildBackupFileItem(backupFile, index);
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  // 説明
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
                                'バックアップについて',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            Platform.isIOS
                                ? '• バックアップは端末内に保存されます\n'
                                  '• 「iCloud Driveに保存」ボタンから、バックアップファイルをiCloud Driveに保存できます\n'
                                  '• 最新5個のバックアップが保持されます\n'
                                  '• 端末を交換しても、iCloud Driveからデータを復元できます\n'
                                  '• バックアップには食事記録、体重、体温、体調情報、健診予定などが含まれます\n'
                                  '\n⭐️詳しい方法はヘルプのページをご覧ください⭐️'
                                : Platform.isAndroid
                                    ? '• バックアップはGoogle Driveに自動的に保存されます\n'
                                      '• 最新5個のバックアップが保持されます\n'
                                      '• 端末を交換しても、Google Driveからデータを復元できます\n'
                                      '• バックアップには食事記録、体重、体温、体調情報、健診予定などが含まれます\n'
                                      '• 初回使用時はGoogle Driveへのサインインが必要です\n'
                                      '\n⭐️詳しい方法はヘルプのページをご覧ください⭐️'
                                    : '• バックアップはクラウドストレージに自動的に保存されます\n'
                                      '• 最新5個のバックアップが保持されます\n'
                                      '• 端末を交換しても、クラウドからデータを復元できます\n'
                                      '• バックアップには食事記録、体重、体温、体調情報、健診予定などが含まれます\n'
                                      '\n⭐️詳しい方法はヘルプのページをご覧ください⭐️',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blue.shade900,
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

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBackupFileItem(dynamic backupFile, int index) {
    String fileName;
    DateTime? fileDate;
    
    if (Platform.isIOS && backupFile is File) {
      fileName = path.basename(backupFile.path);
      // ファイル名から日時を抽出: food_journal_backup_yyyyMMdd_HHmmss.db
      try {
        final match = RegExp(r'food_journal_backup_(\d{8})_(\d{6})\.db').firstMatch(fileName);
        if (match != null) {
          final dateStr = match.group(1)!;
          final timeStr = match.group(2)!;
          fileDate = DateFormat('yyyyMMdd_HHmmss').parse('${dateStr}_$timeStr');
        }
      } catch (e) {
        // パースに失敗した場合はファイルの更新日時を使用
        fileDate = backupFile.lastModifiedSync();
      }
    } else if (Platform.isAndroid) {
      // Androidの場合はdrive.Fileオブジェクト
      try {
        final driveFile = backupFile as drive.File;
        fileName = driveFile.name ?? 'バックアップファイル';
        if (driveFile.modifiedTime != null) {
          fileDate = driveFile.modifiedTime;
        } else if (driveFile.createdTime != null) {
          fileDate = driveFile.createdTime;
        }
      } catch (e) {
        fileName = 'バックアップファイル';
      }
    } else {
      fileName = 'バックアップファイル';
    }

    final dateText = fileDate != null
        ? DateFormat('yyyy年MM月dd日 HH:mm').format(fileDate)
        : '日時不明';

    return Container(
      margin: EdgeInsets.only(bottom: index < _backupFiles.length - 1 ? 12 : 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  dateText,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: _isLoading ? null : () => _restoreFromBackup(backupFile),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFC4A7F),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            child: const Text('復元'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreFromBackup(dynamic backupFile) async {
    // 確認ダイアログを表示
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('データを復元しますか？'),
        content: const Text(
          '現在のデータは上書きされます。この操作は取り消せません。\n\n復元を実行しますか？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('復元する'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final success = await _backupService.restoreFromBackup(backupFile);
      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('データの復元が完了しました。アプリを再起動してください。'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 5),
            ),
          );
          // 設定を再読み込み
          await _loadSettings();
        } else {
          final errorMessage = _backupService.getLastBackupError();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                errorMessage != null
                    ? '復元に失敗しました: $errorMessage'
                    : '復元に失敗しました',
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('復元中にエラーが発生しました: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }
}

