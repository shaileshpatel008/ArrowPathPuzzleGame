// The 30-day reel plan. Hooks and captions live in marketing/INSTAGRAM_PLAN.md;
// keep the ids and hooks here in sync with it.
import 'package:arrowpathpuzzle/app/data/game/puzzle.dart';

class ReelSpec {
  const ReelSpec(
    this.id,
    this.lang,
    this.hook, {
    required this.shape,
    this.size = 16,
    this.rows,
    this.cols,
    this.seed = 7,
    this.difficulty = Difficulty.normal,
    this.maxLength = 8,
    this.slowTaps = 5,
    this.crash = true,
    this.cascade = 3.4,
  });

  final String id;

  /// `en` or `hi`.
  final String lang;

  /// Hook text; `true` parts are highlighted.
  final List<(String, bool)> hook;
  final String shape;
  final int size;
  final int? rows;
  final int? cols;
  final int seed;
  final Difficulty difficulty;
  final int maxLength;
  final int slowTaps;
  final bool crash;

  /// Seconds for the fast part of the clear.
  final double cascade;

  bool get reveal => shape != 'board';
  double get hookSize => lang == 'hi' ? 84 : 96;
  String get endCta =>
      lang == 'hi' ? 'Google Play पर मुफ़्त' : 'Free on Google Play';
  String get endSub => lang == 'hi' ? 'लिंक बायो में 👆' : 'Link in bio 👆';
}

const _e = Difficulty.easy;
const _h = Difficulty.hard;
const _x = Difficulty.expert;

const reels = <ReelSpec>[
  // ----- Week 1 ---------------------------------------------------------------
  ReelSpec(
    '01_only_1_percent',
    'en',
    [('Only ', false), ('1%', true), (' of people\ncan clear this', false)],
    shape: 'heart',
    difficulty: _h,
    seed: 11,
  ),
  ReelSpec(
    '02_solve_puzzle',
    'en',
    [('Can you solve\nthis ', false), ('puzzle', true), ('?', false)],
    shape: 'star',
    seed: 3,
  ),
  ReelSpec(
    '03_right_arrow',
    'en',
    [('Tap the right arrow\nor ', false), ('CRASH', true)],
    shape: 'board',
    size: 12,
    rows: 16,
    cols: 12,
    seed: 5,
  ),
  ReelSpec(
    '04_see_picture',
    'en',
    [('Clear the arrows,\nsee the ', false), ('picture', true)],
    shape: 'cat',
    seed: 4,
  ),
  ReelSpec(
    '05_wait_picture',
    'en',
    [('Wait for the ', false), ('picture', true), ('…', false)],
    shape: 'butterfly',
    size: 18,
    seed: 9,
  ),
  ReelSpec(
    '06_genius_only',
    'en',
    [('Only a ', false), ('genius', true), ('\ncan solve this', false)],
    shape: 'board',
    size: 14,
    rows: 20,
    cols: 14,
    difficulty: _x,
    seed: 8,
  ),
  ReelSpec(
    '07_asmr',
    'en',
    [('Satisfying ', false), ('ASMR', true), (' clear', false)],
    shape: 'rocket',
    size: 18,
    difficulty: _x,
    seed: 2,
    crash: false,
    slowTaps: 3,
    cascade: 4.2,
  ),

  // ----- Week 2 ---------------------------------------------------------------
  ReelSpec(
    '08_guess_picture',
    'en',
    [('Guess the ', false), ('picture', true), ('\nbefore it ends', false)],
    shape: 'gift',
    seed: 6,
  ),
  ReelSpec(
    '09_think_smart',
    'en',
    [('Think you\'re ', false), ('smart', true), ('?\nSolve this', false)],
    shape: 'owl',
    seed: 12,
  ),
  ReelSpec(
    '10_level_200',
    'en',
    [('Level ', false), ('200', true), (' be like…', false)],
    shape: 'board',
    rows: 22,
    cols: 16,
    difficulty: _x,
    seed: 21,
    slowTaps: 4,
  ),
  ReelSpec(
    '11_first_move',
    'en',
    [('Can you find the\n', false), ('first', true), (' move?', false)],
    shape: 'heart',
    size: 18,
    seed: 14,
  ),
  ReelSpec(
    '12_snowman',
    'en',
    [('Free the ', false), ('snowman', true), (' ⛄', false)],
    shape: 'snowman',
    seed: 5,
  ),
  ReelSpec(
    '13_90_percent',
    'en',
    [('90%', true), (' of people\nget stuck here', false)],
    shape: 'fish',
    difficulty: _h,
    seed: 10,
  ),
  ReelSpec(
    '14_relax',
    'en',
    [('Relax and ', false), ('watch', true), (' 🎧', false)],
    shape: 'whale',
    size: 18,
    difficulty: _x,
    seed: 3,
    crash: false,
    slowTaps: 3,
    cascade: 4.4,
  ),

  // ----- Week 3 ---------------------------------------------------------------
  ReelSpec(
    '15_wrong_arrow',
    'en',
    [("Don't tap the\n", false), ('wrong', true), (' arrow', false)],
    shape: 'cat',
    size: 18,
    difficulty: _h,
    seed: 15,
  ),
  ReelSpec('16_christmas_tree', 'en', [
    ('Build the ', false),
    ('Christmas tree', true),
    (' 🎄', false),
  ], shape: 'pine'),
  ReelSpec(
    '17_order_matters',
    'en',
    [('Tap ', false), ('order', true), (' matters', false)],
    shape: 'board',
    size: 12,
    rows: 16,
    cols: 12,
    difficulty: _e,
    seed: 17,
  ),
  ReelSpec(
    '18_sharp_eyes',
    'en',
    [('You need sharp\n', false), ('eyes', true), (' for this 👀', false)],
    shape: 'butterfly',
    seed: 18,
  ),
  ReelSpec(
    '19_crown',
    'en',
    [('Only geniuses\nget the ', false), ('crown', true), (' 👑', false)],
    shape: 'crown',
    difficulty: _h,
    seed: 19,
  ),
  ReelSpec(
    '20_3_minutes',
    'en',
    [('Clear this in\n', false), ('3 minutes', true), ('?', false)],
    shape: 'board',
    size: 14,
    rows: 20,
    cols: 14,
    difficulty: _h,
    seed: 20,
  ),
  ReelSpec(
    '21_most_satisfying',
    'en',
    [('Most ', false), ('satisfying', true), ('\npuzzle ever', false)],
    shape: 'lotus',
    size: 18,
    difficulty: _x,
    seed: 4,
    crash: false,
    slowTaps: 3,
    cascade: 4.2,
  ),

  // ----- Week 4 ---------------------------------------------------------------
  ReelSpec(
    '22_rate_level',
    'en',
    [('Rate this level\n', false), ('1 to 10', true)],
    shape: 'snowflake',
    seed: 22,
  ),
  ReelSpec(
    '23_kids_can',
    'en',
    [('Kids solve this.\n', false), ('Can you?', true)],
    shape: 'apple',
    difficulty: _e,
    seed: 23,
  ),
  ReelSpec(
    '24_which_first',
    'en',
    [('Which arrow goes\n', false), ('first', true), ('?', false)],
    shape: 'octopus',
    size: 18,
    difficulty: _h,
    seed: 24,
  ),
  ReelSpec(
    '25_rocket',
    'en',
    [('Launch the ', false), ('rocket', true), (' 🚀', false)],
    shape: 'rocket',
    seed: 25,
  ),
  ReelSpec(
    '26_hardest',
    'en',
    [('The ', false), ('hardest', true), (' level\nin the game', false)],
    shape: 'board',
    rows: 22,
    cols: 16,
    difficulty: _x,
    seed: 26,
    slowTaps: 4,
  ),
  ReelSpec(
    '27_calming',
    'en',
    [('The most ', false), ('calming', true), ('\npuzzle ⭐', false)],
    shape: 'star',
    size: 18,
    difficulty: _x,
    seed: 27,
    crash: false,
    slowTaps: 3,
    cascade: 4.2,
  ),
  ReelSpec(
    '28_slow_steady',
    'en',
    [('Slow and steady\n', false), ('wins', true), (' 🐢', false)],
    shape: 'turtle',
    seed: 28,
  ),

  // ----- Days 29–30 ------------------------------------------------------------
  ReelSpec(
    '29_new_year',
    'en',
    [('First ', false), ('challenge', true), ('\nof the new year', false)],
    shape: 'gift',
    size: 18,
    difficulty: _h,
    seed: 29,
  ),
  ReelSpec(
    '30_beat_it',
    'en',
    [('Day 30: can you\n', false), ('beat', true), (' it?', false)],
    shape: 'planet',
    size: 18,
    difficulty: _x,
    seed: 30,
  ),
];
