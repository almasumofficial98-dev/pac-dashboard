import 'package:material_ui/material_ui.dart';

import '../data/wellness_content.dart';
import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';

/// Offline Care & Wellness tab: phase-specific food/habits, irregular cycle
/// support tips, and clear guidance on when to see a doctor.
class CareTab extends StatelessWidget {
  const CareTab({super.key, required this.summary});

  final CycleSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = summary.currentPhase;
    final guide = careGuideForPhase(phase);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[AppColors.sageSoft, Colors.white],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.sage.withValues(alpha: 0.22)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.spa_outlined, color: AppColors.sage, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    phase.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.sage,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                guide.headline,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                guide.note,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.mutedInk,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _CareListCard(
          title: 'What to eat right now',
          icon: Icons.restaurant_outlined,
          accent: AppColors.sage,
          softBg: AppColors.sageSoft,
          items: guide.eatTips,
        ),
        const SizedBox(height: 12),
        _CareListCard(
          title: 'What to do right now',
          icon: Icons.self_improvement_outlined,
          accent: AppColors.plum,
          softBg: AppColors.plumSoft,
          items: guide.doTips,
        ),
        const SizedBox(height: 18),
        Text(
          'Maintaining regular cycles',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          'Everyday food and lifestyle habits that gently support a steadier rhythm if cycles feel irregular.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: AppColors.mutedInk,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        ...kRegularityGuide.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.detail,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedInk,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        _CareListCard(
          title: 'When to check with a doctor',
          icon: Icons.medical_information_outlined,
          accent: AppColors.amber,
          softBg: AppColors.amberSoft,
          items: kDoctorCheckItems,
        ),
        const SizedBox(height: 14),
        Text(
          'All wellness guidance is stored offline inside this app for general education only. '
          'It is not medical advice, diagnosis, treatment, or contraception.',
          textAlign: TextAlign.center,
          style: theme.textTheme.labelSmall?.copyWith(
            color: AppColors.mutedInk,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _CareListCard extends StatelessWidget {
  const _CareListCard({
    required this.title,
    required this.icon,
    required this.accent,
    required this.softBg,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final Color softBg;
  final List<String> items;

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
                    color: softBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...items.map(
              (tip) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 6),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tip,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.ink,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
