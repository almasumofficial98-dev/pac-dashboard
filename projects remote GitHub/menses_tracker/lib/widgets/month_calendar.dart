import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/menses_entry.dart';

/// Soft rose fill mapped to flow intensity for quick visual scanning.
Color flowFillColor(FlowLevel flow, ColorScheme scheme) {
  return switch (flow) {
    FlowLevel.spotting => scheme.primary.withValues(alpha: 0.22),
    FlowLevel.light => scheme.primary.withValues(alpha: 0.42),
    FlowLevel.medium => scheme.primary.withValues(alpha: 0.72),
    FlowLevel.heavy => scheme.primary,
    FlowLevel.none => Colors.transparent,
  };
}

/// Interactive month calendar showing logged period days and note markers.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.visibleMonth,
    required this.selectedDate,
    required this.entriesByKey,
    required this.onMonthChanged,
    required this.onDateSelected,
    required this.onTodayPressed,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final Map<String, MensesEntry> entriesByKey;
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
    final scheme = theme.colorScheme;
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
                            color: scheme.onSurfaceVariant,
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
                final hasNote = entry?.hasNote ?? false;
                final isSelected = normalizeDate(selectedDate) == date;
                final isToday = today == date;

                final fillColor =
                    isPeriod ? flowFillColor(entry!.flow, scheme) : Colors.transparent;
                final textColor = isPeriod &&
                        (entry!.flow == FlowLevel.heavy || entry.flow == FlowLevel.medium)
                    ? scheme.onPrimary
                    : scheme.onSurface;

                return Semantics(
                  button: true,
                  label: _buildSemanticLabel(date, entry),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onDateSelected(date),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: isSelected
                            ? Border.all(color: scheme.primary, width: 2)
                            : isToday
                                ? Border.all(
                                    color: scheme.outline,
                                    width: 1.2,
                                  )
                                : null,
                      ),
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
                            ),
                            child: Text(
                              '$dayNumber',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: textColor,
                                fontWeight: isToday || isSelected || isPeriod
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          SizedBox(
                            height: 5,
                            child: hasNote
                                ? Container(
                                    width: 5,
                                    height: 5,
                                    decoration: BoxDecoration(
                                      color: scheme.secondary,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                _LegendItem(
                  color: flowFillColor(FlowLevel.light, scheme),
                  label: 'Light',
                ),
                _LegendItem(
                  color: flowFillColor(FlowLevel.medium, scheme),
                  label: 'Medium',
                ),
                _LegendItem(
                  color: flowFillColor(FlowLevel.heavy, scheme),
                  label: 'Heavy',
                ),
                _LegendItem(
                  color: scheme.secondary,
                  label: 'Note',
                  smallDot: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _buildSemanticLabel(DateTime date, MensesEntry? entry) {
    final buffer = StringBuffer(DateFormat('EEEE, d MMMM yyyy').format(date));
    if (entry != null && entry.isPeriod) {
      buffer.write(', period ${entry.flow.label.toLowerCase()}');
    }
    if (entry != null && entry.hasNote) {
      buffer.write(', has note');
    }
    return buffer.toString();
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.smallDot = false,
  });

  final Color color;
  final String label;
  final bool smallDot;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: smallDot ? 7 : 11,
          height: smallDot ? 7 : 11,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
