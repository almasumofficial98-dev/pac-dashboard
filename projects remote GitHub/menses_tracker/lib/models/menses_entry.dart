import 'package:flutter/foundation.dart';

/// Optional menstrual flow intensity stored locally for a logged day.
enum FlowLevel {
  none('none', 'None'),
  spotting('spotting', 'Spotting'),
  light('light', 'Light'),
  medium('medium', 'Medium'),
  heavy('heavy', 'Heavy');

  const FlowLevel(this.storageKey, this.label);

  final String storageKey;
  final String label;

  static FlowLevel fromStorageKey(String? raw) {
    for (final level in FlowLevel.values) {
      if (level.storageKey == raw) return level;
    }
    return FlowLevel.medium;
  }
}

/// Normalizes a [DateTime] to local midnight so date comparisons stay stable.
DateTime normalizeDate(DateTime date) => DateTime(date.year, date.month, date.day);

/// Formats a date as a sortable ISO calendar key (`YYYY-MM-DD`).
String formatDateKey(DateTime date) {
  final normalized = normalizeDate(date);
  final y = normalized.year.toString().padLeft(4, '0');
  final m = normalized.month.toString().padLeft(2, '0');
  final d = normalized.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a `YYYY-MM-DD` key back into a local midnight [DateTime].
DateTime parseDateKey(String key) {
  final parts = key.split('-');
  if (parts.length != 3) {
    throw FormatException('Invalid date key format: $key');
  }
  return DateTime(
    int.parse(parts[0]),
    int.parse(parts[1]),
    int.parse(parts[2]),
  );
}

/// Represents one locally stored menses/note log entry for a calendar date.
@immutable
class MensesEntry {
  MensesEntry({
    this.id,
    required DateTime date,
    required this.isPeriod,
    required FlowLevel flow,
    this.note = '',
    DateTime? updatedAt,
  })  : date = normalizeDate(date),
        flow = isPeriod ? (flow == FlowLevel.none ? FlowLevel.medium : flow) : FlowLevel.none,
        updatedAt = updatedAt ?? DateTime.now();

  final int? id;
  final DateTime date;
  final bool isPeriod;
  final FlowLevel flow;
  final String note;
  final DateTime updatedAt;

  String get dateKey => formatDateKey(date);
  bool get hasNote => note.trim().isNotEmpty;

  MensesEntry copyWith({
    int? id,
    DateTime? date,
    bool? isPeriod,
    FlowLevel? flow,
    String? note,
    DateTime? updatedAt,
  }) {
    return MensesEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      isPeriod: isPeriod ?? this.isPeriod,
      flow: flow ?? this.flow,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'date_key': dateKey,
      'is_period': isPeriod ? 1 : 0,
      'flow': flow.storageKey,
      'note': note.trim(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MensesEntry.fromMap(Map<String, Object?> map) {
    final isPeriod = (map['is_period'] as int? ?? 0) == 1;
    return MensesEntry(
      id: map['id'] as int?,
      date: parseDateKey(map['date_key'] as String),
      isPeriod: isPeriod,
      flow: FlowLevel.fromStorageKey(map['flow'] as String?),
      note: (map['note'] as String?) ?? '',
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
