import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../models/food_entry.dart';
import '../models/echo_photo.dart';
import '../models/prenatal_checkup.dart';
import '../main.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// データベースを強制的に再初期化（バックアップ用）
  Future<Database> reinitializeDatabase() async {
    // 既存のデータベースを閉じる
    if (_database != null) {
      try {
        await _database!.close();
      } catch (e) {
        // 閉じる際のエラーは無視
      }
      _database = null;
    }
    // 新しいデータベースを初期化
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    final path = join(documentsDirectory.path, 'food_journal.db');

    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// データベースファイルのパスを取得
  Future<String> getDatabasePath() async {
    final documentsDirectory = await getApplicationDocumentsDirectory();
    return join(documentsDirectory.path, 'food_journal.db');
  }

  Future<void> _onCreate(Database db, int version) async {
    // 食事記録テーブル
    await db.execute('''
      CREATE TABLE food_entries (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        food_name TEXT NOT NULL,
        meal_time TEXT,
        meal_type TEXT,
        memo TEXT,
        tags TEXT,
        photo_paths TEXT,
        calories REAL,
        portion_size TEXT
      )
    ''');

    // エコー写真テーブル
    await db.execute('''
      CREATE TABLE echo_photos (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        photo_path TEXT NOT NULL,
        memo TEXT,
        pregnancy_week INTEGER
      )
    ''');

    // 体重テーブル
    await db.execute('''
      CREATE TABLE daily_weights (
        date_key TEXT PRIMARY KEY,
        weight REAL NOT NULL
      )
    ''');

    // 体温テーブル
    await db.execute('''
      CREATE TABLE daily_temperatures (
        date_key TEXT PRIMARY KEY,
        temperature REAL NOT NULL
      )
    ''');

    // 体調情報テーブル
    await db.execute('''
      CREATE TABLE daily_health_status (
        date_key TEXT PRIMARY KEY,
        condition_icon TEXT NOT NULL,
        symptoms TEXT,
        memo TEXT,
        mood TEXT
      )
    ''');

    // 妊婦健診予定テーブル
    await db.execute('''
      CREATE TABLE prenatal_checkups (
        id TEXT PRIMARY KEY,
        date TEXT NOT NULL,
        time TEXT,
        title TEXT NOT NULL,
        memo TEXT,
        location TEXT,
        reminder_enabled INTEGER DEFAULT 1,
        reminder_minutes_before INTEGER DEFAULT 60
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // バージョン2: 妊婦健診予定テーブルを追加
      await db.execute('''
        CREATE TABLE IF NOT EXISTS prenatal_checkups (
          id TEXT PRIMARY KEY,
          date TEXT NOT NULL,
          time TEXT,
          title TEXT NOT NULL,
          memo TEXT,
          location TEXT,
          reminder_enabled INTEGER DEFAULT 1,
          reminder_minutes_before INTEGER DEFAULT 60
        )
      ''');
    }
  }

  // ========== 食事記録 ==========

  Future<void> insertFoodEntry(FoodEntry entry) async {
    final db = await database;
    await db.insert(
      'food_entries',
      {
        'id': entry.id,
        'date': entry.date.toIso8601String(),
        'food_name': entry.foodName,
        'meal_time': entry.mealTime?.toIso8601String(),
        'meal_type': entry.mealType,
        'memo': entry.memo,
        'tags': jsonEncode(entry.tags),
        'photo_paths': jsonEncode(entry.photoPaths),
        'calories': entry.calories,
        'portion_size': entry.portionSize,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FoodEntry>> getAllFoodEntries() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('food_entries', orderBy: 'date DESC');

    return List.generate(maps.length, (i) {
      return FoodEntry(
        id: maps[i]['id'],
        date: DateTime.parse(maps[i]['date']),
        foodName: maps[i]['food_name'],
        mealTime: maps[i]['meal_time'] != null ? DateTime.parse(maps[i]['meal_time']) : null,
        mealType: maps[i]['meal_type'],
        memo: maps[i]['memo'],
        tags: maps[i]['tags'] != null ? List<String>.from(jsonDecode(maps[i]['tags'])) : [],
        photoPaths: maps[i]['photo_paths'] != null ? List<String>.from(jsonDecode(maps[i]['photo_paths'])) : [],
        calories: maps[i]['calories'],
        portionSize: maps[i]['portion_size'],
      );
    });
  }

  Future<List<FoodEntry>> getFoodEntriesForDate(DateTime date) async {
    final db = await database;
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final List<Map<String, dynamic>> maps = await db.query(
      'food_entries',
      where: "date LIKE ?",
      whereArgs: ['$dateStr%'],
      orderBy: 'date DESC',
    );

    return List.generate(maps.length, (i) {
      return FoodEntry(
        id: maps[i]['id'],
        date: DateTime.parse(maps[i]['date']),
        foodName: maps[i]['food_name'],
        mealTime: maps[i]['meal_time'] != null ? DateTime.parse(maps[i]['meal_time']) : null,
        mealType: maps[i]['meal_type'],
        memo: maps[i]['memo'],
        tags: maps[i]['tags'] != null ? List<String>.from(jsonDecode(maps[i]['tags'])) : [],
        photoPaths: maps[i]['photo_paths'] != null ? List<String>.from(jsonDecode(maps[i]['photo_paths'])) : [],
        calories: maps[i]['calories'],
        portionSize: maps[i]['portion_size'],
      );
    });
  }

  Future<void> updateFoodEntry(FoodEntry entry) async {
    await insertFoodEntry(entry); // INSERT OR REPLACE
  }

  Future<void> deleteFoodEntry(String id) async {
    final db = await database;
    await db.delete('food_entries', where: 'id = ?', whereArgs: [id]);
  }

  // ========== エコー写真 ==========

  Future<void> insertEchoPhoto(EchoPhoto photo) async {
    final db = await database;
    await db.insert(
      'echo_photos',
      {
        'id': photo.id,
        'date': photo.date.toIso8601String(),
        'photo_path': photo.photoPath,
        'memo': photo.memo,
        'pregnancy_week': photo.pregnancyWeek,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<EchoPhoto>> getAllEchoPhotos() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('echo_photos', orderBy: 'date ASC'); // 日付の古い順（昇順）

    return List.generate(maps.length, (i) {
      return EchoPhoto(
        id: maps[i]['id'],
        date: DateTime.parse(maps[i]['date']),
        photoPath: maps[i]['photo_path'],
        memo: maps[i]['memo'],
        pregnancyWeek: maps[i]['pregnancy_week'],
      );
    });
  }

  Future<void> deleteEchoPhoto(String id) async {
    final db = await database;
    await db.delete('echo_photos', where: 'id = ?', whereArgs: [id]);
  }

  // ========== 体重 ==========

  Future<void> setWeightForDate(DateTime date, double? weight) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    
    if (weight != null) {
      await db.insert(
        'daily_weights',
        {'date_key': key, 'weight': weight},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete('daily_weights', where: 'date_key = ?', whereArgs: [key]);
    }
  }

  Future<double?> getWeightForDate(DateTime date) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'daily_weights',
      where: 'date_key = ?',
      whereArgs: [key],
    );

    if (maps.isEmpty) return null;
    return maps[0]['weight'] as double?;
  }

  Future<Map<String, double>> getAllWeights() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('daily_weights');
    final Map<String, double> weights = {};
    
    for (var map in maps) {
      weights[map['date_key']] = map['weight'] as double;
    }
    
    return weights;
  }

  // ========== 体温 ==========

  Future<void> setTemperatureForDate(DateTime date, double? temperature) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    
    if (temperature != null) {
      await db.insert(
        'daily_temperatures',
        {'date_key': key, 'temperature': temperature},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete('daily_temperatures', where: 'date_key = ?', whereArgs: [key]);
    }
  }

  Future<double?> getTemperatureForDate(DateTime date) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'daily_temperatures',
      where: 'date_key = ?',
      whereArgs: [key],
    );

    if (maps.isEmpty) return null;
    return maps[0]['temperature'] as double?;
  }

  Future<Map<String, double>> getAllTemperatures() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('daily_temperatures');
    final Map<String, double> temperatures = {};
    
    for (var map in maps) {
      temperatures[map['date_key']] = map['temperature'] as double;
    }
    
    return temperatures;
  }

  // ========== 体調情報 ==========

  Future<void> setHealthStatusForDate(DateTime date, HealthStatus? healthStatus) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    
    if (healthStatus != null) {
      await db.insert(
        'daily_health_status',
        {
          'date_key': key,
          'condition_icon': healthStatus.conditionIcon,
          'symptoms': jsonEncode(healthStatus.symptoms),
          'memo': healthStatus.memo,
          'mood': healthStatus.mood,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } else {
      await db.delete('daily_health_status', where: 'date_key = ?', whereArgs: [key]);
    }
  }

  Future<HealthStatus?> getHealthStatusForDate(DateTime date) async {
    final db = await database;
    final key = "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
    final List<Map<String, dynamic>> maps = await db.query(
      'daily_health_status',
      where: 'date_key = ?',
      whereArgs: [key],
    );

    if (maps.isEmpty) return null;
    
    final map = maps[0];
    return HealthStatus(
      conditionIcon: map['condition_icon'],
      symptoms: map['symptoms'] != null ? List<String>.from(jsonDecode(map['symptoms'])) : [],
      memo: map['memo'],
      mood: map['mood'],
    );
  }

  Future<Map<String, HealthStatus>> getAllHealthStatus() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('daily_health_status');
    final Map<String, HealthStatus> healthStatuses = {};
    
    for (var map in maps) {
      healthStatuses[map['date_key']] = HealthStatus(
        conditionIcon: map['condition_icon'],
        symptoms: map['symptoms'] != null ? List<String>.from(jsonDecode(map['symptoms'])) : [],
        memo: map['memo'],
        mood: map['mood'],
      );
    }
    
    return healthStatuses;
  }

  // ========== 妊婦健診予定 ==========

  Future<void> insertPrenatalCheckup(PrenatalCheckup checkup) async {
    final db = await database;
    final json = checkup.toJson();
    await db.insert(
      'prenatal_checkups',
      {
        'id': json['id'],
        'date': json['date'],
        'time': json['time'],
        'title': json['title'],
        'memo': json['memo'],
        'location': json['location'],
        'reminder_enabled': json['reminder_enabled'],
        'reminder_minutes_before': json['reminder_minutes_before'],
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<PrenatalCheckup>> getAllPrenatalCheckups() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'prenatal_checkups',
      orderBy: 'date ASC',
    );

    return List.generate(maps.length, (i) {
      return PrenatalCheckup.fromJson({
        'id': maps[i]['id'],
        'date': maps[i]['date'],
        'time': maps[i]['time'],
        'title': maps[i]['title'],
        'memo': maps[i]['memo'],
        'location': maps[i]['location'],
        'reminder_enabled': maps[i]['reminder_enabled'],
        'reminder_minutes_before': maps[i]['reminder_minutes_before'],
      });
    });
  }

  Future<List<PrenatalCheckup>> getPrenatalCheckupsForDate(DateTime date) async {
    final db = await database;
    final dateStr = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final List<Map<String, dynamic>> maps = await db.query(
      'prenatal_checkups',
      where: "date LIKE ?",
      whereArgs: ['$dateStr%'],
      orderBy: 'date ASC',
    );

    return List.generate(maps.length, (i) {
      return PrenatalCheckup.fromJson({
        'id': maps[i]['id'],
        'date': maps[i]['date'],
        'time': maps[i]['time'],
        'title': maps[i]['title'],
        'memo': maps[i]['memo'],
        'location': maps[i]['location'],
        'reminder_enabled': maps[i]['reminder_enabled'],
        'reminder_minutes_before': maps[i]['reminder_minutes_before'],
      });
    });
  }

  Future<void> updatePrenatalCheckup(PrenatalCheckup checkup) async {
    await insertPrenatalCheckup(checkup); // INSERT OR REPLACE
  }

  Future<void> deletePrenatalCheckup(String id) async {
    final db = await database;
    await db.delete('prenatal_checkups', where: 'id = ?', whereArgs: [id]);
  }
}


