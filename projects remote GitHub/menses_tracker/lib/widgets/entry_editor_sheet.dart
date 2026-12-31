import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/menses_entry.dart';
import '../theme/app_theme.dart';

/// Result returned when closing [EntryEditorSheet].
class EntrySheetResult {
  const EntrySheetResult.saved(this.entry) : deleted = false;
  const EntrySheetResult.deleted()
      : entry = null,
        deleted = true;

  final MensesEntry? entry;
  final bool deleted;
}

/// Bottom sheet to create, update, or delete one day's bleeding tag, flow,
/// symptoms, mood check-in, and personal note.
class EntryEditorSheet extends StatefulWidget {
  const EntryEditorSheet({
    super.key,
    required this.initialDate,
    this.existingEntry,
    this.allowDateChange = false,
  });

  final DateTime initialDate;
  final MensesEntry? existingEntry;
  final bool allowDateChange;

  static Future<EntrySheetResult?> show(
    BuildContext context, {
    required DateTime date,
    MensesEntry? existingEntry,
    bool allowDateChange = false,
  }) {
    return showModalBottomSheet<EntrySheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (context) => EntryEditorSheet(
        initialDate: date,
        existingEntry: existingEntry,
        allowDateChange: allowDateChange,
      ),
    );
  }

  @override
  State<EntryEditorSheet> createState() => _EntryEditorSheetState();
}

class _EntryEditorSheetState extends State<EntryEditorSheet> {
  late DateTime _date;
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

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEntry;
    _date = normalizeDate(existing?.date ?? widget.initialDate);
    _bleedingTag = existing?.bleedingTag ?? BleedingTag.none;
    _flow = existing != null && existing.flow != FlowLevel.none
        ? existing.flow
        : FlowLevel.medium;
    _symptoms = Set<String>.from(existing?.symptoms ?? const <String>[]);
    _moods = Set<String>.from(existing?.moods ?? const <String>[]);
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 2, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _date = normalizeDate(picked));
    }
  }

  void _save() {
    final note = _noteController.text.trim();
    final isPeriod = _bleedingTag.isBleeding;

    if (!isPeriod && _symptoms.isEmpty && _moods.isEmpty && note.isEmpty) {
      setState(() {
        _validationMessage =
            'Select a bleeding tag, symptom, mood, or add a note before saving.';
      });
      return;
    }

    final entry = MensesEntry(
      id: widget.existingEntry?.id,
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
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.existingEntry == null
                                    ? 'Daily check-in'
                                    : 'Edit day',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('EEEE, d MMMM yyyy').format(_date),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.allowDateChange)
                          TextButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: const Text('Change'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Bleeding tag',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BleedingTag.values.map((tag) {
                        final selected = _bleedingTag == tag;
                        return ChoiceChip(
                          label: Text(tag.label),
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
                      const SizedBox(height: 16),
                      Text(
                        'Flow intensity',
                        style: theme.textTheme.labelLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectableFlows.map((level) {
                          final selected = _flow == level;
                          return ChoiceChip(
                            label: Text(level.label),
                            selected: selected,
                            onSelected: (_) => setState(() => _flow = level),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      'Symptoms (bleeding or non-period days)',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
                    const SizedBox(height: 16),
                    Text(
                      'Mood',
                      style: theme.textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
                    const SizedBox(height: 16),
                    TextField(
                      controller: _noteController,
                      maxLines: 3,
                      minLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_validationMessage != null) {
                          setState(() => _validationMessage = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Personal note',
                        hintText: 'Anything else to remember about today...',
                        alignLabelWithHint: true,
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
              const SizedBox(height: 10),
              Text(
                _validationMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                if (widget.existingEntry != null) ...[
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop(const EntrySheetResult.deleted());
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                      side: BorderSide(
                        color: theme.colorScheme.error.withValues(alpha: 0.45),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save locally'),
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
