import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/menses_entry.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';

/// Soft rose fill mapped to flow intensity for quick visual scanning.
Color flowFillColor(FlowLevel flow) {
  return switch (flow) {
    FlowLevel.spotting => AppColors.rose.withValues(alpha: 0.22),
    FlowLevel.light => AppColors.rose.withValues(alpha: 0.42),
    FlowLevel.medium => AppColors.rose.withValues(alpha: 0.72),
    FlowLevel.heavy => AppColors.rose,
    FlowLevel.none => Colors.transparent,
  };
}

/// Interactive month calendar showing Start/End bleeding tags, flow intensity,
/// estimated fertile/ovulation days, and symptom/mood/note dots.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.visibleMonth,
    required this.selectedDate,
    required this.entriesByKey,
    required this.summary,
    required this.onMonthChanged,
    required this.onDateSelected,
    required this.onTodayPressed,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final Map<String, MensesEntry> entriesByKey;
  final CycleSummary summary;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;
  final VoidCallback onTodayPressed;

  static const List<String> _weekdays = <String>[
    'M',
    'T',
    'W',
    'T',
    'F',
    'S',
    'S',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = normalizeDate(DateTime.now());

    final firstOfMonth = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final daysInMonth = DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1; // Monday = 0
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  onPressed: () => onMonthChanged(
                    DateTime(visibleMonth.year, visibleMonth.month - 1),
                  ),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    DateFormat('MMMM yyyy').format(firstOfMonth),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onTodayPressed,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Text('Today'),
                ),
                IconButton(
                  tooltip: 'Next month',
                  onPressed: () => onMonthChanged(
                    DateTime(visibleMonth.year, visibleMonth.month + 1),
                  ),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: _weekdays
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: AppColors.mutedInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 2,
                childAspectRatio: 0.92,
              ),
              itemCount: totalCells,
              itemBuilder: (context, index) {
                final dayNumber = index - leadingBlanks + 1;
                if (dayNumber < 1 || dayNumber > daysInMonth) {
                  return const SizedBox.shrink();
                }

                final date = DateTime(visibleMonth.year, visibleMonth.month, dayNumber);
                final key = formatDateKey(date);
                final entry = entriesByKey[key];
                final isPeriod = entry?.isPeriod ?? false;
                final isStart = entry?.isBleedingStart ?? false;
                final isEnd = entry?.isBleedingEnd ?? false;
                final hasExtraLog = entry != null &&
                    (entry.hasNote || entry.hasSymptoms || entry.hasMoods);
                final isFertile = !isPeriod && summary.isFertileDate(date);
                final isOvulation = !isPeriod && summary.ovulationDate == date;
                final isSelected = normalizeDate(selectedDate) == date;
                final isToday = today == date;

                final fillColor = isPeriod
                    ? flowFillColor(entry!.flow)
                    : isOvulation
                        ? AppColors.sage.withValues(alpha: 0.25)
                        : isFertile
                            ? AppColors.sageSoft
                            : Colors.transparent;

                final textColor = isPeriod &&
                        (entry!.flow == FlowLevel.heavy || entry.flow == FlowLevel.medium)
                    ? Colors.white
                    : isFertile || isOvulation
                        ? AppColors.sage
                        : AppColors.ink;

                return Semantics(
                  button: true,
                  label: _buildSemanticLabel(date, entry, isFertile, isOvulation),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onDateSelected(date),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: isSelected
                            ? Border.all(color: AppColors.rose, width: 2)
                            : isToday
                                ? Border.all(color: AppColors.mutedInk, width: 1.2)
                                : null,
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: fillColor,
                                    shape: BoxShape.circle,
                                    border: isOvulation
                                        ? Border.all(color: AppColors.sage, width: 1.4)
                                        : null,
                                  ),
                                  child: Text(
                                    '$dayNumber',
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: textColor,
                                      fontSize: 13,
                                      fontWeight: isToday ||
                                              isSelected ||
                                              isPeriod ||
                                              isOvulation
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                SizedBox(
                                  height: 6,
                                  child: hasExtraLog
                                      ? Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (entry.hasSymptoms)
                                              const _TinyDot(color: AppColors.amber),
                                            if (entry.hasMoods)
                                              const _TinyDot(color: AppColors.plum),
                                            if (entry.hasNote &&
                                                !entry.hasSymptoms &&
                                                !entry.hasMoods)
                                              const _TinyDot(color: AppColors.plum),
                                          ],
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          if (isStart || isEnd)
                            Positioned(
                              top: 2,
                              right: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 3.5,
                                  vertical: 0.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isStart ? AppColors.roseDark : AppColors.ink,
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  isStart ? 'S' : 'E',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _BadgeLegend(badge: 'S', color: AppColors.roseDark, label: 'Start'),
                _BadgeLegend(badge: 'E', color: AppColors.ink, label: 'End'),
                _DotLegend(color: AppColors.rose, label: 'Bleeding'),
                _DotLegend(color: AppColors.sageSoft, border: AppColors.sage, label: 'Fertile'),
                _DotLegend(color: AppColors.amber, label: 'Symptom', small: true),
                _DotLegend(color: AppColors.plum, label: 'Mood/Note', small: true),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildSemanticLabel(
    DateTime date,
    MensesEntry? entry,
    bool isFertile,
    bool isOvulation,
  ) {
    final buffer = StringBuffer(DateFormat('EEEE, d MMMM yyyy').format(date));
    if (entry != null && entry.isPeriod) {
      buffer.write(', ${entry.bleedingTag.label}, ${entry.flow.label.toLowerCase()}');
    } else if (isOvulation) {
      buffer.write(', estimated ovulation day');
    } else if (isFertile) {
      buffer.write(', estimated fertile window');
    }
    if (entry != null && entry.hasSymptoms) {
      buffer.write(', symptoms: ${entry.symptoms.join(', ')}');
    }
    if (entry != null && entry.hasMoods) {
      buffer.write(', mood: ${entry.moods.join(', ')}');
    }
    if (entry != null && entry.hasNote) {
      buffer.write(', has note');
    }
    return buffer.toString();
  }
}

class _TinyDot extends StatelessWidget {
  const _TinyDot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _DotLegend extends StatelessWidget {
  const _DotLegend({
    required this.color,
    required this.label,
    this.border,
    this.small = false,
  });

  final Color color;
  final Color? border;
  final String label;
  final bool small;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: small ? 7 : 11,
          height: small ? 7 : 11,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: border != null ? Border.all(color: border!, width: 1) : null,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.mutedInk,
              ),
        ),
      ],
    );
  }
}

class _BadgeLegend extends StatelessWidget {
  const _BadgeLegend({
    required this.badge,
    required this.color,
    required this.label,
  });

  final String badge;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0.5),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            badge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.mutedInk,
              ),
        ),
      ],
    );
  }
}
