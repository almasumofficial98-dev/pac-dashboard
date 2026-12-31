import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/cycle_stats.dart';
import '../widgets/phase_3d_visual.dart';

/// Dedicated Care & Food page opened from the Home irregularity button.
/// Kept intentionally visual and low-text for quick, comforting scanning.
class CarePage extends StatelessWidget {
  const CarePage({super.key, required this.summary});

  final CycleSummary summary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final eatItems = const <({IconData icon, String title, String hint})>[
      (icon: Icons.eco_rounded, title: 'Iron & greens', hint: 'Spinach, dal, dates, lemon'),
      (icon: Icons.grain_rounded, title: 'Seeds & nuts', hint: 'Flax, sesame, walnuts, chia'),
      (icon: Icons.egg_alt_rounded, title: 'Steady protein', hint: 'Curd, eggs, paneer, beans'),
      (icon: Icons.water_drop_rounded, title: 'Warm fluids', hint: 'Water, ginger tea, soups'),
    ];

    final doItems = const <({IconData icon, String title, String hint})>[
      (icon: Icons.bedtime_rounded, title: 'Sleep rhythm', hint: '7–9 hrs, same wake time'),
      (icon: Icons.directions_walk_rounded, title: 'Gentle moves', hint: 'Walks, yoga, stretching'),
      (icon: Icons.air_rounded, title: 'Slow breath', hint: '5 mins to ease stress'),
      (icon: Icons.event_note_rounded, title: 'Regular meals', hint: 'Don’t skip breakfast'),
    ];

    final doctorChips = const <String>[
      'Cycles < 21d or > 35d',
      'Missed months',
      'Bleeding > 7 days',
      'Severe pain',
      'Mid-cycle bleeding',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Food & rhythm')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[AppColors.amberSoft, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: AppColors.amber.withValues(alpha: 0.25)),
            ),
            child: Row(
              children: [
                const Care3DBadge(
                  icon: Icons.favorite_rounded,
                  lightColor: Color(0xFFFFCBA3),
                  deepColor: AppColors.amber,
                  size: 56,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        summary.cycleVariationDays != null
                            ? '${summary.cycleVariationDays}d swing noticed'
                            : 'Slightly off rhythm',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Easy swaps to help your cycle feel steadier',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Yummy helpers',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.18,
            children: eatItems
                .map(
                  (item) => _VisualTipTile(
                    icon: item.icon,
                    title: item.title,
                    hint: item.hint,
                    light: const Color(0xFF9DE0D2),
                    deep: AppColors.sage,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          Text(
            'Daily rhythm',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.18,
            children: doItems
                .map(
                  (item) => _VisualTipTile(
                    icon: item.icon,
                    title: item.title,
                    hint: item.hint,
                    light: const Color(0xFFD5BEE6),
                    deep: AppColors.plum,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Care3DBadge(
                        icon: Icons.medical_services_rounded,
                        lightColor: Color(0xFFFFB4C2),
                        deepColor: AppColors.rose,
                        size: 38,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Chat with a doctor if',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: doctorChips
                        .map(
                          (text) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.roseSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              text,
                              style: const TextStyle(
                                color: AppColors.roseDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Offline wellness guide • Not medical advice',
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(color: AppColors.mutedInk),
          ),
        ],
      ),
    );
  }
}

class _VisualTipTile extends StatelessWidget {
  const _VisualTipTile({
    required this.icon,
    required this.title,
    required this.hint,
    required this.light,
    required this.deep,
  });

  final IconData icon;
  final String title;
  final String hint;
  final Color light;
  final Color deep;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Care3DBadge(icon: icon, lightColor: light, deepColor: deep, size: 42),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              hint,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: AppColors.mutedInk,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
