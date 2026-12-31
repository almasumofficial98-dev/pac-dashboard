import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/menses_entry.dart';
import '../theme/app_theme.dart';

/// Result returned when closing [EntryEditorSheet].
class EntrySheetResult {
  const EntrySheetResult.saved(this.entry)
      : deletedDate = null,
        deleted = false;
  const EntrySheetResult.deleted(this.deletedDate)
      : entry = null,
        deleted = true;

  final MensesEntry? entry;
  final DateTime? deletedDate;
  final bool deleted;
}

/// Playful daily check-in sheet with an inline date calendar so users can
/// effortlessly switch dates right inside Add/Edit.
class EntryEditorSheet extends StatefulWidget {
  const EntryEditorSheet({
    super.key,
    required this.initialDate,
    this.existingEntriesByKey = const <String, MensesEntry>{},
    this.showCalendarInitially = true,
  });

  final DateTime initialDate;
  final Map<String, MensesEntry> existingEntriesByKey;
  final bool showCalendarInitially;

  static Future<EntrySheetResult?> show(
    BuildContext context, {
    required DateTime date,
    Map<String, MensesEntry> existingEntriesByKey = const <String, MensesEntry>{},
    bool showCalendarInitially = true,
  }) {
    return showModalBottomSheet<EntrySheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => EntryEditorSheet(
        initialDate: date,
        existingEntriesByKey: existingEntriesByKey,
        showCalendarInitially: showCalendarInitially,
      ),
    );
  }

  @override
  State<EntryEditorSheet> createState() => _EntryEditorSheetState();
}

class _EntryEditorSheetState extends State<EntryEditorSheet> {
  late DateTime _date;
  late DateTime _pickerMonth;
  late bool _calendarExpanded;
  MensesEntry? _existing;
  late BleedingTag _bleedingTag;
  late FlowLevel _flow;
  late Set<String> _symptoms;
  late Set<String> _moods;
  late final TextEditingController _noteController;
  String? _validationMessage;

  static const List<FlowLevel> _selectableFlows = <FlowLevel>[
    FlowLevel.spotting,
    FlowLevel.light,
    FlowLevel.medium,
    FlowLevel.heavy,
  ];

  static const Map<BleedingTag, String> _playfulTagLabels = <BleedingTag, String>{
    BleedingTag.none: 'No bleeding',
    BleedingTag.start: 'Started!',
    BleedingTag.ongoing: 'Flowing',
    BleedingTag.end: 'All done',
  };

  @override
  void initState() {
    super.initState();
    _date = normalizeDate(widget.initialDate);
    _pickerMonth = DateTime(_date.year, _date.month);
    _calendarExpanded = widget.showCalendarInitially;
    _noteController = TextEditingController();
    _loadForDate(_date, initial: true);
  }

  void _loadForDate(DateTime date, {bool initial = false}) {
    final existing = widget.existingEntriesByKey[formatDateKey(date)];
    _date = normalizeDate(date);
    _existing = existing;
    _bleedingTag = existing?.bleedingTag ?? BleedingTag.none;
    _flow = existing != null && existing.flow != FlowLevel.none
        ? existing.flow
        : FlowLevel.medium;
    _symptoms = Set<String>.from(existing?.symptoms ?? const <String>[]);
    _moods = Set<String>.from(existing?.moods ?? const <String>[]);
    _noteController.text = existing?.note ?? '';
    _validationMessage = null;
    if (!initial && mounted) setState(() {});
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _save() {
    final note = _noteController.text.trim();
    final isPeriod = _bleedingTag.isBleeding;

    if (!isPeriod && _symptoms.isEmpty && _moods.isEmpty && note.isEmpty) {
      setState(() {
        _validationMessage = 'Pick a tag, mood, or jot a quick note first.';
      });
      return;
    }

    final entry = MensesEntry(
      id: _existing?.id,
      date: _date,
      isPeriod: isPeriod,
      bleedingTag: _bleedingTag,
      flow: isPeriod ? _flow : FlowLevel.none,
      symptoms: _symptoms.toList()..sort(),
      moods: _moods.toList()..sort(),
      note: note,
    );
    Navigator.of(context).pop(EntrySheetResult.saved(entry));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isBleeding = _bleedingTag.isBleeding;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 2, 20, 18 + bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header row with inline calendar toggle
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _existing == null ? "How's your day?" : 'Tweak this day',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('EEE, d MMM yyyy').format(_date),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _calendarExpanded = !_calendarExpanded),
                  icon: Icon(
                    _calendarExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.calendar_month_rounded,
                    size: 18,
                  ),
                  label: Text(_calendarExpanded ? 'Hide dates' : 'Change date'),
                ),
              ],
            ),

            // Scrollable form body including inline mini-calendar
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_calendarExpanded) ...[
                      const SizedBox(height: 8),
                      _InlineMiniCalendar(
                        visibleMonth: _pickerMonth,
                        selectedDate: _date,
                        entriesByKey: widget.existingEntriesByKey,
                        onMonthChanged: (m) => setState(() => _pickerMonth = m),
                        onDatePicked: (d) => _loadForDate(d),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      "How's the flow?",
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BleedingTag.values.map((tag) {
                        final selected = _bleedingTag == tag;
                        return ChoiceChip(
                          label: Text(_playfulTagLabels[tag] ?? tag.shortLabel),
                          selected: selected,
                          selectedColor: tag.isBleeding
                              ? AppColors.roseSoft
                              : AppColors.sageSoft,
                          labelStyle: TextStyle(
                            color: selected
                                ? (tag.isBleeding
                                    ? AppColors.roseDark
                                    : AppColors.sage)
                                : AppColors.ink,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          onSelected: (_) {
                            setState(() {
                              _bleedingTag = tag;
                              _validationMessage = null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    if (isBleeding) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectableFlows.map((level) {
                          final selected = _flow == level;
                          return ChoiceChip(
                            label: Text(
                              level == FlowLevel.spotting ? 'Spot' : level.label,
                            ),
                            selected: selected,
                            onSelected: (_) => setState(() => _flow = level),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Text(
                      'Body clues',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: kSymptomOptions.map((symptom) {
                        final selected = _symptoms.contains(symptom);
                        return FilterChip(
                          label: Text(symptom),
                          selected: selected,
                          selectedColor: AppColors.amberSoft,
                          checkmarkColor: AppColors.amber,
                          labelStyle: TextStyle(
                            color: selected ? AppColors.amber : AppColors.ink,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          onSelected: (value) {
                            setState(() {
                              if (value) {
                                _symptoms.add(symptom);
                              } else {
                                _symptoms.remove(symptom);
                              }
                              _validationMessage = null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Mood',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: kMoodOptions.map((mood) {
                        final selected = _moods.contains(mood);
                        return FilterChip(
                          label: Text(mood),
                          selected: selected,
                          selectedColor: AppColors.plumSoft,
                          checkmarkColor: AppColors.plum,
                          labelStyle: TextStyle(
                            color: selected ? AppColors.plum : AppColors.ink,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          onSelected: (value) {
                            setState(() {
                              if (value) {
                                _moods.add(mood);
                              } else {
                                _moods.remove(mood);
                              }
                              _validationMessage = null;
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _noteController,
                      maxLines: 2,
                      minLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_validationMessage != null) {
                          setState(() => _validationMessage = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Quick note',
                        hintText: 'Anything worth remembering...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_validationMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _validationMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (_existing != null) ...[
                  OutlinedButton(
                    onPressed: () {
                      Navigator.of(context).pop(EntrySheetResult.deleted(_date));
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Text('Remove'),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save it'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineMiniCalendar extends StatelessWidget {
  const _InlineMiniCalendar({
    required this.visibleMonth,
    required this.selectedDate,
    required this.entriesByKey,
    required this.onMonthChanged,
    required this.onDatePicked,
  });

  final DateTime visibleMonth;
  final DateTime selectedDate;
  final Map<String, MensesEntry> entriesByKey;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDatePicked;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final daysInMonth = DateTime(visibleMonth.year, visibleMonth.month + 1, 0).day;
    final lead = first.weekday - 1;
    final total = ((lead + daysInMonth + 6) ~/ 7) * 7;
    final today = normalizeDate(DateTime.now());

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => onMonthChanged(
                  DateTime(visibleMonth.year, visibleMonth.month - 1),
                ),
                icon: const Icon(Icons.chevron_left_rounded, size: 20),
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(first),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => onMonthChanged(
                  DateTime(visibleMonth.year, visibleMonth.month + 1),
                ),
                icon: const Icon(Icons.chevron_right_rounded, size: 20),
              ),
            ],
          ),
          Row(
            children: const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedInk,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              childAspectRatio: 1.25,
            ),
            itemCount: total,
            itemBuilder: (context, index) {
              final day = index - lead + 1;
              if (day < 1 || day > daysInMonth) return const SizedBox.shrink();
              final date = DateTime(visibleMonth.year, visibleMonth.month, day);
              final selected = date == normalizeDate(selectedDate);
              final isToday = date == today;
              final entry = entriesByKey[formatDateKey(date)];

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onDatePicked(date),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.rose
                        : entry?.isPeriod == true
                            ? AppColors.roseSoft
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: !selected && isToday
                        ? Border.all(color: AppColors.rose, width: 1.2)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$day',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected || isToday || entry != null
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : entry?.isPeriod == true
                                  ? AppColors.roseDark
                                  : AppColors.ink,
                        ),
                      ),
                      if (entry != null && !entry.isPeriod && !selected)
                        Positioned(
                          bottom: 3,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: const BoxDecoration(
                              color: AppColors.plum,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
