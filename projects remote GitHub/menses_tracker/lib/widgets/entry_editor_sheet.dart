import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/menses_entry.dart';

/// Result returned when closing [EntryEditorSheet].
class EntrySheetResult {
  const EntrySheetResult.saved(this.entry) : deleted = false;
  const EntrySheetResult.deleted()
      : entry = null,
        deleted = true;

  final MensesEntry? entry;
  final bool deleted;
}

/// Bottom sheet to create, update, or delete a single date's menses & note data.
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
  late bool _isPeriod;
  late FlowLevel _flow;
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
    _isPeriod = existing?.isPeriod ?? true;
    _flow = existing != null && existing.flow != FlowLevel.none
        ? existing.flow
        : FlowLevel.medium;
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
    if (!_isPeriod && note.isEmpty) {
      setState(() {
        _validationMessage = 'Turn on Menses day or add a note before saving.';
      });
      return;
    }

    final entry = MensesEntry(
      id: widget.existingEntry?.id,
      date: _date,
      isPeriod: _isPeriod,
      flow: _isPeriod ? _flow : FlowLevel.none,
      note: note,
    );
    Navigator.of(context).pop(EntrySheetResult.saved(entry));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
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
                        widget.existingEntry == null ? 'Log day' : 'Edit day',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('EEEE, d MMMM yyyy').format(_date),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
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
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              title: const Text('Menses day'),
              subtitle: const Text('Mark bleeding or spotting for this date'),
              value: _isPeriod,
              onChanged: (value) {
                setState(() {
                  _isPeriod = value;
                  _validationMessage = null;
                });
              },
            ),
            if (_isPeriod) ...[
              const SizedBox(height: 16),
              Text(
                'Flow (optional)',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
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
            TextField(
              controller: _noteController,
              maxLines: 4,
              minLines: 2,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_validationMessage != null) {
                  setState(() => _validationMessage = null);
                }
              },
              decoration: InputDecoration(
                labelText: 'Note',
                hintText: 'Symptoms, mood, cramps, medication, or reminders...',
                alignLabelWithHint: true,
                errorText: _validationMessage,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                if (widget.existingEntry != null) ...[
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop(const EntrySheetResult.deleted());
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: scheme.error,
                      side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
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
