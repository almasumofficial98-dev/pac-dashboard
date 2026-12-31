import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/cycle_repository.dart';
import '../models/menses_entry.dart';
import '../services/excel_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';
import '../widgets/entry_editor_sheet.dart';
import '../widgets/month_calendar.dart';
import '../widgets/phase_3d_visual.dart';
import 'care_page.dart';
import 'home_tab.dart';

enum _HistoryFilter { all, bleeding, startEnd, feels, notes }

enum _MenuAction { privacy, clearAll }

/// Playful 3-tab app shell: Home, Calendar, and History (with Excel export).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.repository});

  final CycleRepository repository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _loading = true;
  bool _exporting = false;
  String? _loadError;
  _HistoryFilter _historyFilter = _HistoryFilter.all;

  late DateTime _visibleMonth;
  late DateTime _selectedDate;
  List<MensesEntry> _entries = const <MensesEntry>[];

  @override
  void initState() {
    super.initState();
    final today = normalizeDate(DateTime.now());
    _selectedDate = today;
    _visibleMonth = DateTime(today.year, today.month);
    _reloadEntries();
  }

  Map<String, MensesEntry> get _entriesByKey {
    return <String, MensesEntry>{
      for (final entry in _entries) entry.dateKey: entry,
    };
  }

  Future<void> _reloadEntries() async {
    try {
      final loaded = await widget.repository.getAllEntries();
      if (!mounted) return;
      setState(() {
        _entries = loaded;
        _loading = false;
        _loadError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Could not read local data: $error';
      });
    }
  }

  Future<void> _openEditor({
    required DateTime date,
    bool showCalendarInitially = true,
  }) async {
    final normalized = normalizeDate(date);
    final map = _entriesByKey;
    final result = await EntryEditorSheet.show(
      context,
      date: normalized,
      existingEntriesByKey: map,
      showCalendarInitially: showCalendarInitially,
    );

    if (result == null || !mounted) return;

    if (result.deleted) {
      final target = result.deletedDate ?? normalized;
      await _deleteEntryWithUndo(target, map[formatDateKey(target)]);
      return;
    }

    final saved = result.entry!;
    await widget.repository.upsertEntry(saved);
    if (!mounted) return;
    setState(() {
      _selectedDate = saved.date;
      _visibleMonth = DateTime(saved.date.year, saved.date.month);
    });
    await _reloadEntries();
  }

  Future<void> _deleteEntryWithUndo(
    DateTime date,
    MensesEntry? previous,
  ) async {
    await widget.repository.deleteEntryByDate(date);
    await _reloadEntries();
    if (!mounted || previous == null) return;

    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${DateFormat('d MMM').format(date)}'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await widget.repository.upsertEntry(previous);
              await _reloadEntries();
            },
          ),
        ),
      );
  }

  Future<void> _exportExcel(CycleSummary summary) async {
    if (_entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Log at least one day first to export.')),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      await ExcelExportService.exportAndShare(_entries, summary);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  void _openCarePage(CycleSummary summary) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CarePage(summary: summary),
      ),
    );
  }

  Future<void> _showPrivacyDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_outline, color: AppColors.rose),
        title: const Text('100% private & offline'),
        content: const Text(
          'Your logs live only inside this phone (local SQLite).\n\n'
          '• No cloud or sign-in\n'
          '• Zero INTERNET permission\n'
          '• Backups disabled',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Nice!'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Start fresh?'),
        content: const Text('This removes all logged days from this phone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep data'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await widget.repository.deleteAllEntries();
    await _reloadEntries();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = const <String>['CycleNote', 'Calendar', 'History'];
    final today = normalizeDate(DateTime.now());
    final summary = computeCycleSummary(_entries, asOfDate: today);
    final todayEntry = _entriesByKey[formatDateKey(today)];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex]),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_rounded, size: 13, color: AppColors.rose),
                  SizedBox(width: 4),
                  Text(
                    'Private',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) {
              switch (action) {
                case _MenuAction.privacy:
                  _showPrivacyDialog();
                case _MenuAction.clearAll:
                  _confirmClearAll();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: _MenuAction.privacy,
                child: ListTile(
                  leading: Icon(Icons.lock_outline),
                  title: Text('Privacy info'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: _MenuAction.clearAll,
                child: ListTile(
                  leading: Icon(Icons.delete_sweep_outlined),
                  title: Text('Clear all data'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? _ErrorView(message: _loadError!, onRetry: _reloadEntries)
              : IndexedStack(
                  index: _tabIndex,
                  children: [
                    HomeTab(
                      summary: summary,
                      todayEntry: todayEntry,
                      onLogDay: () => _openEditor(
                        date: today,
                        showCalendarInitially: true,
                      ),
                      onOpenCarePage: () => _openCarePage(summary),
                    ),
                    _buildCalendarTab(context, summary),
                    _buildHistoryTab(context, summary),
                  ],
                ),
      floatingActionButton: _tabIndex == 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(
                date: _tabIndex == 1 ? _selectedDate : today,
                showCalendarInitially: true,
              ),
              backgroundColor: AppColors.rose,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            selectedIcon: Icon(Icons.history_rounded),
            label: 'History',
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarTab(BuildContext context, CycleSummary summary) {
    final selectedEntry = _entriesByKey[formatDateKey(_selectedDate)];
    final phase = summary.phaseForDate(_selectedDate);
    final chance = summary.conceiveChanceForDate(_selectedDate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        MonthCalendar(
          visibleMonth: _visibleMonth,
          selectedDate: _selectedDate,
          entriesByKey: _entriesByKey,
          summary: summary,
          onMonthChanged: (month) => setState(() => _visibleMonth = month),
          onTodayPressed: () {
            final today = normalizeDate(DateTime.now());
            setState(() {
              _selectedDate = today;
              _visibleMonth = DateTime(today.year, today.month);
            });
          },
          onDateSelected: (date) {
            setState(() => _selectedDate = date);
            _openEditor(date: date, showCalendarInitially: false);
          },
        ),
        const SizedBox(height: 12),
        _SelectedDayCard(
          date: _selectedDate,
          entry: selectedEntry,
          phase: phase,
          chance: chance,
          onEdit: () => _openEditor(date: _selectedDate, showCalendarInitially: true),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context, CycleSummary summary) {
    final filtered = _entries.where((entry) {
      return switch (_historyFilter) {
        _HistoryFilter.all => true,
        _HistoryFilter.bleeding => entry.isPeriod,
        _HistoryFilter.startEnd => entry.isBleedingStart || entry.isBleedingEnd,
        _HistoryFilter.feels => entry.hasSymptoms || entry.hasMoods,
        _HistoryFilter.notes => entry.hasNote,
      };
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: summary.intervals.isNotEmpty
                    ? Text(
                        '${summary.averageCycleLength ?? '—'}d cycle · '
                        '${summary.averageGapBetweenPeriods ?? '—'}d gap',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.sage,
                        ),
                      )
                    : Text(
                        '${_entries.length} logged',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.mutedInk,
                        ),
                      ),
              ),
              FilledButton.tonalIcon(
                onPressed: _exporting ? null : () => _exportExcel(summary),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.sageSoft,
                  foregroundColor: AppColors.sage,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: _exporting
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.table_view_rounded, size: 18),
                label: const Text(
                  'Save as Excel',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
          child: Row(
            children: [
              _filterChip('All', _HistoryFilter.all),
              const SizedBox(width: 8),
              _filterChip('Bleed', _HistoryFilter.bleeding),
              const SizedBox(width: 8),
              _filterChip('Start / End', _HistoryFilter.startEnd),
              const SizedBox(width: 8),
              _filterChip('Feels', _HistoryFilter.feels),
              const SizedBox(width: 8),
              _filterChip('Notes', _HistoryFilter.notes),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Phase3DOrb(phase: CyclePhase.unknown, size: 112),
                      const SizedBox(height: 8),
                      Text(
                        _entries.isEmpty
                            ? 'Nothing logged yet'
                            : 'No match here',
                        style: const TextStyle(
                          color: AppColors.mutedInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return _HistoryTile(
                      entry: entry,
                      onTap: () => _openEditor(
                        date: entry.date,
                        showCalendarInitially: false,
                      ),
                      onDelete: () => _deleteEntryWithUndo(entry.date, entry),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, _HistoryFilter filter) {
    final selected = _historyFilter == filter;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.roseSoft,
      backgroundColor: AppColors.surface,
      checkmarkColor: AppColors.roseDark,
      side: BorderSide(
        color: selected ? AppColors.rose : AppColors.border,
      ),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        color: selected ? AppColors.roseDark : AppColors.ink,
      ),
      onSelected: (_) => setState(() => _historyFilter = filter),
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.date,
    required this.entry,
    required this.phase,
    required this.chance,
    required this.onEdit,
  });

  final DateTime date;
  final MensesEntry? entry;
  final CyclePhase phase;
  final ConceiveChance chance;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = entry;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('EEE, d MMM').format(date),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (phase != CyclePhase.unknown)
                          Text(
                            '${phase.label} · ${chance.label}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: phase == CyclePhase.fertile ||
                                      phase == CyclePhase.ovulation
                                  ? AppColors.sage
                                  : AppColors.mutedInk,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onEdit,
                    child: Text(e == null ? 'Add' : 'Tweak'),
                  ),
                ],
              ),
              if (e != null) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (e.isPeriod)
                      _MiniPill(
                        label: '${e.bleedingTag.shortLabel} · ${e.flow.label}',
                        bg: e.isBleedingEnd ? AppColors.ink : AppColors.roseSoft,
                        fg: e.isBleedingEnd ? Colors.white : AppColors.roseDark,
                      ),
                    ...e.symptoms.map(
                      (s) => _MiniPill(
                        label: s,
                        bg: AppColors.amberSoft,
                        fg: AppColors.amber,
                      ),
                    ),
                    ...e.moods.map(
                      (m) => _MiniPill(
                        label: m,
                        bg: AppColors.plumSoft,
                        fg: AppColors.plum,
                      ),
                    ),
                  ],
                ),
                if (e.hasNote) ...[
                  const SizedBox(height: 8),
                  Text(e.note, style: theme.textTheme.bodyMedium),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });

  final MensesEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final avatarBg = entry.isPeriod
        ? flowFillColor(entry.flow)
        : entry.hasSymptoms
            ? AppColors.amberSoft
            : AppColors.plumSoft;

    final avatarFg = entry.isPeriod &&
            (entry.flow == FlowLevel.medium || entry.flow == FlowLevel.heavy)
        ? Colors.white
        : entry.isPeriod
            ? AppColors.roseDark
            : entry.hasSymptoms
                ? AppColors.amber
                : AppColors.plum;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: avatarBg,
                foregroundColor: avatarFg,
                child: entry.isBleedingStart
                    ? const Text('S', style: TextStyle(fontWeight: FontWeight.w800))
                    : entry.isBleedingEnd
                        ? const Text('E', style: TextStyle(fontWeight: FontWeight.w800))
                        : Icon(
                            entry.isPeriod
                                ? Icons.water_drop_rounded
                                : entry.hasSymptoms
                                    ? Icons.healing_rounded
                                    : Icons.edit_note_rounded,
                            size: 20,
                          ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEE, d MMM yyyy').format(entry.date),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        if (entry.isPeriod)
                          _MiniPill(
                            label: '${entry.bleedingTag.shortLabel} · ${entry.flow.label}',
                            bg: entry.isBleedingEnd
                                ? AppColors.ink
                                : AppColors.roseSoft,
                            fg: entry.isBleedingEnd
                                ? Colors.white
                                : AppColors.roseDark,
                          ),
                        ...entry.symptoms.map(
                          (s) => _MiniPill(
                            label: s,
                            bg: AppColors.amberSoft,
                            fg: AppColors.amber,
                          ),
                        ),
                        ...entry.moods.map(
                          (m) => _MiniPill(
                            label: m,
                            bg: AppColors.plumSoft,
                            fg: AppColors.plum,
                          ),
                        ),
                      ],
                    ),
                    if (entry.hasNote)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          entry.note,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Remove entry',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
