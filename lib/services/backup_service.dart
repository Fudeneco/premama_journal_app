import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'database_helper.dart';
import '../main.dart';

/// プラットフォーム別クラウドバックアップサービス
/// iOS: iCloud、Android: Google Drive
class BackupService {
  static final BackupService _instance = BackupService._internal();
  factory BackupService() => _instance;
  BackupService._internal();

  static const String _lastBackupKey = 'last_backup_date';
  static const String _backupEnabledKey = 'backup_enabled';
  static const String _autoBackupIntervalKey = 'auto_backup_interval'; // days
  static const String _googleDriveFolderName = 'プレママごはん日記バックアップ';
  
  // Google Sign Inインスタンス
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'https://www.googleapis.com/auth/drive.file',
    ],
  );

  /// バックアップを有効にするかどうか
  Future<bool> isBackupEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_backupEnabledKey) ?? true; // デフォルトは有効
  }

  /// バックアップを有効/無効にする
  Future<void> setBackupEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_backupEnabledKey, enabled);
  }

  /// 自動バックアップの間隔（日数）を取得
  Future<int> getAutoBackupInterval() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_autoBackupIntervalKey) ?? 1; // デフォルトは1日
  }

  /// 自動バックアップの間隔を設定
  Future<void> setAutoBackupInterval(int days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_autoBackupIntervalKey, days);
  }

  /// 最後のバックアップ日時を取得
  Future<DateTime?> getLastBackupDate() async {
    final prefs = await SharedPreferences.getInstance();
    final dateString = prefs.getString(_lastBackupKey);
    if (dateString == null) return null;
    return DateTime.parse(dateString);
  }

  /// 最後のバックアップ日時を保存
  Future<void> _saveLastBackupDate(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastBackupKey, date.toIso8601String());
  }

  // ========== iOS用: iCloudバックアップ ==========

  /// iCloud対応ディレクトリのパスを取得（iOS）
  Future<Directory?> _getICloudDirectory() async {
    if (!Platform.isIOS) return null;

    try {
      // UIFileSharingEnabledがtrueの場合、Documentsディレクトリの内容がiCloud Driveに表示される
      // 個人開発者アカウントでも動作する方法
      final documentsDir = await getApplicationDocumentsDirectory();
      
      if (kDebugMode) {
        debugPrint('Documentsディレクトリ: ${documentsDir.path}');
        debugPrint('UIFileSharingEnabledにより、このディレクトリの内容がiCloud Driveに表示されます');
      }
      
      return documentsDir;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('iCloudディレクトリの取得に失敗しました: $e');
      }
      return null;
    }
  }

  /// iOS用: iCloudバックアップを実行
  Future<bool> _performIOSBackup() async {
    try {
      // データベースを初期化（存在しない場合は作成される）
      String dbPath;
      try {
        // AppDataを初期化することで、データベースも確実に初期化される
        await AppData().initialize();
        // さらに、DatabaseHelperのdatabaseゲッターを呼び出してデータベースを確実に作成
        final dbHelper = DatabaseHelper();
        final db = await dbHelper.database;
        // データベースにクエリを実行して、ファイルが確実に作成されるようにする
        await db.rawQuery('SELECT 1');
        // データベースパスを取得
        dbPath = await dbHelper.getDatabasePath();
      } catch (e) {
        _lastBackupError = 'データベースの初期化に失敗しました: $e';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }

      // 少し待機してからデータベースファイルの存在確認を行う
      await Future.delayed(const Duration(milliseconds: 300));

      // データベースファイルの存在確認
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) {
        // データベースファイルが存在しない場合、強制的に再初期化
        if (kDebugMode) {
          debugPrint('データベースファイルが見つかりません。強制的に再初期化します...');
          debugPrint('データベースパス: $dbPath');
        }
        
        try {
          // DatabaseHelperを再初期化（シングルトンインスタンスをリセット）
          final dbHelper = DatabaseHelper();
          // データベースを強制的に再初期化
          final db = await dbHelper.reinitializeDatabase();
          await db.rawQuery('SELECT 1');
          // もう一度待機
          await Future.delayed(const Duration(milliseconds: 500));
          
          // 再度ファイルの存在確認
          if (!await dbFile.exists()) {
            _lastBackupError = 'データベースファイルが見つかりません: $dbPath\nデータベースの初期化を試みましたが、ファイルが作成されませんでした。\nアプリを再起動してから再度お試しください。';
            if (kDebugMode) {
              debugPrint(_lastBackupError);
              // ディレクトリの存在確認
              final dir = Directory(path.dirname(dbPath));
              debugPrint('ディレクトリが存在するか: ${await dir.exists()}');
              if (await dir.exists()) {
                debugPrint('ディレクトリ内のファイル:');
                try {
                  await for (var entity in dir.list()) {
                    debugPrint('  ${entity.path}');
                  }
                } catch (e) {
                  debugPrint('ディレクトリの読み込みエラー: $e');
                }
              }
            }
            return false;
          }
        } catch (e) {
          _lastBackupError = 'データベースの再初期化に失敗しました: $e';
          if (kDebugMode) {
            debugPrint(_lastBackupError);
          }
          return false;
        }
      }

      // ファイルサイズを確認（0バイトの場合は無効）
      final fileSize = await dbFile.length();
      if (fileSize == 0) {
        _lastBackupError = 'データベースファイルが空です: $dbPath';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }

      if (kDebugMode) {
        debugPrint('データベースファイルが見つかりました: $dbPath');
        debugPrint('ファイルサイズ: $fileSize bytes');
      }

      final iCloudDir = await _getICloudDirectory();
      if (iCloudDir == null) {
        _lastBackupError = 'バックアップディレクトリが取得できません';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }

      // ディレクトリが存在しない場合は作成
      if (!await iCloudDir.exists()) {
        try {
          await iCloudDir.create(recursive: true);
        } catch (e) {
          _lastBackupError = 'バックアップディレクトリの作成に失敗しました: $e';
          if (kDebugMode) {
            debugPrint(_lastBackupError);
          }
          return false;
        }
      }

      if (kDebugMode) {
        debugPrint('バックアップディレクトリ: ${iCloudDir.path}');
        debugPrint('ディレクトリが存在するか: ${await iCloudDir.exists()}');
      }

      // バックアップファイル名（タイムスタンプ付き）
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final backupFileName = 'food_journal_backup_$timestamp.db';
      final backupPath = path.join(iCloudDir.path, backupFileName);

      if (kDebugMode) {
        debugPrint('バックアップファイルパス: $backupPath');
      }

      // データベースファイルをコピー
      // データベースがロックされている可能性があるため、リトライ処理を追加
      File? copiedFile;
      int retryCount = 0;
      const maxRetries = 3;
      
      while (retryCount < maxRetries) {
        try {
          // 少し待機してからコピーを試みる（データベースのロックが解除されるのを待つ）
          if (retryCount > 0) {
            await Future.delayed(Duration(milliseconds: 100 * retryCount));
          }
          
          copiedFile = await dbFile.copy(backupPath);
          break; // 成功したらループを抜ける
        } catch (e) {
          retryCount++;
          if (retryCount >= maxRetries) {
            _lastBackupError = 'ファイルのコピーに失敗しました（${maxRetries}回リトライ）: $e';
            if (kDebugMode) {
              debugPrint(_lastBackupError);
            }
            return false;
          }
          if (kDebugMode) {
            debugPrint('ファイルのコピーに失敗しました（リトライ ${retryCount}/${maxRetries}）: $e');
          }
        }
      }
      
      // コピーが成功したことを確認
      if (copiedFile == null) {
        _lastBackupError = 'ファイルのコピーに失敗しました';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }
      
      if (kDebugMode) {
        debugPrint('ファイルコピー完了: ${copiedFile.path}');
        debugPrint('ファイルサイズ: ${await copiedFile.length()} bytes');
        debugPrint('ファイルが存在するか: ${await copiedFile.exists()}');
      }
      
      // コピーしたファイルが存在することを確認
      if (!await copiedFile.exists()) {
        _lastBackupError = 'バックアップファイルの作成に失敗しました';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }

      // 古いバックアップを削除（最新5個を保持）
      await _cleanupOldIOSBackups(iCloudDir);

      // 最後のバックアップ日時を保存
      await _saveLastBackupDate(DateTime.now());

      if (kDebugMode) {
        debugPrint('iCloudバックアップが完了しました: $backupPath');
      }
      return true;
    } catch (e, stackTrace) {
      _lastBackupError = 'バックアップ中にエラーが発生しました: $e';
      if (kDebugMode) {
        debugPrint(_lastBackupError);
        debugPrint('スタックトレース: $stackTrace');
      }
      return false;
    }
  }

  /// iOS用: 古いバックアップファイルを削除（最新5個を保持）
  Future<void> _cleanupOldIOSBackups(Directory backupDir) async {
    try {
      final files = backupDir.listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.db'))
          .toList();

      // ファイル名でソート（新しい順）
      files.sort((a, b) => b.path.compareTo(a.path));

      // 5個を超える場合は古いものを削除
      if (files.length > 5) {
        for (int i = 5; i < files.length; i++) {
          await files[i].delete();
          if (kDebugMode) {
            debugPrint('古いバックアップを削除しました: ${files[i].path}');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップクリーンアップ中にエラーが発生しました: $e');
      }
    }
  }

  /// iOS用: バックアップファイルのリストを取得
  Future<List<File>> _getIOSBackupFiles() async {
    try {
      final iCloudDir = await _getICloudDirectory();
      if (iCloudDir == null) return [];

      final files = iCloudDir.listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.db'))
          .toList();

      // ファイル名でソート（新しい順）
      files.sort((a, b) => b.path.compareTo(a.path));

      return files;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップファイルの取得中にエラーが発生しました: $e');
      }
      return [];
    }
  }

  // ========== Android用: Google Driveバックアップ ==========

  /// Google Drive APIクライアントを取得
  Future<drive.DriveApi?> _getDriveApi() async {
    try {
      final account = await _googleSignIn.signInSilently();
      if (account == null) {
        // サインインが必要
        return null;
      }

      final authHeaders = await account.authHeaders;
      final client = GoogleAuthClient(authHeaders);
      return drive.DriveApi(client);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Google Drive APIクライアントの取得に失敗しました: $e');
      }
      return null;
    }
  }

  /// Google Driveにサインイン
  Future<bool> signInToGoogleDrive() async {
    try {
      final account = await _googleSignIn.signIn();
      return account != null;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Google Driveへのサインインに失敗しました: $e');
      }
      return false;
    }
  }

  /// Google Driveからサインアウト
  Future<void> signOutFromGoogleDrive() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Google Driveからのサインアウトに失敗しました: $e');
      }
    }
  }

  /// Google DriveのバックアップフォルダIDを取得（なければ作成）
  Future<String?> _getOrCreateBackupFolder(drive.DriveApi driveApi) async {
    try {
      // 既存のフォルダを検索
      final query = "name='$_googleDriveFolderName' and mimeType='application/vnd.google-apps.folder' and trashed=false";
      final response = await driveApi.files.list(
        q: query,
        spaces: 'drive',
      );

      if (response.files != null && response.files!.isNotEmpty) {
        return response.files!.first.id;
      }

      // フォルダが存在しない場合は作成
      final folder = drive.File()
        ..name = _googleDriveFolderName
        ..mimeType = 'application/vnd.google-apps.folder';
      
      final createdFolder = await driveApi.files.create(folder);
      return createdFolder.id;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップフォルダの取得/作成に失敗しました: $e');
      }
      return null;
    }
  }

  /// Android用: Google Driveバックアップを実行
  Future<bool> _performAndroidBackup() async {
    try {
      // データベースを初期化（存在しない場合は作成される）
      String dbPath;
      try {
        // AppDataを初期化することで、データベースも確実に初期化される
        await AppData().initialize();
        // さらに、DatabaseHelperのdatabaseゲッターを呼び出してデータベースを確実に作成
        final dbHelper = DatabaseHelper();
        final db = await dbHelper.database;
        // データベースにクエリを実行して、ファイルが確実に作成されるようにする
        await db.rawQuery('SELECT 1');
        // データベースパスを取得
        dbPath = await dbHelper.getDatabasePath();
      } catch (e) {
        _lastBackupError = 'データベースの初期化に失敗しました: $e';
        if (kDebugMode) {
          debugPrint(_lastBackupError);
        }
        return false;
      }

      // 少し待機してからデータベースファイルの存在確認を行う
      await Future.delayed(const Duration(milliseconds: 300));

      // データベースファイルの存在確認
      final dbFile = File(dbPath);
      if (!await dbFile.exists()) {
        // データベースファイルが存在しない場合、再度初期化を試みる
        if (kDebugMode) {
          debugPrint('データベースファイルが見つかりません。再度初期化を試みます...');
          debugPrint('データベースパス: $dbPath');
        }
        
        try {
          // DatabaseHelperを再初期化（シングルトンインスタンスをリセット）
          final dbHelper = DatabaseHelper();
          // データベースを強制的に再初期化
          final db = await dbHelper.reinitializeDatabase();
          await db.rawQuery('SELECT 1');
          // もう一度待機
          await Future.delayed(const Duration(milliseconds: 500));
          
          // 再度ファイルの存在確認
          if (!await dbFile.exists()) {
            _lastBackupError = 'データベースファイルが見つかりません: $dbPath\nデータベースの初期化を試みましたが、ファイルが作成されませんでした。\nアプリを再起動してから再度お試しください。';
            if (kDebugMode) {
              debugPrint(_lastBackupError);
            }
            return false;
          }
        } catch (e) {
          _lastBackupError = 'データベースの再初期化に失敗しました: $e';
          if (kDebugMode) {
            debugPrint(_lastBackupError);
          }
          return false;
        }
      }

      // Google Drive APIクライアントを取得
      var driveApi = await _getDriveApi();
      if (driveApi == null) {
        // サインインが必要
        final signedIn = await signInToGoogleDrive();
        if (!signedIn) {
          if (kDebugMode) {
            debugPrint('Google Driveへのサインインが必要です');
          }
          return false;
        }
        driveApi = await _getDriveApi();
        if (driveApi == null) {
          if (kDebugMode) {
            debugPrint('Google Drive APIクライアントの取得に失敗しました');
          }
          return false;
        }
      }

      // バックアップフォルダを取得または作成
      final folderId = await _getOrCreateBackupFolder(driveApi);
      if (folderId == null) {
        if (kDebugMode) {
          debugPrint('バックアップフォルダの取得に失敗しました');
        }
        return false;
      }

      // バックアップファイル名（タイムスタンプ付き）
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final backupFileName = 'food_journal_backup_$timestamp.db';

      // データベースファイルを読み込む
      final fileBytes = await dbFile.readAsBytes();

      // Google Driveにアップロード
      final driveFile = drive.File()
        ..name = backupFileName
        ..parents = [folderId];

      final media = drive.Media(
        Stream.value(fileBytes),
        fileBytes.length,
        contentType: 'application/x-sqlite3',
      );

      await driveApi.files.create(driveFile, uploadMedia: media);

      // 古いバックアップを削除（最新5個を保持）
      await _cleanupOldAndroidBackups(driveApi, folderId);

      // 最後のバックアップ日時を保存
      await _saveLastBackupDate(DateTime.now());

      if (kDebugMode) {
        debugPrint('Google Driveバックアップが完了しました: $backupFileName');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Google Driveバックアップ中にエラーが発生しました: $e');
      }
      return false;
    }
  }

  /// Android用: 古いバックアップファイルを削除（最新5個を保持）
  Future<void> _cleanupOldAndroidBackups(drive.DriveApi driveApi, String folderId) async {
    try {
      final query = "parents in '$folderId' and trashed=false";
      final response = await driveApi.files.list(
        q: query,
        orderBy: 'createdTime desc',
      );

      if (response.files == null || response.files!.isEmpty) return;

      // 5個を超える場合は古いものを削除
      if (response.files!.length > 5) {
        for (int i = 5; i < response.files!.length; i++) {
          final fileId = response.files![i].id;
          if (fileId != null) {
            await driveApi.files.delete(fileId);
            if (kDebugMode) {
              debugPrint('古いバックアップを削除しました: ${response.files![i].name}');
            }
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップクリーンアップ中にエラーが発生しました: $e');
      }
    }
  }

  /// Android用: バックアップファイルのリストを取得（メタデータのみ）
  Future<List<drive.File>> _getAndroidBackupFiles() async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null) return [];

      final folderId = await _getOrCreateBackupFolder(driveApi);
      if (folderId == null) return [];

      final query = "parents in '$folderId' and trashed=false";
      final response = await driveApi.files.list(
        q: query,
        orderBy: 'createdTime desc',
      );

      return response.files ?? [];
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップファイルの取得中にエラーが発生しました: $e');
      }
      return [];
    }
  }

  /// Android用: Google Driveからバックアップファイルをダウンロード
  Future<File?> _downloadAndroidBackup(drive.File driveFile) async {
    try {
      final driveApi = await _getDriveApi();
      if (driveApi == null || driveFile.id == null) return null;

      final tempDir = await getTemporaryDirectory();
      final tempFile = File(path.join(tempDir.path, driveFile.name ?? 'backup.db'));

      final stream = await driveApi.files.get(
        driveFile.id!,
        downloadOptions: drive.DownloadOptions.fullMedia,
      ) as drive.Media;

      final bytes = <int>[];
      await for (final chunk in stream.stream) {
        bytes.addAll(chunk);
      }

      await tempFile.writeAsBytes(bytes);
      return tempFile;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップファイルのダウンロードに失敗しました: $e');
      }
      return null;
    }
  }

  // ========== 共通メソッド ==========

  /// データベースファイルのパスを取得
  Future<String?> _getDatabasePath() async {
    try {
      // DatabaseHelperから直接パスを取得
      final dbHelper = DatabaseHelper();
      return await dbHelper.getDatabasePath();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('データベースパスの取得に失敗しました: $e');
      }
      return null;
    }
  }

  String? _lastBackupError;

  /// 最後のバックアップエラーメッセージを取得
  String? getLastBackupError() => _lastBackupError;

  /// 手動バックアップを実行（プラットフォーム別）
  Future<bool> performBackup() async {
    _lastBackupError = null; // エラーメッセージをリセット
    
    if (Platform.isIOS) {
      return await _performIOSBackup();
    } else if (Platform.isAndroid) {
      return await _performAndroidBackup();
    } else {
      _lastBackupError = 'サポートされていないプラットフォームです';
      if (kDebugMode) {
        debugPrint(_lastBackupError);
      }
      return false;
    }
  }

  /// 自動バックアップが必要かどうかをチェック
  Future<bool> shouldPerformAutoBackup() async {
    final enabled = await isBackupEnabled();
    if (!enabled) return false;

    final lastBackup = await getLastBackupDate();
    if (lastBackup == null) return true; // まだバックアップしていない

    final interval = await getAutoBackupInterval();
    final daysSinceLastBackup = DateTime.now().difference(lastBackup).inDays;
    
    return daysSinceLastBackup >= interval;
  }

  /// 自動バックアップをチェックして実行（必要に応じて）
  Future<bool> checkAndPerformAutoBackup() async {
    if (await shouldPerformAutoBackup()) {
      return await performBackup();
    }
    return false;
  }

  /// バックアップファイルのリストを取得（プラットフォーム別）
  /// iOS: Fileのリスト、Android: drive.Fileのリスト（メタデータ）
  Future<List<dynamic>> getBackupFiles() async {
    if (Platform.isIOS) {
      return await _getIOSBackupFiles();
    } else if (Platform.isAndroid) {
      return await _getAndroidBackupFiles();
    } else {
      return [];
    }
  }

  /// バックアップから復元（プラットフォーム別）
  Future<bool> restoreFromBackup(dynamic backupFile) async {
    try {
      final dbPath = await _getDatabasePath();
      if (dbPath == null) return false;

      File? fileToRestore;

      if (Platform.isIOS) {
        // iOS: Fileオブジェクトをそのまま使用
        if (backupFile is File) {
          fileToRestore = backupFile;
        } else {
          return false;
        }
      } else if (Platform.isAndroid) {
        // Android: Google Driveからダウンロード
        if (backupFile is drive.File) {
          fileToRestore = await _downloadAndroidBackup(backupFile);
          if (fileToRestore == null) return false;
        } else {
          return false;
        }
      } else {
        return false;
      }

      // 現在のデータベースをバックアップ（念のため）
      final currentDb = File(dbPath);
      if (await currentDb.exists()) {
        final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
        final safetyBackupPath = '${dbPath}.safety_backup_$timestamp';
        await currentDb.copy(safetyBackupPath);
      }

      // バックアップファイルをコピー
      await fileToRestore.copy(dbPath);

      // Androidの場合、一時ファイルを削除
      if (Platform.isAndroid) {
        try {
          await fileToRestore.delete();
        } catch (e) {
          // 削除に失敗しても続行
        }
      }

      if (kDebugMode) {
        debugPrint('バックアップから復元しました: ${fileToRestore.path}');
      }
      return true;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('バックアップからの復元中にエラーが発生しました: $e');
      }
      return false;
    }
  }

  /// バックアップ情報を取得
  Future<Map<String, dynamic>> getBackupInfo() async {
    final enabled = await isBackupEnabled();
    final lastBackup = await getLastBackupDate();
    final interval = await getAutoBackupInterval();
    final backupFiles = await getBackupFiles();
    
    // バックアップディレクトリのパスを取得（デバッグ用）
    String? backupDirectoryPath;
    if (Platform.isIOS) {
      final dir = await _getICloudDirectory();
      backupDirectoryPath = dir?.path;
    }

    return {
      'enabled': enabled,
      'lastBackupDate': lastBackup?.toIso8601String(),
      'autoBackupInterval': interval,
      'backupCount': backupFiles.length,
      'nextBackupDate': lastBackup != null
          ? lastBackup.add(Duration(days: interval)).toIso8601String()
          : null,
      'platform': Platform.isIOS ? 'iOS' : Platform.isAndroid ? 'Android' : 'Unknown',
      'cloudService': Platform.isIOS ? 'iCloud' : Platform.isAndroid ? 'Google Drive' : 'Unknown',
      'backupDirectoryPath': backupDirectoryPath,
    };
  }

  /// Google Driveにサインインしているかどうかを確認
  Future<bool> isSignedInToGoogleDrive() async {
    if (!Platform.isAndroid) return false;
    try {
      final account = await _googleSignIn.signInSilently();
      return account != null;
    } catch (e) {
      return false;
    }
  }
}

/// Google Auth Client for googleapis
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();  GoogleAuthClient(this._headers);  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    // 認証ヘッダーを追加
    _headers.forEach((key, value) {
      request.headers[key] = value;
    });
    return _client.send(request);
  }  @override
  void close() {
    _client.close();
    super.close();
  }
}
