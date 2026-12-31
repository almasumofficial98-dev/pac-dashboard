import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/cycle_repository.dart';
import '../models/menses_entry.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';
import '../widgets/entry_editor_sheet.dart';
import '../widgets/month_calendar.dart';
import 'care_tab.dart';
import 'home_tab.dart';

enum _HistoryFilter { all, bleeding, startEnd, symptoms, notes }

enum _MenuAction { privacy, clearAll }

/// Main app shell with four comfortable tabs: Home, Calendar, Care, History.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.repository});

  final CycleRepository repository;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _loading = true;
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
        _loadError = 'Could not read local database: $error';
      });
    }
  }

  Future<void> _openEditor({
    required DateTime date,
    bool allowDateChange = false,
  }) async {
    final normalized = normalizeDate(date);
    final existing = _entriesByKey[formatDateKey(normalized)];
    final result = await EntryEditorSheet.show(
      context,
      date: normalized,
      existingEntry: existing,
      allowDateChange: allowDateChange,
    );

    if (result == null || !mounted) return;

    if (result.deleted) {
      await _deleteEntryWithUndo(normalized, existing);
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
          content: Text('Removed ${DateFormat('d MMM yyyy').format(date)}'),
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

  Future<void> _showPrivacyDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.lock_outline, color: AppColors.rose),
        title: const Text('Local-first & offline'),
        content: const Text(
          'All dates, Start/End tags, symptoms, moods, notes, and wellness guides '
          'live strictly on your device inside a local SQLite database.\n\n'
          '• No account or sign-in\n'
          '• No cloud sync or analytics\n'
          '• Zero INTERNET permission in the release APK\n'
          '• Android Auto Backup & device transfer disabled',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all local data?'),
        content: const Text(
          'This permanently deletes every logged date, bleeding tag, symptom, mood, and note from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await widget.repository.deleteAllEntries();
    await _reloadEntries();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All local entries cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = const <String>['CycleNote', 'Calendar', 'Care & Food', 'History'];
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
                  Icon(Icons.lock_outline, size: 13, color: AppColors.rose),
                  SizedBox(width: 4),
                  Text(
                    'Offline',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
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
                  leading: Icon(Icons.privacy_tip_outlined),
                  title: Text('Privacy & offline info'),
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
                      onLogToday: () => _openEditor(date: today, allowDateChange: true),
                      onOpenCare: () => setState(() => _tabIndex = 2),
                      onOpenHistory: () => setState(() => _tabIndex = 3),
                    ),
                    _buildCalendarTab(context, summary),
                    CareTab(summary: summary),
                    _buildHistoryTab(context, summary),
                  ],
                ),
      floatingActionButton: _tabIndex == 2
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openEditor(
                date: _tabIndex == 1 ? _selectedDate : today,
                allowDateChange: true,
              ),
              backgroundColor: AppColors.rose,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('Log day'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
          ),
          NavigationDestination(
            icon: Icon(Icons.spa_outlined),
            selectedIcon: Icon(Icons.spa),
            label: 'Care',
          ),
          NavigationDestination(
            icon: Icon(Icons.notes_outlined),
            selectedIcon: Icon(Icons.notes),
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
            _openEditor(date: date);
          },
        ),
        const SizedBox(height: 12),
        _SelectedDayCard(
          date: _selectedDate,
          entry: selectedEntry,
          phase: phase,
          chance: chance,
          onEdit: () => _openEditor(date: _selectedDate),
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
        _HistoryFilter.symptoms => entry.hasSymptoms || entry.hasMoods,
        _HistoryFilter.notes => entry.hasNote,
      };
    }).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              _filterChip('All', _HistoryFilter.all),
              const SizedBox(width: 8),
              _filterChip('Bleeding', _HistoryFilter.bleeding),
              const SizedBox(width: 8),
              _filterChip('Start / End', _HistoryFilter.startEnd),
              const SizedBox(width: 8),
              _filterChip('Symptoms & mood', _HistoryFilter.symptoms),
              const SizedBox(width: 8),
              _filterChip('With notes', _HistoryFilter.notes),
            ],
          ),
        ),
        if (summary.intervals.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.sageSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.sage.withValues(alpha: 0.2)),
              ),
              child: Text(
                'Avg cycle: ${summary.averageCycleLength ?? '—'}d  •  '
                'Avg middle gap: ${summary.averageGapBetweenPeriods ?? '—'}d  •  '
                '${summary.regularity.label}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.sage,
                ),
              ),
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      _entries.isEmpty
                          ? 'No dates logged yet.\nTap "Log day" or pick a date on the calendar.'
                          : 'No entries match this filter.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.mutedInk,
                          ),
                    ),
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
                      onTap: () => _openEditor(date: entry.date),
                      onDelete: () => _deleteEntryWithUndo(entry.date, entry),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, _HistoryFilter filter) {
    return ChoiceChip(
      label: Text(label),
      selected: _historyFilter == filter,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          DateFormat('EEE, d MMMM yyyy').format(date),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          phase == CyclePhase.unknown
                              ? 'No cycle phase estimate yet'
                              : '${phase.label} • Conceive: ${chance.label}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: phase == CyclePhase.fertile ||
                                    phase == CyclePhase.ovulation
                                ? AppColors.sage
                                : AppColors.mutedInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: onEdit,
                    child: Text(e == null ? 'Add' : 'Edit'),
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
                        label: '${e.bleedingTag.label} • ${e.flow.label}',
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
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  'No entry logged for this date.',
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.mutedInk),
                ),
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
                    ? const Text(
                        'S',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      )
                    : entry.isBleedingEnd
                        ? const Text(
                            'E',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          )
                        : Icon(
                            entry.isPeriod
                                ? Icons.water_drop_outlined
                                : entry.hasSymptoms
                                    ? Icons.healing_outlined
                                    : Icons.edit_note,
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
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: [
                        if (entry.isPeriod)
                          _MiniPill(
                            label: '${entry.bleedingTag.shortLabel} • ${entry.flow.label}',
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
                            height: 1.35,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Delete entry',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, size: 20),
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
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
