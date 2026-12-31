import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/menses_entry.dart';
import '../utils/cycle_stats.dart';

/// Offline Excel (`.xlsx`) generator & local Android share helper.
class ExcelExportService {
  const ExcelExportService._();

  /// Builds an `.xlsx` workbook purely in memory with 3 sheets:
  /// `Daily Logs`, `Cycle Intervals`, and `Summary`.
  static List<int> buildExcelBytes(
    List<MensesEntry> entries,
    CycleSummary summary,
  ) {
    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();

    // 1. Daily Logs
    final logsSheet = excel['Daily Logs'];
    if (defaultSheet != null && defaultSheet != 'Daily Logs') {
      excel.delete(defaultSheet);
    }
    logsSheet.appendRow(<CellValue?>[
      TextCellValue('Date'),
      TextCellValue('Bleeding Tag'),
      TextCellValue('Flow'),
      TextCellValue('Symptoms'),
      TextCellValue('Mood'),
      TextCellValue('Note'),
    ]);

    final sorted = List<MensesEntry>.from(entries)
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    for (final entry in sorted) {
      logsSheet.appendRow(<CellValue?>[
        TextCellValue(entry.dateKey),
        TextCellValue(entry.bleedingTag.label),
        TextCellValue(entry.isPeriod ? entry.flow.label : ''),
        TextCellValue(entry.symptoms.join(', ')),
        TextCellValue(entry.moods.join(', ')),
        TextCellValue(entry.note),
      ]);
    }

    // 2. Cycle Intervals
    final intervalsSheet = excel['Cycle Intervals'];
    intervalsSheet.appendRow(<CellValue?>[
      TextCellValue('Previous Start'),
      TextCellValue('Next Start'),
      TextCellValue('Cycle Length (days)'),
      TextCellValue('Middle Gap (days)'),
      TextCellValue('Bleed Duration (days)'),
      TextCellValue('Status'),
    ]);
    for (final item in summary.intervals) {
      intervalsSheet.appendRow(<CellValue?>[
        TextCellValue(formatDateKey(item.previousStart)),
        TextCellValue(formatDateKey(item.nextStart)),
        IntCellValue(item.cycleLengthDays),
        IntCellValue(item.gapBetweenDays),
        IntCellValue(item.previousDurationDays),
        TextCellValue(item.statusLabel),
      ]);
    }

    // 3. Summary
    final summarySheet = excel['Summary'];
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Metric'),
      TextCellValue('Value'),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Total Logged Days'),
      IntCellValue(entries.length),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Total Period Stretches'),
      IntCellValue(summary.spans.length),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Avg Cycle Length (days)'),
      summary.averageCycleLength != null
          ? IntCellValue(summary.averageCycleLength!)
          : TextCellValue('N/A'),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Avg Middle Gap (days)'),
      summary.averageGapBetweenPeriods != null
          ? IntCellValue(summary.averageGapBetweenPeriods!)
          : TextCellValue('N/A'),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Avg Bleed Duration (days)'),
      summary.averagePeriodDuration != null
          ? IntCellValue(summary.averagePeriodDuration!)
          : TextCellValue('N/A'),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Cycle Status'),
      TextCellValue(summary.regularity.label),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Probably Next Period'),
      TextCellValue(
        summary.estimatedNextStart != null
            ? formatDateKey(summary.estimatedNextStart!)
            : 'N/A',
      ),
    ]);
    summarySheet.appendRow(<CellValue?>[
      TextCellValue('Next Date (Last Start + 28d)'),
      TextCellValue(
        summary.nextFromLastPeriod != null
            ? formatDateKey(summary.nextFromLastPeriod!)
            : 'N/A',
      ),
    ]);

    final encoded = excel.save();
    if (encoded == null) {
      throw StateError('Failed to encode Excel file.');
    }
    return encoded;
  }

  /// Writes the workbook to a local temp file and opens the native share sheet.
  static Future<String> exportAndShare(
    List<MensesEntry> entries,
    CycleSummary summary,
  ) async {
    final bytes = buildExcelBytes(entries, summary);
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final filePath = p.join(dir.path, 'CycleNote_Export_$stamp.xlsx');
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[
          XFile(
            filePath,
            mimeType:
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        subject: 'CycleNote Data ($stamp)',
      ),
    );
    return filePath;
  }
}
