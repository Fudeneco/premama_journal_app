import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cross_file/cross_file.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../main.dart';

/// データエクスポートサービス
class ExportService {
  final appData = AppData();

  /// CSV形式でエクスポート
  Future<String?> exportToCSV({
    required DateTime startDate,
    required DateTime endDate,
    bool includeMeals = true,
    bool includeWeights = true,
    bool includeTemperatures = true,
    bool includeHealthStatus = true,
    bool includeEchoPhotos = true,
  }) async {
    try {
      final buffer = StringBuffer();
      
      // ヘッダー行
      buffer.writeln('データエクスポート');
      buffer.writeln('エクスポート日時: ${DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now())}');
      buffer.writeln('期間: ${DateFormat('yyyy-MM-dd').format(startDate)} 〜 ${DateFormat('yyyy-MM-dd').format(endDate)}');
      buffer.writeln('');
      
      // 食事記録
      if (includeMeals) {
        buffer.writeln('=== 食事記録 ===');
        buffer.writeln('日付,時刻,食べたもの,食事タイプ,カロリー,分量,タグ,メモ');
        final entries = appData.foodEntries.where((entry) {
          return entry.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 entry.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        entries.sort((a, b) => a.date.compareTo(b.date));
        
        for (final entry in entries) {
          final dateStr = DateFormat('yyyy-MM-dd').format(entry.date);
          final timeStr = entry.mealTime != null 
              ? DateFormat('HH:mm').format(entry.mealTime!)
              : '';
          final mealType = entry.mealType ?? '';
          final calories = entry.calories?.toString() ?? '';
          final portionSize = entry.portionSize ?? '';
          final tags = entry.tags.join(';');
          final memo = (entry.memo ?? '').replaceAll(',', '，').replaceAll('\n', ' ');
          
          buffer.writeln('$dateStr,$timeStr,"${entry.foodName}",$mealType,$calories,$portionSize,"$tags","$memo"');
        }
        buffer.writeln('');
      }
      
      // 体重データ
      if (includeWeights) {
        buffer.writeln('=== 体重データ ===');
        buffer.writeln('日付,体重(kg)');
        final weights = appData.dailyWeights.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        weights.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        for (final entry in weights) {
          buffer.writeln('${entry.key},${entry.value}');
        }
        buffer.writeln('');
      }
      
      // 体温データ
      if (includeTemperatures) {
        buffer.writeln('=== 体温データ ===');
        buffer.writeln('日付,体温(℃)');
        final temperatures = appData.dailyTemperatures.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        temperatures.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        for (final entry in temperatures) {
          buffer.writeln('${entry.key},${entry.value}');
        }
        buffer.writeln('');
      }
      
      // 体調メモ
      if (includeHealthStatus) {
        buffer.writeln('=== 体調メモ ===');
        buffer.writeln('日付,体調,気持ち,症状,メモ');
        final healthStatuses = appData.dailyHealthStatus.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        healthStatuses.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        for (final entry in healthStatuses) {
          final status = entry.value;
          final condition = status.conditionIcon;
          final mood = status.mood ?? '';
          final symptoms = status.symptoms.join(';');
          final memo = (status.memo ?? '').replaceAll(',', '，').replaceAll('\n', ' ');
          
          buffer.writeln('${entry.key},$condition,$mood,"$symptoms","$memo"');
        }
        buffer.writeln('');
      }
      
      // エコー写真情報
      if (includeEchoPhotos) {
        buffer.writeln('=== エコー写真情報 ===');
        buffer.writeln('日付,妊娠週数,メモ');
        final photos = appData.echoPhotos.where((photo) {
          return photo.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 photo.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        photos.sort((a, b) => a.date.compareTo(b.date));
        
        for (final photo in photos) {
          final dateStr = DateFormat('yyyy-MM-dd').format(photo.date);
          final week = photo.pregnancyWeek?.toString() ?? '';
          final memo = (photo.memo ?? '').replaceAll(',', '，').replaceAll('\n', ' ');
          
          buffer.writeln('$dateStr,$week,"$memo"');
        }
      }
      
      // ファイルに保存
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'pregnancy_food_journal_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.csv';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(buffer.toString());
      
      // デバッグ用：ファイルパスを出力
      if (kDebugMode) {
        debugPrint('CSVファイルを保存しました: ${file.path}');
        debugPrint('ファイルサイズ: ${await file.length()} bytes');
      }
      
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('CSVエクスポートエラー: $e');
      }
      return null;
    }
  }

  /// JSON形式でエクスポート
  Future<String?> exportToJSON({
    required DateTime startDate,
    required DateTime endDate,
    bool includeMeals = true,
    bool includeWeights = true,
    bool includeTemperatures = true,
    bool includeHealthStatus = true,
    bool includeEchoPhotos = true,
  }) async {
    try {
      final data = <String, dynamic>{
        'exportDate': DateTime.now().toIso8601String(),
        'period': {
          'start': startDate.toIso8601String(),
          'end': endDate.toIso8601String(),
        },
      };
      
      // 食事記録
      if (includeMeals) {
        final entries = appData.foodEntries.where((entry) {
          return entry.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 entry.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        entries.sort((a, b) => a.date.compareTo(b.date));
        
        data['meals'] = entries.map((entry) => {
          'date': entry.date.toIso8601String(),
          'mealTime': entry.mealTime?.toIso8601String(),
          'foodName': entry.foodName,
          'mealType': entry.mealType,
          'calories': entry.calories,
          'portionSize': entry.portionSize,
          'tags': entry.tags,
          'memo': entry.memo,
        }).toList();
      }
      
      // 体重データ
      if (includeWeights) {
        final weights = appData.dailyWeights.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        weights.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        data['weights'] = weights.map((entry) => {
          'date': entry.key,
          'weight': entry.value,
        }).toList();
      }
      
      // 体温データ
      if (includeTemperatures) {
        final temperatures = appData.dailyTemperatures.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        temperatures.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        data['temperatures'] = temperatures.map((entry) => {
          'date': entry.key,
          'temperature': entry.value,
        }).toList();
      }
      
      // 体調メモ
      if (includeHealthStatus) {
        final healthStatuses = appData.dailyHealthStatus.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        healthStatuses.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });
        
        data['healthStatus'] = healthStatuses.map((entry) {
          final status = entry.value;
          return {
            'date': entry.key,
            'conditionIcon': status.conditionIcon,
            'mood': status.mood,
            'symptoms': status.symptoms,
            'memo': status.memo,
          };
        }).toList();
      }
      
      // エコー写真情報
      if (includeEchoPhotos) {
        final photos = appData.echoPhotos.where((photo) {
          return photo.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 photo.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        photos.sort((a, b) => a.date.compareTo(b.date));
        
        data['echoPhotos'] = photos.map((photo) => {
          'date': photo.date.toIso8601String(),
          'pregnancyWeek': photo.pregnancyWeek,
          'memo': photo.memo,
        }).toList();
      }
      
      // ファイルに保存
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'pregnancy_food_journal_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.json';
      final file = File('${directory.path}/$fileName');
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data));
      
      // デバッグ用：ファイルパスを出力
      if (kDebugMode) {
        debugPrint('JSONファイルを保存しました: ${file.path}');
        debugPrint('ファイルサイズ: ${await file.length()} bytes');
      }
      
      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('JSONエクスポートエラー: $e');
      }
      return null;
    }
  }

  /// ファイルを共有
  Future<void> shareFile(String filePath, {BuildContext? context}) async {
    try {
      if (kDebugMode) {
        debugPrint('ファイルを共有します: $filePath');
      }
      final file = File(filePath);
      if (await file.exists()) {
        final fileSize = await file.length();
        if (kDebugMode) {
          debugPrint('ファイルが存在します。サイズ: $fileSize bytes');
        }
        
        // ファイル名から拡張子を取得してMIMEタイプを決定
        final fileName = filePath.split('/').last;
        final extension = fileName.split('.').last.toLowerCase();
        String? mimeType;
        if (extension == 'csv') {
          mimeType = 'text/csv';
        } else if (extension == 'json') {
          mimeType = 'application/json';
        } else if (extension == 'pdf') {
          mimeType = 'application/pdf';
        }
        
        // PDFファイルの場合は内容を読み込まない（バイナリファイルのため）
        if (extension != 'pdf') {
          try {
            // テキストファイルの場合のみ内容を確認
            final content = await file.readAsString();
            if (kDebugMode) {
              debugPrint('ファイル内容（最初の100文字）: ${content.substring(0, content.length > 100 ? 100 : content.length)}');
            }
          } catch (e) {
            if (kDebugMode) {
              debugPrint('ファイル内容の読み込みをスキップ: $e');
            }
          }
        } else {
          if (kDebugMode) {
            debugPrint('PDFファイルのため、内容の読み込みをスキップします');
          }
        }
        
        // XFileを作成（MIMEタイプを指定）
        final xFile = XFile(
          filePath,
          mimeType: mimeType,
          name: fileName,
        );
        
        if (kDebugMode) {
          debugPrint('XFileを作成しました: name=${xFile.name}, mimeType=${xFile.mimeType}, path=${xFile.path}');
        }
        
        // iOSでsharePositionOriginを設定（画面中央に配置）
        await Share.shareXFiles(
          [xFile],
          sharePositionOrigin: context != null
              ? _getSharePositionOrigin(context)
              : null,
        );
        if (kDebugMode) {
          debugPrint('共有ダイアログを表示しました');
        }
      } else {
        if (kDebugMode) {
          debugPrint('エラー: ファイルが存在しません: $filePath');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('ファイル共有エラー: $e');
      }
      rethrow;
    }
  }

  /// 共有ボタンの位置を取得（画面中央）
  Rect? _getSharePositionOrigin(BuildContext context) {
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      final position = renderBox.localToGlobal(Offset.zero);
      // 画面中央に配置
      return Rect.fromLTWH(
        position.dx + size.width / 2 - 50,
        position.dy + size.height / 2 - 50,
        100,
        100,
      );
    }
    return null;
  }

  /// PDF形式でエクスポート（グラフ画像を含む）
  Future<String?> exportToPDF({
    required DateTime startDate,
    required DateTime endDate,
    bool includeMeals = true,
    bool includeWeights = true,
    bool includeTemperatures = true,
    bool includeHealthStatus = true,
    bool includeEchoPhotos = true,
    List<Uint8List>? chartImages, // グラフ画像のリスト（順序: [0]体重, [1]体温, [2]栄養バランス, [3]円グラフ, [4]記録回数）
    List<Uint8List?>? chartImagesWithNulls, // nullを含むグラフ画像のリスト（インデックスを保持）
  }) async {
    try {
      if (kDebugMode) {
        debugPrint('PDFエクスポート開始: 期間 ${DateFormat('yyyy-MM-dd').format(startDate)} 〜 ${DateFormat('yyyy-MM-dd').format(endDate)}');
        debugPrint('PDFエクスポート: includeMeals=$includeMeals, includeWeights=$includeWeights');
      }
      
      // 日本語フォントを読み込む
      final fontData = await rootBundle.load('assets/fonts/NotoSansJP-Regular.ttf');
      final ttf = pw.Font.ttf(fontData);
      
      // 絵文字フォントを読み込む（存在する場合）
      pw.Font? emojiFont;
      try {
        final emojiFontData = await rootBundle.load('assets/fonts/NotoColorEmoji.ttf');
        emojiFont = pw.Font.ttf(emojiFontData);
        if (kDebugMode) {
          debugPrint('絵文字フォントを読み込みました');
        }
      } catch (e) {
        // 絵文字フォントが存在しない場合はnullのまま
        if (kDebugMode) {
          debugPrint('絵文字フォントが見つかりませんでした: $e');
        }
      }
      
      // ロゴ画像を読み込む
      final headerLogoData = await rootBundle.load('assets/images/header_logo01.png');
      final headerLogoImage = pw.MemoryImage(headerLogoData.buffer.asUint8List());
      
      final footerPenguinData = await rootBundle.load('assets/images/footer_penguin01.png');
      final footerPenguinImage = pw.MemoryImage(footerPenguinData.buffer.asUint8List());
      
      final pdf = pw.Document();
      final dateFormat = DateFormat('yyyy-MM-dd');
      final dateTimeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');
      
      // フッターウィジェット（各ページの右下にペンギン画像を表示）
      pw.Widget Function(pw.Context) buildFooter = (pw.Context context) {
        return pw.Container(
          alignment: pw.Alignment.bottomRight,
          padding: const pw.EdgeInsets.only(bottom: 10, right: 10),
          child: pw.Image(
            footerPenguinImage,
            width: 40,
            height: 40,
          ),
        );
      };

      // タイトルページ
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          footer: buildFooter,
          build: (pw.Context context) {
            return [
              pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  children: [
                    pw.Image(
                      headerLogoImage,
                      width: 200,
                      height: 60,
                    ),
                    pw.SizedBox(height: 20),
                    pw.Text(
                      'データエクスポートレポート',
                      style: pw.TextStyle(fontSize: 18, font: ttf),
                    ),
                    pw.SizedBox(height: 40),
                    pw.Text(
                      'エクスポート日時: ${dateTimeFormat.format(DateTime.now())}',
                      style: pw.TextStyle(fontSize: 12, font: ttf),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      '期間: ${dateFormat.format(startDate)} 〜 ${dateFormat.format(endDate)}',
                      style: pw.TextStyle(fontSize: 12, font: ttf),
                    ),
                    pw.SizedBox(height: 30),
                    pw.Text(
                      'このレポートは、妊娠中の日々の食事や体調を記録したまとめです。',
                      style: pw.TextStyle(fontSize: 12, font: ttf),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 10),
                    pw.Text(
                      '食事や体重、体調の変化を振り返る際の参考としてご利用ください。',
                      style: pw.TextStyle(fontSize: 12, font: ttf),
                      textAlign: pw.TextAlign.center,
                    ),
                    pw.SizedBox(height: 20),
                    pw.Text(
                      '忙しい毎日の中で残した記録が、\nあなた自身を振り返る手がかりになりますように。',
                      style: pw.TextStyle(fontSize: 12, font: ttf),
                      textAlign: pw.TextAlign.center,
                    ),
                  ],
                ),
              ),
            ];
          },
        ),
      );

      // 食事記録ページ
      if (includeMeals) {
        if (kDebugMode) {
          debugPrint('PDFエクスポート: 食事記録の取得を開始...');
          debugPrint('PDFエクスポート: 全食事記録数 ${appData.foodEntries.length}件');
          debugPrint('PDFエクスポート: 期間 ${dateFormat.format(startDate)} 〜 ${dateFormat.format(endDate)}');
        }
        
        final entries = appData.foodEntries.where((entry) {
          return entry.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 entry.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        entries.sort((a, b) => a.date.compareTo(b.date));

        if (kDebugMode) {
          debugPrint('PDFエクスポート: フィルタ後の食事記録 ${entries.length}件');
        }

        if (entries.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                final List<pw.Widget> widgets = [
                  pw.Header(
                    level: 0,
                    child: pw.Text('食事記録', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    children: [
                      // ヘッダー行
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('日付', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('時刻', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('食べたもの', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('カロリー', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                        ],
                      ),
                      // データ行（最大50件まで）
                      ...entries.take(50).map((entry) {
                        final dateStr = dateFormat.format(entry.date);
                        final timeStr = entry.mealTime != null 
                            ? DateFormat('HH:mm').format(entry.mealTime!)
                            : '';
                        final calories = entry.calories?.toString() ?? '-';
                        
                        return pw.TableRow(
                          children: [
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(dateStr, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(timeStr, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.foodName, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(calories, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                  if (entries.length > 50)
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(top: 10),
                      child: pw.Text(
                        '※ 表示は最初の50件です。全${entries.length}件のデータが含まれています。',
                        style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700, font: ttf),
                      ),
                    ),
                ];

                return widgets;
              },
            ),
          );
        } else {
          // データがない場合のメッセージ
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('食事記録', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    '指定期間内に食事記録がありません。',
                    style: pw.TextStyle(fontSize: 12, font: ttf),
                  ),
                ];
              },
            ),
          );
        }
        
        // 食事記録の後に栄養バランスグラフを追加
        if (chartImagesWithNulls != null && chartImagesWithNulls.length > 2 && chartImagesWithNulls[2] != null) {
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              build: (pw.Context context) {
                return pw.Stack(
                  children: [
                    pw.Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.only(bottom: 10),
                        child: pw.Text(
                          '栄養バランス',
                          style: pw.TextStyle(fontSize: 16, font: ttf, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ),
                    pw.Positioned(
                      top: 30,
                      left: 100, // 右にずらすために左マージンを追加
                      right: 0,
                      bottom: 50,
                      child: pw.Image(
                        pw.MemoryImage(chartImagesWithNulls[2]!),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                    pw.Positioned(
                      bottom: 10,
                      right: 10,
                      child: pw.Image(
                        footerPenguinImage,
                        width: 40,
                        height: 40,
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        }
      }

      // 統計情報ページを追加
      if (includeMeals) {
        final entries = appData.foodEntries.where((entry) {
          return entry.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 entry.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        
        if (kDebugMode) {
          debugPrint('PDFエクスポート: 統計情報用の食事記録 ${entries.length}件');
        }
        
        if (entries.isNotEmpty) {
          // 平均カロリーを計算（アプリ画面と同じ方法：日ごとのカロリー合計の平均）
          final Map<DateTime, double> dailyCalories = {};
          for (final entry in entries) {
            final date = DateTime(entry.date.year, entry.date.month, entry.date.day);
            if (entry.calories != null) {
              dailyCalories[date] = (dailyCalories[date] ?? 0) + entry.calories!;
            }
          }
          final averageCalories = dailyCalories.isEmpty 
              ? 0.0 
              : dailyCalories.values.reduce((a, b) => a + b) / dailyCalories.length;
          
          // タグ統計
          final tagCounts = <String, int>{};
          for (final entry in entries) {
            for (final tag in entry.tags) {
              tagCounts[tag] = (tagCounts[tag] ?? 0) + 1;
            }
          }
          
          // 統計情報、記録回数グラフ、タグ別統計を1ページにまとめる
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                final widgets = <pw.Widget>[
                  pw.Header(
                    level: 0,
                    child: pw.Text('統計情報', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    '記録数: ${entries.length}件',
                    style: pw.TextStyle(fontSize: 12, font: ttf),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    '平均カロリー: ${averageCalories.toStringAsFixed(1)}kcal',
                    style: pw.TextStyle(fontSize: 12, font: ttf),
                  ),
                ];
                
                // 記録回数グラフを追加
                if (chartImagesWithNulls != null && chartImagesWithNulls.length > 4 && chartImagesWithNulls[4] != null) {
                  widgets.addAll([
                    pw.SizedBox(height: 16),
                    pw.Header(
                      level: 1,
                      child: pw.Text('記録回数', style: pw.TextStyle(fontSize: 14, font: ttf, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Center(
                      child: pw.Container(
                        constraints: const pw.BoxConstraints(
                          maxWidth: 400,
                          maxHeight: 200,
                        ),
                        child: pw.Image(
                          pw.MemoryImage(chartImagesWithNulls[4]!),
                          fit: pw.BoxFit.contain,
                        ),
                      ),
                    ),
                  ]);
                }
                
                // タグ別統計を追加
                if (tagCounts.isNotEmpty) {
                  widgets.addAll([
                    pw.SizedBox(height: 16),
                    pw.Header(
                      level: 1,
                      child: pw.Text('タグ別統計', style: pw.TextStyle(fontSize: 14, font: ttf)),
                    ),
                    pw.SizedBox(height: 8),
                    // タグ別統計を2列で表示（色サンプル付き）
                    pw.Wrap(
                      spacing: 16,
                      runSpacing: 8,
                      children: tagCounts.entries.map((entry) {
                        // タグの色を取得
                        final tagColor = _getTagColorForPDF(entry.key);
                        return pw.Container(
                          width: 220, // 2列レイアウト
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Row(
                                mainAxisSize: pw.MainAxisSize.min,
                                children: [
                                  pw.Container(
                                    width: 12,
                                    height: 12,
                                    decoration: pw.BoxDecoration(
                                      color: tagColor,
                                      shape: pw.BoxShape.circle,
                                    ),
                                  ),
                                  pw.SizedBox(width: 6),
                                  pw.Text(entry.key, style: pw.TextStyle(fontSize: 11, font: ttf)),
                                ],
                              ),
                              pw.Text('${entry.value}回', style: pw.TextStyle(fontSize: 11, font: ttf)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ]);
                }
                
                return widgets;
              },
            ),
          );
          
          // 円グラフを追加（色の詳細付き）
          final pieChartImage = chartImagesWithNulls != null && chartImagesWithNulls.length > 3 ? chartImagesWithNulls[3] : null;
          if (pieChartImage != null) {
            // タグ統計から色情報を取得
            final tagPercentages = <String, double>{};
            final totalTags = tagCounts.values.fold<int>(0, (sum, count) => sum + count);
            if (totalTags > 0) {
              for (final entry in tagCounts.entries) {
                tagPercentages[entry.key] = (entry.value / totalTags) * 100;
              }
            }
            
            pdf.addPage(
              pw.MultiPage(
                pageFormat: PdfPageFormat.a4,
                margin: const pw.EdgeInsets.all(40),
                footer: buildFooter,
                build: (pw.Context context) {
                  return [
                    pw.Header(
                      level: 0,
                      child: pw.Text('食材カテゴリの統計', style: pw.TextStyle(fontSize: 18, font: ttf, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 20),
                    pw.Image(
                      pw.MemoryImage(pieChartImage),
                      fit: pw.BoxFit.contain,
                    ),
                    pw.SizedBox(height: 20),
                    pw.Header(
                      level: 1,
                      child: pw.Text('色の詳細', style: pw.TextStyle(fontSize: 14, font: ttf, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 10),
                    // 色の詳細を2列で表示
                    pw.Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: tagPercentages.entries.map((entry) {
                        // タグの色を取得（簡易版）
                        final colorMap = {
                          '肉': PdfColors.red,
                          '魚': PdfColors.blue,
                          '野菜': PdfColors.green,
                          '炭水化物': PdfColors.orange,
                          '乳製品': PdfColors.purple,
                          '果物': PdfColors.pink,
                          '豆類': PdfColors.brown,
                          '卵': PdfColors.yellow700,
                        };
                        final color = colorMap[entry.key] ?? PdfColors.grey;
                        
                        return pw.Container(
                          width: 200, // 固定幅で2列レイアウト
                          child: pw.Row(
                            children: [
                              pw.Container(
                                width: 12,
                                height: 12,
                                decoration: pw.BoxDecoration(
                                  color: color,
                                  shape: pw.BoxShape.circle,
                                ),
                              ),
                              pw.SizedBox(width: 6),
                              pw.Expanded(
                                child: pw.Text(
                                  '${entry.key}: ${entry.value.toStringAsFixed(1)}%',
                                  style: pw.TextStyle(fontSize: 12, font: ttf),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ];
                },
              ),
            );
          }
        } else {
          // データがない場合のメッセージ
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('統計情報', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    '指定期間内にデータがありません。',
                    style: pw.TextStyle(fontSize: 12, font: ttf),
                  ),
                ];
              },
            ),
          );
        }
      }

      // 体重データページ
      if (includeWeights) {
        final weights = appData.dailyWeights.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        weights.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });

        if (kDebugMode) {
          debugPrint('PDFエクスポート: 体重データ ${weights.length}件');
        }

        if (weights.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('体重データ', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('日付', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('体重(kg)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                        ],
                      ),
                      ...weights.map((entry) {
                        return pw.TableRow(
                          children: [
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.key, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.value.toStringAsFixed(1), style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ];
              },
            ),
          );
        } else {
          // データがない場合のメッセージ
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('統計情報', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    '指定期間内にデータがありません。',
                    style: pw.TextStyle(fontSize: 12, font: ttf),
                  ),
                ];
              },
            ),
          );
        }
      }

      // 体温データページ
      if (includeTemperatures) {
        final temperatures = appData.dailyTemperatures.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        temperatures.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });

        if (kDebugMode) {
          debugPrint('PDFエクスポート: 体温データ ${temperatures.length}件');
        }

        if (temperatures.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('体温データ', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('日付', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('体温(℃)', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                        ],
                      ),
                      ...temperatures.map((entry) {
                        return pw.TableRow(
                          children: [
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.key, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.value.toStringAsFixed(1), style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ];
              },
            ),
          );
        }
      }
      
      // 体重グラフと体温グラフを1ページに追加（体重データと体温データの後）
      if (chartImagesWithNulls != null) {
        if (kDebugMode) {
          debugPrint('体重グラフのチェック: chartImagesWithNulls.length=${chartImagesWithNulls.length}');
          if (chartImagesWithNulls.length > 0) {
            debugPrint('体重グラフ[0]: ${chartImagesWithNulls[0] != null ? "あり (${chartImagesWithNulls[0]!.length} bytes)" : "null"}');
          }
          if (chartImagesWithNulls.length > 1) {
            debugPrint('体温グラフ[1]: ${chartImagesWithNulls[1] != null ? "あり (${chartImagesWithNulls[1]!.length} bytes)" : "null"}');
          }
        }
        
        final hasWeightChart = chartImagesWithNulls.length > 0 && chartImagesWithNulls[0] != null;
        final hasTemperatureChart = chartImagesWithNulls.length > 1 && chartImagesWithNulls[1] != null;
        
        if (hasWeightChart || hasTemperatureChart) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                final widgets = <pw.Widget>[];
                
                if (hasWeightChart) {
                  widgets.addAll([
                    pw.Header(
                      level: 0,
                      child: pw.Text('体重グラフ', style: pw.TextStyle(fontSize: 16, font: ttf, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Center(
                      child: pw.Container(
                        constraints: const pw.BoxConstraints(
                          maxWidth: 540, // 20%大きく（450 * 1.2）
                          maxHeight: 240, // 20%大きく（200 * 1.2）
                        ),
                        child: pw.Image(
                          pw.MemoryImage(chartImagesWithNulls[0]!),
                          fit: pw.BoxFit.contain,
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 20),
                  ]);
                }
                
                if (hasTemperatureChart) {
                  widgets.addAll([
                    pw.Header(
                      level: 0,
                      child: pw.Text('体温グラフ', style: pw.TextStyle(fontSize: 16, font: ttf, fontWeight: pw.FontWeight.bold)),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Center(
                      child: pw.Container(
                        constraints: const pw.BoxConstraints(
                          maxWidth: 540, // 20%大きく（450 * 1.2）
                          maxHeight: 240, // 20%大きく（200 * 1.2）
                        ),
                        child: pw.Image(
                          pw.MemoryImage(chartImagesWithNulls[1]!),
                          fit: pw.BoxFit.contain,
                        ),
                      ),
                    ),
                  ]);
                }
                
                return widgets;
              },
            ),
          );
        } else {
          if (kDebugMode) {
            debugPrint('体重グラフと体温グラフがnullのため、PDFに追加しません');
          }
        }
      } else {
        if (kDebugMode) {
          debugPrint('chartImagesWithNullsがnullのため、体重グラフと体温グラフを追加しません');
        }
      }

      // 体調データページ
      if (includeHealthStatus) {
        final healthStatuses = appData.dailyHealthStatus.entries.where((entry) {
          try {
            final date = DateTime.parse(entry.key);
            return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                   date.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        }).toList();
        healthStatuses.sort((a, b) {
          try {
            final dateA = DateTime.parse(a.key);
            final dateB = DateTime.parse(b.key);
            return dateA.compareTo(dateB);
          } catch (e) {
            return a.key.compareTo(b.key);
          }
        });

        if (kDebugMode) {
          debugPrint('PDFエクスポート: 体調データ ${healthStatuses.length}件');
        }

        if (healthStatuses.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('体調データ', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Table(
                    border: pw.TableBorder.all(),
                    children: [
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('日付', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('体調', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('気持ち', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text('症状', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, font: ttf)),
                          ),
                        ],
                      ),
                      ...healthStatuses.map((entry) {
                        final status = entry.value;
                        
                        // 体調アイコンの色を取得
                        PdfColor conditionColor = PdfColors.grey;
                        String conditionText = status.conditionIcon ?? '-';
                        if (status.conditionIcon == '元気') {
                          conditionColor = PdfColors.green;
                          conditionText = '● 元気';
                        } else if (status.conditionIcon == 'まあまあ') {
                          conditionColor = PdfColors.orange;
                          conditionText = '● まあまあ';
                        } else if (status.conditionIcon == 'つらい') {
                          conditionColor = PdfColors.red;
                          conditionText = '● つらい';
                        }
                        
                        // 気持ちの色とハート記号を取得
                        PdfColor moodColor = PdfColors.grey;
                        String moodText = status.mood ?? '-';
                        String heartEmoji = '';
                        
                        // 実際の気持ちの値に応じて色とハート記号を設定
                        if (status.mood == 'ニコニコ') {
                          moodColor = PdfColor.fromInt(0xFFFF69B4); // ピンク色
                          heartEmoji = '\u2764'; // 赤いハート（Variation Selectorなしで互換性向上）
                        } else if (status.mood == 'スッキリ') {
                          moodColor = PdfColor.fromInt(0xFF32CD32); // 緑色
                          heartEmoji = '💚'; // 緑のハート
                        } else if (status.mood == 'シクシク') {
                          moodColor = PdfColor.fromInt(0xFF4169E1); // 青色
                          heartEmoji = '💙'; // 青いハート
                        } else if (status.mood == 'モヤモヤ') {
                          moodColor = PdfColor.fromInt(0xFF9370DB); // 紫色
                          heartEmoji = '💜'; // 紫のハート
                        } else if (status.mood == '明るい') {
                          moodColor = PdfColor.fromInt(0xFFFF69B4); // ピンク色（後方互換性）
                          heartEmoji = '\u2764'; // 赤いハート（Variation Selectorなしで互換性向上）
                        } else if (status.mood == '普通') {
                          moodColor = PdfColors.grey;
                          heartEmoji = '🤍'; // 白いハート
                        } else if (status.mood == '悲しい' || status.mood == '落ち込んでいる') {
                          moodColor = PdfColor.fromInt(0xFF4169E1); // 青色（後方互換性）
                          heartEmoji = '💙'; // 青いハート
                        }
                        
                        // ハート記号をテキストに追加（絵文字フォントがあれば）
                        final moodDisplayText = emojiFont != null && heartEmoji.isNotEmpty
                            ? '$heartEmoji $moodText'
                            : moodText;
                        
                        if (kDebugMode) {
                          debugPrint('気持ちの色設定: mood=${status.mood}, moodColor=$moodColor, heartEmoji=$heartEmoji');
                        }
                        
                        return pw.TableRow(
                          children: [
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(entry.key, style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(
                                conditionText,
                                style: pw.TextStyle(fontSize: 10, font: ttf, color: conditionColor),
                              ),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(
                                moodDisplayText,
                                style: emojiFont != null && heartEmoji.isNotEmpty
                                    ? pw.TextStyle(
                                        fontSize: 10,
                                        font: ttf,
                                        color: moodColor,
                                        fontFallback: [emojiFont],
                                      )
                                    : pw.TextStyle(
                                        fontSize: 10,
                                        font: ttf,
                                        color: moodColor,
                                      ),
                              ),
                            ),
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(8),
                              child: pw.Text(status.symptoms.join(', '), style: pw.TextStyle(fontSize: 10, font: ttf)),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ];
              },
            ),
          );
          
          // 体調メモを追加（memoのみ）
          final healthMemos = <MapEntry<String, String>>[];
          for (final entry in healthStatuses) {
            final status = entry.value;
            if (status.memo != null && status.memo!.isNotEmpty) {
              healthMemos.add(MapEntry(entry.key, status.memo!));
            }
          }
          
          if (healthMemos.isNotEmpty) {
            pdf.addPage(
              pw.MultiPage(
                pageFormat: PdfPageFormat.a4,
                margin: const pw.EdgeInsets.all(40),
                footer: buildFooter,
                build: (pw.Context context) {
                  return [
                    pw.Header(
                      level: 0,
                      child: pw.Text('体調メモ', style: pw.TextStyle(fontSize: 18, font: ttf)),
                    ),
                    pw.SizedBox(height: 20),
                    ...healthMemos.map((entry) {
                      return pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            entry.key,
                            style: pw.TextStyle(
                              fontSize: 12,
                              font: ttf,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue700,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            emojiFont != null ? entry.value : _removeEmojis(entry.value), // 絵文字フォントがあれば表示、なければ削除
                            style: emojiFont != null
                                ? pw.TextStyle(
                                    fontSize: 14,
                                    font: ttf,
                                    fontFallback: [emojiFont],
                                  )
                                : pw.TextStyle(
                                    fontSize: 14,
                                    font: ttf,
                                  ),
                          ),
                          pw.SizedBox(height: 16),
                        ],
                      );
                    }),
                  ];
                },
              ),
            );
          }
        }
      }

      // エコー写真情報ページ
      if (includeEchoPhotos) {
        final photos = appData.echoPhotos.where((photo) {
          return photo.date.isAfter(startDate.subtract(const Duration(days: 1))) &&
                 photo.date.isBefore(endDate.add(const Duration(days: 1)));
        }).toList();
        photos.sort((a, b) => a.date.compareTo(b.date));

        if (kDebugMode) {
          debugPrint('PDFエクスポート: エコー写真情報 ${photos.length}件');
        }

        if (photos.isNotEmpty) {
          // エコー写真を事前に読み込む（画像サイズも取得）
          final photoImages = <String, pw.MemoryImage>{};
          final photoSizes = <String, Map<String, double>>{}; // id -> {width, height}
          
          for (final photo in photos) {
            try {
              final photoFile = File(photo.photoPath);
              if (await photoFile.exists()) {
                final photoBytes = await photoFile.readAsBytes();
                photoImages[photo.id] = pw.MemoryImage(photoBytes);
                
                // 画像サイズを取得（簡易版：デコードしてサイズを取得）
                try {
                  final codec = await ui.instantiateImageCodec(photoBytes);
                  final frame = await codec.getNextFrame();
                  final image = frame.image;
                  final width = image.width.toDouble();
                  final height = image.height.toDouble();
                  photoSizes[photo.id] = {'width': width, 'height': height};
                  image.dispose();
                } catch (e) {
                  // 画像サイズの取得に失敗した場合はデフォルト値を使用
                  photoSizes[photo.id] = {'width': 200, 'height': 200};
                }
              }
            } catch (e) {
              if (kDebugMode) {
                debugPrint('エコー写真の読み込みエラー: $e');
              }
            }
          }
          
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(40),
              footer: buildFooter,
              build: (pw.Context context) {
                return [
                  pw.Header(
                    level: 0,
                    child: pw.Text('エコー写真情報', style: pw.TextStyle(fontSize: 18, font: ttf)),
                  ),
                  pw.SizedBox(height: 20),
                  ...photos.map((photo) {
                    final dateStr = dateFormat.format(photo.date);
                    final week = photo.pregnancyWeek?.toString() ?? '-';
                    final memo = photo.memo ?? '';
                    final photoImage = photoImages[photo.id];
                    final size = photoSizes[photo.id];
                    
                    return pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            if (photoImage != null && size != null) ...[
                              // 元の縦横比を保ちながら、最大200x200に収める
                              _buildPhotoWithAspectRatio(photoImage, size['width']!, size['height']!),
                              pw.SizedBox(width: 16),
                            ] else if (photoImage != null) ...[
                              // サイズ情報がない場合はデフォルトサイズ
                              pw.Container(
                                constraints: const pw.BoxConstraints(
                                  maxWidth: 200,
                                  maxHeight: 200,
                                ),
                                child: pw.Image(photoImage, fit: pw.BoxFit.contain),
                              ),
                              pw.SizedBox(width: 16),
                            ],
                            pw.Expanded(
                              child: pw.Column(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Text(
                                    '日付: $dateStr',
                                    style: pw.TextStyle(fontSize: 12, font: ttf, fontWeight: pw.FontWeight.bold),
                                  ),
                                  if (week != '-') ...[
                                    pw.SizedBox(height: 4),
                                    pw.Text(
                                      '妊娠週数: ${week}週',
                                      style: pw.TextStyle(fontSize: 11, font: ttf),
                                    ),
                                  ],
                                  if (memo.isNotEmpty) ...[
                                    pw.SizedBox(height: 4),
                                    pw.Text(
                                      'メモ: $memo',
                                      style: pw.TextStyle(fontSize: 11, font: ttf),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 20),
                        pw.Divider(),
                        pw.SizedBox(height: 20),
                      ],
                    );
                  }),
                ];
              },
            ),
          );
        }
      }

      // グラフ画像は既に適切な位置に追加済み（食事記録の後、タグ統計の後、体重データの後、体温データの後）
      // ここでは追加の処理は不要

      // ファイルに保存
      final directory = await getApplicationDocumentsDirectory();
      final fileName = 'pregnancy_food_journal_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf';
      final file = File('${directory.path}/$fileName');
      
      // PDF生成を実行（タイムアウト付き）
      if (kDebugMode) {
        debugPrint('PDF生成を開始します...');
      }
      
      Uint8List bytes;
      try {
        // PDF生成にタイムアウトを設定（60秒）
        bytes = await pdf.save().timeout(
          const Duration(seconds: 60),
          onTimeout: () {
            if (kDebugMode) {
              debugPrint('PDF生成タイムアウト: 60秒経過');
            }
            throw TimeoutException('PDF生成がタイムアウトしました。データ量が多い可能性があります。');
          },
        );
        if (kDebugMode) {
          debugPrint('PDF生成完了: ${bytes.length} bytes');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('PDF生成エラー: $e');
          debugPrint('エラータイプ: ${e.runtimeType}');
        }
        rethrow;
      }
      
      if (kDebugMode) {
        debugPrint('ファイルに書き込みを開始します...');
      }
      await file.writeAsBytes(bytes);
      if (kDebugMode) {
        debugPrint('ファイル書き込み完了: ${file.path}');
      }

      if (kDebugMode) {
        debugPrint('PDFファイルを保存しました: ${file.path}');
        debugPrint('ファイルサイズ: ${await file.length()} bytes');
      }

      return file.path;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('PDFエクスポートエラー: $e');
      }
      return null;
    }
  }
  
  // エコー写真を縦横比を保って表示するヘルパーメソッド
  pw.Widget _buildPhotoWithAspectRatio(pw.MemoryImage image, double originalWidth, double originalHeight) {
    const double maxSize = 200.0;
    double width = originalWidth;
    double height = originalHeight;
    
    // 縦横比を保ちながら最大サイズに収める
    if (width > maxSize || height > maxSize) {
      final ratio = width / height;
      if (width > height) {
        width = maxSize;
        height = maxSize / ratio;
      } else {
        height = maxSize;
        width = maxSize * ratio;
      }
    }
    
    return pw.Container(
      width: width,
      height: height,
      child: pw.Image(image, fit: pw.BoxFit.contain),
    );
  }
  
  // タグの色を取得（PDF用）
  PdfColor _getTagColorForPDF(String tag) {
    final colorMap = {
      '肉': PdfColors.red,
      '魚': PdfColors.blue,
      '野菜': PdfColors.green,
      '炭水化物': PdfColors.orange,
      '乳製品': PdfColors.purple,
      '果物': PdfColors.pink,
      '豆類': PdfColors.brown,
      '卵': PdfColors.yellow700,
    };
    return colorMap[tag] ?? PdfColors.grey;
  }
  
  // 絵文字を削除するヘルパーメソッド
  String _removeEmojis(String text) {
    // 絵文字のUnicode範囲を削除
    // 基本的な絵文字範囲: U+1F300-U+1F9FF, U+2600-U+26FF, U+2700-U+27BF, U+FE00-U+FE0F, U+200D
    return text.replaceAll(RegExp(
      r'[\u{1F300}-\u{1F9FF}]|[\u{2600}-\u{26FF}]|[\u{2700}-\u{27BF}]|[\u{FE00}-\u{FE0F}]|\u{200D}',
      unicode: true,
    ), '');
  }
}

