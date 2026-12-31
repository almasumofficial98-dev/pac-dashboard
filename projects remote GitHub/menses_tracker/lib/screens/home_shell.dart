import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../data/cycle_repository.dart';
import '../models/menses_entry.dart';
import '../utils/cycle_stats.dart';
import '../widgets/entry_editor_sheet.dart';
import '../widgets/month_calendar.dart';

enum _HistoryFilter { all, period, notes }

enum _MenuAction { privacy, clearAll }

/// Main app shell with two simple tabs: Calendar and History.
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
        icon: const Icon(Icons.lock_outline),
        title: const Text('Local-first & offline'),
        content: const Text(
          'All dates and notes are stored strictly in a local SQLite database '
          'inside this app on your phone.\n\n'
          '• No account or sign-in\n'
          '• No cloud sync or analytics\n'
          '• No INTERNET permission in the release Android manifest\n'
          '• Android Auto Backup is disabled',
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
          'This permanently deletes every logged menses date and note from this device.',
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CycleNote'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Chip(
              avatar: Icon(Icons.lock_outline, size: 15, color: scheme.primary),
              label: const Text('Offline'),
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: scheme.outlineVariant),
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
                    _buildCalendarTab(context),
                    _buildHistoryTab(context),
                  ],
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(date: _selectedDate, allowDateChange: true),
        icon: const Icon(Icons.add),
        label: const Text('Log day'),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() => _tabIndex = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Calendar',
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

  Widget _buildCalendarTab(BuildContext context) {
    final summary = computeCycleSummary(_entries);
    final selectedEntry = _entriesByKey[formatDateKey(_selectedDate)];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        _SummaryCard(summary: summary),
        const SizedBox(height: 12),
        MonthCalendar(
          visibleMonth: _visibleMonth,
          selectedDate: _selectedDate,
          entriesByKey: _entriesByKey,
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
          onEdit: () => _openEditor(date: _selectedDate),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(BuildContext context) {
    final filtered = _entries.where((entry) {
      return switch (_historyFilter) {
        _HistoryFilter.all => true,
        _HistoryFilter.period => entry.isPeriod,
        _HistoryFilter.notes => entry.hasNote,
      };
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _historyFilter == _HistoryFilter.all,
                onSelected: (_) => setState(() => _historyFilter = _HistoryFilter.all),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Menses'),
                selected: _historyFilter == _HistoryFilter.period,
                onSelected: (_) => setState(() => _historyFilter = _HistoryFilter.period),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('With notes'),
                selected: _historyFilter == _HistoryFilter.notes,
                onSelected: (_) => setState(() => _historyFilter = _HistoryFilter.notes),
              ),
            ],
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
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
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
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final CycleSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lastStart = summary.lastPeriodStart != null
        ? DateFormat('d MMM').format(summary.lastPeriodStart!)
        : '—';
    final avgCycle =
        summary.averageCycleLength != null ? '${summary.averageCycleLength}d' : '—';
    final avgDuration =
        summary.averagePeriodDuration != null ? '${summary.averagePeriodDuration}d' : '—';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: _StatTile(label: 'Last start', value: lastStart),
                ),
                Expanded(
                  child: _StatTile(label: 'Avg cycle', value: avgCycle),
                ),
                Expanded(
                  child: _StatTile(label: 'Avg length', value: avgDuration),
                ),
              ],
            ),
            if (summary.estimatedNextStart != null) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
              const SizedBox(height: 10),
              Text(
                'Estimated next start: '
                '${DateFormat('d MMM yyyy').format(summary.estimatedNextStart!)} '
                '(based only on your local logs)',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else if (summary.loggedPeriodDays == 0) ...[
              const SizedBox(height: 10),
              Text(
                'Tap any calendar date to record a menses day or personal note.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({
    required this.date,
    required this.entry,
    required this.onEdit,
  });

  final DateTime date;
  final MensesEntry? entry;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final statusText = entry == null
        ? 'No entry logged'
        : entry!.isPeriod
            ? 'Menses • ${entry!.flow.label}'
            : 'Note only';

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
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
                    const SizedBox(height: 4),
                    Text(
                      statusText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: entry?.isPeriod == true
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (entry != null && entry!.hasNote) ...[
                      const SizedBox(height: 6),
                      Text(
                        entry!.note,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onEdit,
                child: Text(entry == null ? 'Add' : 'Edit'),
              ),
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
    final scheme = theme.colorScheme;

    return Card(
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: CircleAvatar(
          backgroundColor: entry.isPeriod
              ? flowFillColor(entry.flow, scheme)
              : scheme.secondaryContainer,
          foregroundColor: entry.isPeriod &&
                  (entry.flow == FlowLevel.medium || entry.flow == FlowLevel.heavy)
              ? scheme.onPrimary
              : scheme.onSecondaryContainer,
          child: Icon(
            entry.isPeriod ? Icons.water_drop_outlined : Icons.edit_note,
            size: 20,
          ),
        ),
        title: Text(
          DateFormat('EEE, d MMM yyyy').format(entry.date),
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.isPeriod ? 'Menses • ${entry.flow.label}' : 'Note only',
              style: theme.textTheme.bodySmall?.copyWith(
                color: entry.isPeriod ? scheme.primary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (entry.hasNote)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  entry.note,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        trailing: IconButton(
          tooltip: 'Delete entry',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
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
