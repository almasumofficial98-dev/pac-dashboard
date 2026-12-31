import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/menses_entry.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';
import '../widgets/phase_3d_visual.dart';

/// Playful, low-text Home dashboard built around an animated 3D phase orb,
/// probably next period date, fertile window chance, and a conditional
/// irregularity button that only appears when 2+ starts show irregularity.
class HomeTab extends StatelessWidget {
  const HomeTab({
    super.key,
    required this.summary,
    required this.todayEntry,
    required this.onLogDay,
    required this.onOpenCarePage,
  });

  final CycleSummary summary;
  final MensesEntry? todayEntry;
  final VoidCallback onLogDay;
  final VoidCallback onOpenCarePage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = summary.currentPhase;
    final chance = summary.currentConceiveChance;

    final (Color accent, Color soft, String vibe) = switch (phase) {
      CyclePhase.menstrual => (AppColors.rose, AppColors.roseSoft, 'Cozy days'),
      CyclePhase.follicular => (AppColors.amber, AppColors.amberSoft, 'Fresh energy'),
      CyclePhase.fertile => (AppColors.sage, AppColors.sageSoft, 'Glow days'),
      CyclePhase.ovulation => (AppColors.sage, AppColors.sageSoft, 'Peak glow'),
      CyclePhase.luteal => (AppColors.plum, AppColors.plumSoft, 'Wind down'),
      CyclePhase.unknown => (AppColors.rose, AppColors.roseSoft, 'Welcome'),
    };

    final chanceShort = switch (chance) {
      ConceiveChance.peak => 'Peak chance',
      ConceiveChance.high => 'High chance',
      ConceiveChance.medium => 'Moderate',
      ConceiveChance.low => 'Low chance',
      ConceiveChance.unknown => '—',
    };

    final nextDate = summary.estimatedNextStart;
    final daysUntil = summary.daysUntilNextPeriod;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      children: [
        // Hero animated 3D centerpiece card
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: <Color>[Colors.white, soft.withValues(alpha: 0.78)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: accent.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: [
              // Playful animated 3D character orb
              Phase3DOrb(phase: phase, size: 158),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: accent.withValues(alpha: 0.24)),
                ),
                child: Text(
                  vibe,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                summary.currentCycleDay != null
                    ? 'Day ${summary.currentCycleDay}'
                    : 'Start here',
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  letterSpacing: -0.8,
                ),
              ),
              if (summary.hasTwoNextDates &&
                  nextDate != null &&
                  summary.nextFromLastPeriod != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _NextDateTile(
                        label: 'Probable',
                        dateText: DateFormat('dd MMM').format(nextDate),
                        sublabel: _relativeDaysLabel(
                          daysUntil,
                          fallback: 'Avg ${summary.expectedCycleLength}d',
                        ),
                        bg: Colors.white,
                        accent: AppColors.rose,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _NextDateTile(
                        label: 'Last + 28d',
                        dateText: DateFormat('dd MMM')
                            .format(summary.nextFromLastPeriod!),
                        sublabel: _relativeDaysLabel(
                          summary.daysUntilNextFromLast,
                          fallback: 'Start + 28d',
                        ),
                        bg: Colors.white,
                        accent: AppColors.plum,
                      ),
                    ),
                  ],
                ),
                if (summary.lastPeriodStart != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Avg ${summary.expectedCycleLength}d · '
                    '${DateFormat('dd MMM').format(summary.lastPeriodStart!)} + 28d',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.mutedInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ] else if (nextDate != null) ...[
                const SizedBox(height: 6),
                Text(
                  daysUntil != null && daysUntil >= 0
                      ? 'Next period ${DateFormat('dd MMM').format(nextDate)} · ${daysUntil == 0 ? 'today' : 'in ${daysUntil}d'}'
                      : 'Next period ${DateFormat('dd MMM').format(nextDate)} · ${daysUntil!.abs()}d late',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: AppColors.mutedInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (chance != ConceiveChance.unknown)
                    _QuickPill(
                      icon: Icons.spa_rounded,
                      label: chanceShort,
                      bg: phase == CyclePhase.fertile || phase == CyclePhase.ovulation
                          ? AppColors.sageSoft
                          : Colors.white,
                      fg: phase == CyclePhase.fertile || phase == CyclePhase.ovulation
                          ? AppColors.sage
                          : AppColors.mutedInk,
                    ),
                  if (summary.fertileWindowStart != null &&
                      summary.fertileWindowEnd != null)
                    _QuickPill(
                      icon: Icons.favorite_rounded,
                      label:
                          '${DateFormat('d MMM').format(summary.fertileWindowStart!)}–${DateFormat('d MMM').format(summary.fertileWindowEnd!)}',
                      bg: Colors.white,
                      fg: AppColors.sage,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onLogDay,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: Text(todayEntry == null ? 'Log a day' : 'Tweak today'),
                ),
              ),
            ],
          ),
        ),

        // Conditional irregularity button: ONLY shown when 2+ starts are logged AND irregular.
        if (summary.isIrregular) ...[
          const SizedBox(height: 14),
          _IrregularCareButton(
            variationDays: summary.cycleVariationDays,
            averageCycleLength: summary.averageCycleLength,
            onTap: onOpenCarePage,
          ),
        ],

        const SizedBox(height: 14),

        // Crisp 3-stat numeric strip (zero clutter)
        Row(
          children: [
            Expanded(
              child: _MiniStatCard(
                label: 'Cycle',
                value: summary.averageCycleLength != null
                    ? '${summary.averageCycleLength}d'
                    : '—',
                color: AppColors.rose,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStatCard(
                label: 'Gap',
                value: summary.averageGapBetweenPeriods != null
                    ? '${summary.averageGapBetweenPeriods}d'
                    : '—',
                color: AppColors.sage,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniStatCard(
                label: 'Bleed',
                value: summary.averagePeriodDuration != null
                    ? '${summary.averagePeriodDuration}d'
                    : '—',
                color: AppColors.plum,
              ),
            ),
          ],
        ),

        // Cozy compact chips if user already checked in today
        if (todayEntry != null) ...[
          const SizedBox(height: 14),
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: onLogDay,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Today:',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (todayEntry!.isPeriod)
                      _TinyChip(
                        text: '${todayEntry!.bleedingTag.shortLabel} · ${todayEntry!.flow.label}',
                        bg: AppColors.roseSoft,
                        fg: AppColors.roseDark,
                      ),
                    ...todayEntry!.symptoms.map(
                      (s) => _TinyChip(text: s, bg: AppColors.amberSoft, fg: AppColors.amber),
                    ),
                    ...todayEntry!.moods.map(
                      (m) => _TinyChip(text: m, bg: AppColors.plumSoft, fg: AppColors.plum),
                    ),
                    if (todayEntry!.hasNote)
                      _TinyChip(
                        text: todayEntry!.note,
                        bg: AppColors.background,
                        fg: AppColors.ink,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _IrregularCareButton extends StatelessWidget {
  const _IrregularCareButton({
    required this.variationDays,
    required this.averageCycleLength,
    required this.onTap,
  });

  final int? variationDays;
  final int? averageCycleLength;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = (variationDays != null && variationDays! > 0)
        ? '${variationDays}d swing · Tap to see what helps'
        : averageCycleLength != null
            ? '${averageCycleLength}d cycle · Tap to see what helps'
            : 'Tap to see what helps';

    return Material(
      color: AppColors.amberSoft,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.amber.withValues(alpha: 0.45), width: 1.4),
          ),
          child: Row(
            children: [
              const Care3DBadge(
                icon: Icons.restaurant_rounded,
                lightColor: Color(0xFFFFD3AD),
                deepColor: AppColors.amber,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cycle feels off? Food & tips',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded, color: AppColors.amber),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.mutedInk,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickPill extends StatelessWidget {
  const _QuickPill({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _TinyChip extends StatelessWidget {
  const _TinyChip({required this.text, required this.bg, required this.fg});

  final String text;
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
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: fg, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

String _relativeDaysLabel(int? days, {required String fallback}) {
  if (days == null) return fallback;
  if (days == 0) return 'today';
  if (days > 0) return 'in ${days}d';
  return '${days.abs()}d late';
}

class _NextDateTile extends StatelessWidget {
  const _NextDateTile({
    required this.label,
    required this.dateText,
    required this.sublabel,
    required this.bg,
    required this.accent,
  });

  final String label;
  final String dateText;
  final String sublabel;
  final Color bg;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: accent,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            dateText,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sublabel,
            style: const TextStyle(
              color: AppColors.mutedInk,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

