import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Explicit bleeding marker for a logged day.
enum BleedingTag {
  none('none', 'No bleeding', 'None'),
  start('start', 'Start of bleeding', 'Start'),
  ongoing('ongoing', 'Ongoing bleeding', 'Bleeding'),
  end('end', 'End of bleeding', 'End');

  const BleedingTag(this.storageKey, this.label, this.shortLabel);

  final String storageKey;
  final String label;
  final String shortLabel;

  bool get isBleeding => this != BleedingTag.none;

  static BleedingTag fromStorageKey(String? raw, {required bool fallbackIsPeriod}) {
    for (final tag in BleedingTag.values) {
      if (tag.storageKey == raw) return tag;
    }
    return fallbackIsPeriod ? BleedingTag.ongoing : BleedingTag.none;
  }
}

/// Optional menstrual flow intensity stored locally for a bleeding day.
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

/// Common symptoms that can be tracked on bleeding or non-bleeding days.
const List<String> kSymptomOptions = <String>[
  'Cramps',
  'Pelvic pain',
  'Spotting',
  'Bloating',
  'Headache',
  'Fatigue',
  'Backache',
  'Tender breasts',
  'Nausea',
  'Acne',
];

/// Common mood tags for daily check-ins.
const List<String> kMoodOptions = <String>[
  'Calm',
  'Happy',
  'Energetic',
  'Sensitive',
  'Irritable',
  'Anxious',
  'Low',
  'Tired',
];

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

List<String> _decodeStringList(Object? raw) {
  if (raw == null) return const <String>[];
  if (raw is List) {
    return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  }
  if (raw is String && raw.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
      }
    } catch (_) {
      return raw
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
  }
  return const <String>[];
}

/// Represents one locally stored daily health log entry for a calendar date.
@immutable
class MensesEntry {
  MensesEntry({
    this.id,
    required DateTime date,
    required this.isPeriod,
    BleedingTag? bleedingTag,
    required FlowLevel flow,
    List<String> symptoms = const <String>[],
    List<String> moods = const <String>[],
    this.note = '',
    DateTime? updatedAt,
  })  : date = normalizeDate(date),
        bleedingTag = isPeriod
            ? (bleedingTag == null || bleedingTag == BleedingTag.none
                ? BleedingTag.ongoing
                : bleedingTag)
            : BleedingTag.none,
        flow = isPeriod
            ? (flow == FlowLevel.none ? FlowLevel.medium : flow)
            : FlowLevel.none,
        symptoms = List<String>.unmodifiable(symptoms),
        moods = List<String>.unmodifiable(moods),
        updatedAt = updatedAt ?? DateTime.now();

  final int? id;
  final DateTime date;
  final bool isPeriod;
  final BleedingTag bleedingTag;
  final FlowLevel flow;
  final List<String> symptoms;
  final List<String> moods;
  final String note;
  final DateTime updatedAt;

  String get dateKey => formatDateKey(date);
  bool get hasNote => note.trim().isNotEmpty;
  bool get hasSymptoms => symptoms.isNotEmpty;
  bool get hasMoods => moods.isNotEmpty;
  bool get isBleedingStart => isPeriod && bleedingTag == BleedingTag.start;
  bool get isBleedingEnd => isPeriod && bleedingTag == BleedingTag.end;
  bool get hasAnyData => isPeriod || hasNote || hasSymptoms || hasMoods;

  MensesEntry copyWith({
    int? id,
    DateTime? date,
    bool? isPeriod,
    BleedingTag? bleedingTag,
    FlowLevel? flow,
    List<String>? symptoms,
    List<String>? moods,
    String? note,
    DateTime? updatedAt,
  }) {
    final nextIsPeriod = isPeriod ?? this.isPeriod;
    return MensesEntry(
      id: id ?? this.id,
      date: date ?? this.date,
      isPeriod: nextIsPeriod,
      bleedingTag: nextIsPeriod ? (bleedingTag ?? this.bleedingTag) : BleedingTag.none,
      flow: flow ?? this.flow,
      symptoms: symptoms ?? this.symptoms,
      moods: moods ?? this.moods,
      note: note ?? this.note,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'date_key': dateKey,
      'is_period': isPeriod ? 1 : 0,
      'bleeding_tag': bleedingTag.storageKey,
      'flow': flow.storageKey,
      'symptoms': jsonEncode(symptoms),
      'moods': jsonEncode(moods),
      'note': note.trim(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory MensesEntry.fromMap(Map<String, Object?> map) {
    final rawTag = map['bleeding_tag'] as String?;
    final rawIsPeriod = (map['is_period'] as int? ?? 0) == 1;
    final tag = BleedingTag.fromStorageKey(rawTag, fallbackIsPeriod: rawIsPeriod);
    final isPeriod = rawIsPeriod || tag.isBleeding;
    return MensesEntry(
      id: map['id'] as int?,
      date: parseDateKey(map['date_key'] as String),
      isPeriod: isPeriod,
      bleedingTag: tag,
      flow: FlowLevel.fromStorageKey(map['flow'] as String?),
      symptoms: _decodeStringList(map['symptoms']),
      moods: _decodeStringList(map['moods']),
      note: (map['note'] as String?) ?? '',
      updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ?? DateTime.now(),
    );
  }
}
