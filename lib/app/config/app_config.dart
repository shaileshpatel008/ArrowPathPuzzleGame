/// App-wide constants: identity, links and gameplay tuning.
///
/// Everything you are expected to change before publishing lives in the
/// `config/` folder: this file, [AdConfig] and [IapConfig].
abstract final class AppConfig {
  static const appName = 'Arrow Path Puzzle';
  static const shortName = 'Arrow Path';
  static const plusName = 'Arrow Path Plus';
  static const packageName = 'com.shaileshpatel008.arrowpathpuzzle';

  // Hosted with GitHub Pages from the /docs folder of the repository.
  // Use the same privacy policy URL in Play Console (App content).
  static const privacyPolicyUrl =
      'https://shaileshpatel008.github.io/ArrowPathPuzzleGame/privacy.html';
  static const termsUrl =
      'https://shaileshpatel008.github.io/ArrowPathPuzzleGame/terms.html';

  /// Challenge links open this page, which opens the app (or Play).
  static const challengePageUrl =
      'https://shaileshpatel008.github.io/ArrowPathPuzzleGame/c.html';
  static const supportEmail = 'shaiileshrpatel008@gmail.com';

  static const playStoreUrl =
      'https://play.google.com/store/apps/details?id=$packageName';

  /// Opens Google Play's subscription centre for this app.
  static String manageSubscriptionUrl(String? productId) => productId == null
      ? 'https://play.google.com/store/account/subscriptions'
      : 'https://play.google.com/store/account/subscriptions?sku=$productId&package=$packageName';

  // ----- Gameplay tuning -----------------------------------------------------

  /// Hints a brand-new player starts with.
  static const startingHints = 3;

  /// Hearts per level. Each crash costs one.
  static const heartsPerLevel = 3;

  /// Extra hints Plus members receive every day.
  static const plusDailyHints = 3;

  /// Total number of levels across all chapters.
  static const totalLevels = 200;

  /// Levels 1..[freeLevelsWithoutAds] never show ads or sales prompts.
  static const freeLevelsWithoutAds = 5;

  /// The one-time Plus offer appears after this level is cleared.
  static const plusOfferAfterLevel = 15;

  /// Ask for a Play review after this many wins in a row (players are
  /// happiest then), from [reviewFromLevel], at most [reviewMaxAsks] times
  /// with [reviewGapLevels] levels between asks.
  static const reviewWinsInRow = 3;
  static const reviewFromLevel = 8;
  static const reviewMaxAsks = 3;
  static const reviewGapLevels = 30;

  /// In-app updates: after "Later", don't ask again for this long.
  static const updatePromptCooldown = Duration(hours: 24);

  /// In-app updates: players this many days behind get Play's full-screen
  /// (immediate) update instead of the optional one.
  static const forceUpdateAfterDays = 7;

  /// Daily challenge days needed in one month for the monthly badge.
  static const monthlyBadgeTarget = 20;

  /// Simple pricing: Remove Ads, Plus (one-time lifetime) and hint packs.
  /// Monthly/yearly subscriptions are hidden from sale. Players who already
  /// subscribed keep Plus; set to true to sell subscriptions again.
  static const showSubscriptions = false;

  /// No hearts on campaign levels 1..[noHeartsUntilLevel]: early crashes
  /// only cost stars, so new players never lose a level.
  static const noHeartsUntilLevel = 20;

  /// Launch promotion: every theme is free and the Theme Pack is hidden
  /// from the shop and the Plus perks. Set to false to sell themes again
  /// (players who bought the Theme Pack keep it either way).
  static const allThemesFree = true;
}
