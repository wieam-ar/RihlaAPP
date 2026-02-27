import 'package:flutter/material.dart';

class AlarmModel {
  final String id;
  final String label;
  final TimeOfDay time;
  final bool isEnabled;
  final List<bool> days; // 7 values (Mon → Sun)

  // ================= CONSTRUCTOR =================
  AlarmModel({
    required this.id,
    required this.label,
    required this.time,
    this.isEnabled = true,
    List<bool>? days,
  }) : days = (days != null && days.length == 7)
            ? List<bool>.from(days)
            : List<bool>.filled(7, false);

  // ================= ACTIVE DAYS LABEL =================
  String get activeDaysLabel {
    if (days.length != 7) return 'Once';

    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    final active = <String>[];
    for (int i = 0; i < 7; i++) {
      if (days[i]) active.add(names[i]);
    }

    if (active.isEmpty) return 'Once';
    if (active.length == 7) return 'Every day';
    if (active.length == 5 && !days[5] && !days[6]) return 'Weekdays';
    if (active.length == 2 && days[5] && days[6]) return 'Weekend';

    return active.join(' • ');
  }

  // ================= JSON SERIALIZATION =================
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'label': label,
      'hour': time.hour,
      'minute': time.minute,
      'isEnabled': isEnabled,
      'days': days,
    };
  }

  factory AlarmModel.fromJson(Map<String, dynamic> json) {
    return AlarmModel(
      id: json['id'] ?? '',
      label: json['label'] ?? '',
      time: TimeOfDay(
        hour: json['hour'] ?? 0,
        minute: json['minute'] ?? 0,
      ),
      isEnabled: json['isEnabled'] ?? true,
      days: json['days'] != null
          ? List<bool>.from(json['days'])
          : List<bool>.filled(7, false),
    );
  }

  // ================= COPY WITH =================
  AlarmModel copyWith({
    String? id,
    String? label,
    TimeOfDay? time,
    bool? isEnabled,
    List<bool>? days,
  }) {
    return AlarmModel(
      id: id ?? this.id,
      label: label ?? this.label,
      time: time ?? this.time,
      isEnabled: isEnabled ?? this.isEnabled,
      days: days ?? this.days,
    );
  }
}