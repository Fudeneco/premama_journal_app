import 'package:flutter/material.dart';

class PrenatalCheckup {
  final String id;
  final DateTime date;
  final TimeOfDay? time;
  final String title;
  final String? memo;
  final String? location;
  final bool reminderEnabled;
  final int reminderMinutesBefore; // 何分前に通知するか（例：60分前、30分前）

  PrenatalCheckup({
    required this.id,
    required this.date,
    this.time,
    required this.title,
    this.memo,
    this.location,
    this.reminderEnabled = true,
    this.reminderMinutesBefore = 60, // デフォルトは1時間前
  });

  // JSONから変換
  factory PrenatalCheckup.fromJson(Map<String, dynamic> json) {
    return PrenatalCheckup(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      time: json['time'] != null
          ? TimeOfDay(
              hour: int.parse(json['time'].split(':')[0]),
              minute: int.parse(json['time'].split(':')[1]),
            )
          : null,
      title: json['title'] as String,
      memo: json['memo'] as String?,
      location: json['location'] as String?,
      reminderEnabled: (json['reminder_enabled'] as int? ?? 1) == 1,
      reminderMinutesBefore: json['reminder_minutes_before'] as int? ?? 60,
    );
  }

  // JSONに変換
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'time': time != null ? '${time!.hour.toString().padLeft(2, '0')}:${time!.minute.toString().padLeft(2, '0')}' : null,
      'title': title,
      'memo': memo,
      'location': location,
      'reminder_enabled': reminderEnabled ? 1 : 0,
      'reminder_minutes_before': reminderMinutesBefore,
    };
  }

  // コピーを作成
  PrenatalCheckup copyWith({
    String? id,
    DateTime? date,
    TimeOfDay? time,
    String? title,
    String? memo,
    String? location,
    bool? reminderEnabled,
    int? reminderMinutesBefore,
  }) {
    return PrenatalCheckup(
      id: id ?? this.id,
      date: date ?? this.date,
      time: time ?? this.time,
      title: title ?? this.title,
      memo: memo ?? this.memo,
      location: location ?? this.location,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderMinutesBefore: reminderMinutesBefore ?? this.reminderMinutesBefore,
    );
  }
}

