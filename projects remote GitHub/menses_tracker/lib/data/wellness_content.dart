import '../utils/cycle_stats.dart';

/// Offline, general wellness guidance for a specific cycle phase.
class PhaseCareGuide {
  const PhaseCareGuide({
    required this.headline,
    required this.eatTips,
    required this.doTips,
    required this.note,
  });

  final String headline;
  final List<String> eatTips;
  final List<String> doTips;
  final String note;
}

/// Returns phase-specific general food and habit guidance (100% offline).
PhaseCareGuide careGuideForPhase(CyclePhase phase) {
  return switch (phase) {
    CyclePhase.menstrual => const PhaseCareGuide(
        headline: 'Rest, warmth & iron replenishment',
        eatTips: <String>[
          'Iron-rich foods: spinach, lentils (dal), chickpeas, dates, eggs, or lean meat paired with vitamin C (lemon, amla, orange).',
          'Warm, easy-to-digest meals: khichdi, soups, ginger or chamomile tea to ease bloating and cramps.',
          'Magnesium sources: dark chocolate (70%+), bananas, pumpkin seeds, almonds.',
        ],
        doTips: <String>[
          'Use a warm heating pad on your lower abdomen or lower back for cramp comfort.',
          'Choose gentle movement: light walking, stretching, or restorative yoga.',
          'Prioritize extra water and 7–9 hours of restful sleep.',
        ],
        note: 'Log Start of bleeding, daily flow, End of bleeding, pain, and mood to spot patterns.',
      ),
    CyclePhase.follicular => const PhaseCareGuide(
        headline: 'Build steady energy & nourish follicles',
        eatTips: <String>[
          'Fresh vegetables, berries, citrus, sprouts, and whole grains for steady B-vitamins and fiber.',
          'Quality protein: paneer, curd/yogurt, eggs, tofu, beans, or fish.',
          'Healthy fats: flaxseeds, walnuts, chia seeds, olive oil, or ghee in moderation.',
        ],
        doTips: <String>[
          'Good window for strength training, brisk walks, cycling, or active routines.',
          'Maintain consistent meal and sleep times to support hormone rhythm.',
          'Check for any unusual mid-cycle pain or spotting and log it.',
        ],
        note: 'Energy often rises as bleeding ends and estrogen gradually climbs.',
      ),
    CyclePhase.fertile || CyclePhase.ovulation => const PhaseCareGuide(
        headline: 'Hydration, antioxidants & peak window care',
        eatTips: <String>[
          'Colorful antioxidant-rich foods: tomatoes, bell peppers, berries, broccoli, leafy greens.',
          'Zinc & folate foods: chickpeas, pumpkin seeds, sunflower seeds, eggs, spinach.',
          'Drink plenty of water and coconut water to stay hydrated.',
        ],
        doTips: <String>[
          'Note mild one-sided lower belly twinges, mood shifts, or spotting if you notice them.',
          'Stay active with workouts you enjoy, balanced with proper cooldown and rest.',
          'If planning pregnancy, calendar estimates are only approximate — track for multiple cycles.',
        ],
        note: 'Fertile estimates assume ovulation happens about 14 days before the next period.',
      ),
    CyclePhase.luteal => const PhaseCareGuide(
        headline: 'Calm cravings, mood & pre-period comfort',
        eatTips: <String>[
          'Complex carbs to curb cravings: oats, brown rice, sweet potato, whole-wheat roti, ragi.',
          'Reduce excess salt, refined sugar, and late caffeine if bloating or irritability hits.',
          'Calcium & vitamin B6 foods: milk/curd, sesame seeds, bananas, roasted chana, leafy greens.',
        ],
        doTips: <String>[
          'Switch to moderate exercise (pilates, swimming, brisk walks) when fatigue builds.',
          'Practice wind-down habits: deep breathing, journaling, reducing late-night screen time.',
          'Log PMS symptoms (cramps, acne, headaches, mood) so your next cycle feels predictable.',
        ],
        note: 'Small daily habits before bleeding starts often ease cramps and mood swings.',
      ),
    CyclePhase.unknown => const PhaseCareGuide(
        headline: 'Start logging to personalize your daily guide',
        eatTips: <String>[
          'Balanced plates: half colorful vegetables, a quarter protein, a quarter whole grains.',
          'Healthy fats (nuts, seeds, fish) and iron-rich foods throughout the month.',
          'Stay consistently hydrated and limit ultra-processed foods.',
        ],
        doTips: <String>[
          'Tap any day on the Calendar to tag Start of bleeding, End of bleeding, symptoms, or mood.',
          'Keep regular sleep and wake times to support cycle regularity.',
          'Track for 2–3 cycles so CycleNote can calculate your real average interval.',
        ],
        note: 'All guidance is built into the app offline — no internet connection required.',
      ),
  };
}

/// Actionable habits that support healthy, more regular menstrual cycles.
const List<({String title, String detail})> kRegularityGuide = <({String title, String detail})>[
  (
    title: 'Regular, balanced meals',
    detail: 'Avoid skipping meals or extreme dieting. Pair protein, fiber, and healthy fats (nuts, flax, sesame, olive oil) to keep blood sugar and hormones steadier.',
  ),
  (
    title: 'Key nutrients for cycle health',
    detail: 'Focus on iron (greens, dal, dates), vitamin D (safe morning sunlight), magnesium (seeds, bananas), calcium (curd, ragi, sesame), and omega-3s (walnuts, chia, flax, fish).',
  ),
  (
    title: 'Consistent sleep schedule',
    detail: 'Aim for 7–9 hours nightly and wake around the same time. Chronic poor sleep can delay ovulation and make intervals unpredictable.',
  ),
  (
    title: 'Manage stress gently',
    detail: 'High stress can temporarily delay or skip periods. Short daily walks, slow breathing, journaling, or stretching can help lower tension.',
  ),
  (
    title: 'Steady, moderate movement',
    detail: 'Regular walking, yoga, or moderate exercise supports healthy circulation. Very intense over-training without enough fuel can disrupt cycles.',
  ),
  (
    title: 'Track non-period clues',
    detail: 'Logging mid-cycle spotting, pelvic pain, headaches, fatigue, and mood helps you notice patterns early and share accurate dates with a doctor.',
  ),
];

/// Clear signs to consult a qualified clinician.
const List<String> kDoctorCheckItems = <String>[
  'Cycles consistently shorter than 21 days or longer than 35 days.',
  'Missed periods (other than pregnancy) or gaps that vary widely month to month.',
  'Bleeding lasting longer than 7–8 days, or soaking a pad/tampon every 1–2 hours.',
  'Severe pain or cramps that disrupt daily life or keep worsening.',
  'Unexpected bleeding or spotting between periods, or after intimacy.',
];
