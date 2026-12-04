import 'package:get/get.dart';

import '../../../config/app_config.dart';
import '../../../config/iap_config.dart';
import '../../../core/widgets/feedback.dart';
import '../../../data/services/iap_service.dart';
import '../../../data/services/platform_service.dart';
import '../../../data/services/wallet_service.dart';
import '../../../data/services/analytics_service.dart';

class PlusPlan {
  const PlusPlan(
    this.productId,
    this.nameKey,
    this.subKey,
    this.periodKey,
    this.ctaKey,
    this.fineKey, {
    this.tagKey,
  });

  final String productId;
  final String nameKey;
  final String subKey;
  final String periodKey;
  final String ctaKey;
  final String fineKey;
  final String? tagKey;
}

class PlusController extends GetxController {
  final IapService iap = Get.find();
  final WalletService wallet = Get.find();
  final PlatformService platform = Get.find();

  /// True when opened as the one-time offer after level 15.
  late final bool fromOffer = Get.arguments == 'offer';

  static List<PlusPlan> get plans => [
    if (AppConfig.showSubscriptions) ..._subscriptionPlans,
    _lifetime,
  ];

  static const _lifetime = PlusPlan(
    IapConfig.plusLifetime,
    'plan_lifetime',
    'plan_lifetime_sub',
    'once',
    'cta_lifetime',
    'fine_lifetime',
  );

  static const _subscriptionPlans = [
    PlusPlan(
      IapConfig.plusYearly,
      'plan_yearly',
      'plan_yearly_sub',
      'per_year',
      'cta_yearly',
      'fine_yearly',
      tagKey: 'best_value',
    ),
    PlusPlan(
      IapConfig.plusMonthly,
      'plan_monthly',
      'plan_monthly_sub',
      'per_month',
      'cta_monthly',
      'fine_monthly',
    ),
  ];

  final selected = 0.obs;

  PlusPlan get plan => plans[selected.value];

  String priceOf(PlusPlan p) => iap.priceOf(p.productId) ?? '—';

  /// "7-day free trial" when Play offers this player a trial on [p].
  String? trialOf(PlusPlan p) => iap.trials[p.productId]?.label;

  String get ctaText {
    final trial = iap.trials[plan.productId];
    if (trial == null) return plan.ctaKey.tr;
    return 'cta_trial'.trParams({'n': '${trial.days}'});
  }

  String get fineText {
    final trial = iap.trials[plan.productId];
    if (trial == null) return plan.fineKey.trParams({'price': priceOf(plan)});
    final key = plan.productId == IapConfig.plusYearly
        ? 'fine_trial_yearly'
        : 'fine_trial_monthly';
    return key.trParams({'trial': trial.label, 'price': priceOf(plan)});
  }

  void select(int i) => selected.value = i;

  @override
  void onReady() {
    super.onReady();
    AnalyticsService.maybe?.event('view_paywall', {
      'source': fromOffer ? 'offer' : 'menu',
      'trial': iap.trials.isEmpty ? 0 : 1,
    });
  }

  void buy() {
    AnalyticsService.maybe?.event('paywall_checkout', {
      'product_id': plan.productId,
      'trial': iap.trials.containsKey(plan.productId) ? 1 : 0,
    });
    iap.buy(plan.productId);
  }

  Future<void> restore() async {
    final found = await iap.restore();
    AppToast.show(
      found ? 'restore_found'.tr : 'restore_none'.tr,
      tone: found ? ToastTone.good : ToastTone.info,
    );
  }

  void manage() => platform.openUrl(
    AppConfig.manageSubscriptionUrl(wallet.plusProductId.value),
  );

  void close() => Get.back<void>();
}
