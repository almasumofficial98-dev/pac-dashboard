import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/wellness_content.dart';
import '../models/menses_entry.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';
import '../widgets/cycle_ring_card.dart';

/// Main Home Dashboard tab with current cycle day, fertile/conceive estimate,
/// regularity metrics, recent period intervals, today's check-in, and wellness tip.
class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.summary,
    required this.todayEntry,
    required this.onLogToday,
    required this.onOpenCare,
    required this.onOpenHistory,
  });

  final CycleSummary summary;
  final MensesEntry? todayEntry;
  final VoidCallback onLogToday;
  final VoidCallback onOpenCare;
  final VoidCallback onOpenHistory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final guide = careGuideForPhase(summary.currentPhase);
    final today = normalizeDate(DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        Text(
          DateFormat('EEEE, d MMMM').format(today),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: AppColors.mutedInk,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        CycleRingCard(summary: summary, onLogToday: onLogToday),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Avg cycle',
                value: summary.averageCycleLength != null
                    ? '${summary.averageCycleLength}d'
                    : '—',
                sublabel: 'Start to start',
                color: AppColors.rose,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Mid-gap',
                value: summary.averageGapBetweenPeriods != null
                    ? '${summary.averageGapBetweenPeriods}d'
                    : '—',
                sublabel: 'Days between',
                color: AppColors.sage,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MetricCard(
                label: 'Avg bleed',
                value: summary.averagePeriodDuration != null
                    ? '${summary.averagePeriodDuration}d'
                    : '—',
                sublabel: 'Duration',
                color: AppColors.plum,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _RegularityBanner(summary: summary, onOpenCare: onOpenCare),
        const SizedBox(height: 14),
        _TodayCheckInCard(entry: todayEntry, onTap: onLogToday),
        const SizedBox(height: 14),
        _PhaseWellnessPreview(
          phase: summary.currentPhase,
          guide: guide,
          onOpenCare: onOpenCare,
        ),
        if (summary.intervals.isNotEmpty) ...[
          const SizedBox(height: 14),
          _IntervalsCard(
            intervals: summary.intervals.take(4).toList(),
            onViewAll: onOpenHistory,
          ),
        ],
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            'Cycle, fertile window, and wellness notes are informational estimates '
            'calculated locally on your device — not medical advice or contraception.',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: AppColors.mutedInk,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.color,
  });

  final String label;
  final String value;
  final String sublabel;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.mutedInk,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              sublabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.mutedInk,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegularityBanner extends StatelessWidget {
  const _RegularityBanner({required this.summary, required this.onOpenCare});

  final CycleSummary summary;
  final VoidCallback onOpenCare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = summary.regularity;

    final (Color bg, Color fg, IconData icon, String desc) = switch (status) {
      RegularityStatus.regular => (
          AppColors.sageSoft,
          AppColors.sage,
          Icons.check_circle_outline,
          'Variation of ${summary.cycleVariationDays ?? 0}d across logged cycles.',
        ),
      RegularityStatus.slightlyVaried => (
          AppColors.amberSoft,
          AppColors.amber,
          Icons.timeline_outlined,
          'Variation of ${summary.cycleVariationDays ?? 0}d. Mild shifts are common.',
        ),
      RegularityStatus.irregular => (
          AppColors.roseSoft,
          AppColors.roseDark,
          Icons.warning_amber_rounded,
          'Cycles vary widely or fall outside 21–35d. Check Care tips or note symptoms.',
        ),
      RegularityStatus.notEnoughData => (
          AppColors.plumSoft,
          AppColors.plum,
          Icons.auto_graph_outlined,
          'Log 2–3 Start of bleeding dates to measure cycle regularity & gaps.',
        ),
    };

    return Card(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: fg.withValues(alpha: 0.22)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpenCare,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: fg, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}

class _TodayCheckInCard extends StatelessWidget {
  const _TodayCheckInCard({required this.entry, required this.onTap});

  final MensesEntry? entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = entry;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    "Today's check-in",
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text(
                    e == null ? 'Add' : 'Edit',
                    style: const TextStyle(
                      color: AppColors.rose,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (e == null)
                Text(
                  'Track bleeding Start/End, flow, pain, cramps, spotting, mood, or a note — even on non-period days.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.mutedInk,
                    height: 1.4,
                  ),
                )
              else ...[
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (e.isPeriod)
                      _TagPill(
                        label: '${e.bleedingTag.shortLabel} • ${e.flow.label}',
                        bg: AppColors.roseSoft,
                        fg: AppColors.roseDark,
                      ),
                    ...e.symptoms.map(
                      (s) => _TagPill(
                        label: s,
                        bg: AppColors.amberSoft,
                        fg: AppColors.amber,
                      ),
                    ),
                    ...e.moods.map(
                      (m) => _TagPill(
                        label: m,
                        bg: AppColors.plumSoft,
                        fg: AppColors.plum,
                      ),
                    ),
                  ],
                ),
                if (e.hasNote) ...[
                  const SizedBox(height: 8),
                  Text(
                    e.note,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.35),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PhaseWellnessPreview extends StatelessWidget {
  const _PhaseWellnessPreview({
    required this.phase,
    required this.guide,
    required this.onOpenCare,
  });

  final CyclePhase phase;
  final PhaseCareGuide guide;
  final VoidCallback onOpenCare;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.sageSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.restaurant_outlined, size: 18, color: AppColors.sage),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'What to eat & do today',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        guide.headline,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _BulletPreview(icon: Icons.eco_outlined, color: AppColors.sage, text: guide.eatTips.first),
            const SizedBox(height: 6),
            _BulletPreview(icon: Icons.self_improvement_outlined, color: AppColors.plum, text: guide.doTips.first),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onOpenCare,
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('See full Care guide'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BulletPreview extends StatelessWidget {
  const _BulletPreview({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.ink,
                  height: 1.4,
                ),
          ),
        ),
      ],
    );
  }
}

class _IntervalsCard extends StatelessWidget {
  const _IntervalsCard({
    required this.intervals,
    required this.onViewAll,
  });

  final List<CycleInterval> intervals;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Interval between periods',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                  child: const Text('History'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ...intervals.map((item) {
              final badgeBg = item.isTypical ? AppColors.sageSoft : AppColors.amberSoft;
              final badgeFg = item.isTypical ? AppColors.sage : AppColors.amber;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${DateFormat('d MMM').format(item.previousStart)} → '
                            '${DateFormat('d MMM yyyy').format(item.nextStart)}',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Cycle: ${item.cycleLengthDays}d  •  '
                            'Middle gap: ${item.gapBetweenDays}d clean',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _TagPill(label: item.statusLabel, bg: badgeBg, fg: badgeFg),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _TagPill extends StatelessWidget {
  const _TagPill({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
