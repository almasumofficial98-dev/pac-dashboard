import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';

/// Hero Home dashboard card showing current cycle day, phase, fertile/conceive
/// estimate, next period countdown, and quick log action.
class CycleRingCard extends StatelessWidget {
  const CycleRingCard({
    super.key,
    required this.summary,
    required this.onLogToday,
  });

  final CycleSummary summary;
  final VoidCallback onLogToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = summary.currentPhase;
    final chance = summary.currentConceiveChance;

    final accentColor = switch (phase) {
      CyclePhase.menstrual => AppColors.rose,
      CyclePhase.fertile || CyclePhase.ovulation => AppColors.sage,
      CyclePhase.luteal => AppColors.plum,
      CyclePhase.follicular => AppColors.amber,
      CyclePhase.unknown => AppColors.rose,
    };

    final softColor = switch (phase) {
      CyclePhase.menstrual => AppColors.roseSoft,
      CyclePhase.fertile || CyclePhase.ovulation => AppColors.sageSoft,
      CyclePhase.luteal => AppColors.plumSoft,
      CyclePhase.follicular => AppColors.amberSoft,
      CyclePhase.unknown => AppColors.roseSoft,
    };

    final cycleDay = summary.currentCycleDay;
    final expected = summary.expectedCycleLength;
    final progress = cycleDay == null
        ? 0.0
        : (cycleDay / expected).clamp(0.05, 1.0);

    final nextText = _nextPeriodMessage(summary);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[Colors.white, softColor.withValues(alpha: 0.72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: accentColor.withValues(alpha: 0.22)),
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: CustomPaint(
                  painter: _CycleArcPainter(
                    progress: progress,
                    trackColor: accentColor.withValues(alpha: 0.14),
                    progressColor: accentColor,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cycleDay != null ? 'DAY' : 'READY',
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.w700,
                            color: AppColors.mutedInk,
                          ),
                        ),
                        Text(
                          cycleDay != null ? '$cycleDay' : '—',
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.05,
                          ),
                        ),
                        if (cycleDay != null)
                          Text(
                            'of ~$expected',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppColors.mutedInk,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: softColor,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        phase.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      nextText,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          phase == CyclePhase.fertile || phase == CyclePhase.ovulation
                              ? Icons.spa_outlined
                              : Icons.info_outline,
                          size: 15,
                          color: phase == CyclePhase.fertile ||
                                  phase == CyclePhase.ovulation
                              ? AppColors.sage
                              : AppColors.mutedInk,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            'Conceive chance: ${chance.label}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: phase == CyclePhase.fertile ||
                                      phase == CyclePhase.ovulation
                                  ? AppColors.sage
                                  : AppColors.mutedInk,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (summary.fertileWindowStart != null && summary.fertileWindowEnd != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.8),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.eco_outlined, size: 17, color: AppColors.sage),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Estimated fertile window: '
                      '${DateFormat('d MMM').format(summary.fertileWindowStart!)} – '
                      '${DateFormat('d MMM').format(summary.fertileWindowEnd!)}'
                      '${summary.usingDefaultCycleLength ? ' (28d estimate)' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onLogToday,
              icon: const Icon(Icons.edit_calendar_outlined, size: 18),
              label: const Text('Log today'),
            ),
          ),
        ],
      ),
    );
  }

  String _nextPeriodMessage(CycleSummary s) {
    final days = s.daysUntilNextPeriod;
    final next = s.estimatedNextStart;
    if (days == null || next == null) {
      return 'Log your Start of bleeding to unlock cycle day & fertile window.';
    }
    if (s.currentPhase == CyclePhase.menstrual) {
      return 'Bleeding phase active • Take it gentle today';
    }
    if (days > 1) {
      return 'Next period in ~$days days (${DateFormat('d MMM').format(next)})';
    }
    if (days == 1) {
      return 'Period may start tomorrow (${DateFormat('d MMM').format(next)})';
    }
    if (days == 0) {
      return 'Estimated start date is today';
    }
    return '${days.abs()} day${days.abs() == 1 ? '' : 's'} past estimate — log when it starts';
  }
}

class _CycleArcPainter extends CustomPainter {
  const _CycleArcPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CycleArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
