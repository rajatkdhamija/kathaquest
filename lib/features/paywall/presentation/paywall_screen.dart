import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_state.dart';
import '../../../app/providers.dart';
import '../../../core/constants/links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/katha_button.dart';
import '../../../core/widgets/katha_widgets.dart';
import '../../content/domain/content_models.dart';
import '../../parent_gate/open_link.dart';
import '../../parent_gate/parent_gate.dart';
import '../domain/access.dart';
import '../domain/paywall_models.dart';

/// The products on sale, loaded when the paywall opens.
final storeOfferProvider = FutureProvider.autoDispose<StoreOffer?>(
  (ref) => ref.watch(purchasesServiceProvider).loadOffer(),
);

/// Restores purchases behind the parent gate and says what happened.
Future<void> restorePurchases(BuildContext context, WidgetRef ref) async {
  if (!await requireParent(context, ref)) return;
  final outcome = await ref.read(purchasesServiceProvider).restore();
  if (!context.mounted) return;
  final message = switch (outcome) {
    PurchaseSucceeded(:final entitlements) when entitlements.isNotEmpty => 'Your purchases are restored.',
    PurchaseSucceeded() => 'No Katha Quest purchases were found for this account.',
    PurchaseCancelled() => 'Restore cancelled.',
    PurchaseFailed(:final message) => message,
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// One-time purchases: lifetime all access (preselected, best value) or an
/// epic pack. Buying always asks the parent gate first.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({this.realmId, super.key});

  /// The realm the child was in, whose pack is offered beside lifetime.
  final String? realmId;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  String _selected = Products.lifetime;
  bool _buying = false;

  Future<void> _buy() async {
    if (!await requireParent(context, ref)) return;
    setState(() => _buying = true);
    final outcome = await ref.read(purchasesServiceProvider).buy(_selected);
    if (!mounted) return;
    setState(() => _buying = false);
    switch (outcome) {
      case PurchaseSucceeded():
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unlocked. Enjoy the quests!')));
        goBack(context);
      case PurchaseCancelled():
        break;
      case PurchaseFailed(:final message):
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final offer = ref.watch(storeOfferProvider);
    final access = ref.watch(accessProvider);
    final library = ref.watch(contentProvider).value;
    final realms = [
      for (final realm in library?.realms ?? const <Realm>[])
        if (!realm.isComingSoon && (widget.realmId == null || realm.id == widget.realmId)) realm,
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: 'Unlock quests', onBack: () => goBack(context)),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSizes.pagePadding, 0, AppSizes.pagePadding, 24),
                children: [
                  Text('Every epic, every chapter', style: AppText.title),
                  const SizedBox(height: 10),
                  for (final benefit in const [
                    'Ramayana, Mahabharata and the Sakhis of Guru Nanak Dev Ji',
                    'Every new quest as it arrives, with All access',
                    'Collect every card and value badge',
                    'Pay once and keep it. No subscription.',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle_rounded, color: AppColors.secondary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(child: Text(benefit, style: AppText.body(15))),
                        ],
                      ),
                    ),
                  const SizedBox(height: 8),
                  ...switch (offer) {
                    AsyncData(value: final offer?) => [
                      if (offer[Products.lifetime] case final lifetime?)
                        _PlanCard(
                          title: 'All access',
                          subtitle: 'Every quest, now and in the future',
                          price: lifetime.priceString,
                          badge: 'Best value',
                          owned: access.hasAllAccess,
                          selected: _selected == Products.lifetime,
                          onTap: () => setState(() => _selected = Products.lifetime),
                        ),
                      for (final realm in realms)
                        if (offer[Products.epic(realm.id)] case final pack?)
                          _PlanCard(
                            title: '${realm.title.en} pack',
                            subtitle: 'Every ${realm.title.en} chapter, yours forever',
                            price: pack.priceString,
                            owned: access.ownsRealm(realm.id),
                            selected: _selected == pack.id,
                            onTap: () => setState(() => _selected = pack.id),
                          ),
                    ],
                    AsyncLoading() => [
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
                      ),
                    ],
                    _ => [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text('The store is not reachable right now.', style: AppText.body(16)),
                      ),
                      KathaOutlineButton(label: 'Try again', onPressed: () => ref.invalidate(storeOfferProvider)),
                    ],
                  },
                  const SizedBox(height: 16),
                  if (offer.value != null)
                    KathaButton(
                      label: 'Continue',
                      busy: _buying,
                      onPressed: access.hasAllAccess || (_selected != Products.lifetime && _ownsPack(access))
                          ? null
                          : _buy,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    'One-time purchases. Nothing renews. A grown-up answers a question before any purchase.',
                    style: AppText.muted,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => restorePurchases(context, ref),
                        child: const Text('Restore purchase'),
                      ),
                      TextButton(
                        onPressed: () => openLinkForParent(context, ref, Links.terms),
                        child: const Text('Terms'),
                      ),
                      TextButton(
                        onPressed: () => openLinkForParent(context, ref, Links.privacy),
                        child: const Text('Privacy'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _ownsPack(Access access) => access.ownsRealm(_selected.replaceFirst('epic_', ''));
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.owned,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final String price;
  final String? badge;
  final bool owned;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.cardRadius);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.rightSoft : AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: selected ? AppColors.secondary : AppColors.border, width: 2),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: owned ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(
                    selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                    color: selected ? AppColors.secondary : AppColors.muted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(child: Text(title, style: AppText.display(18))),
                            if (badge != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(badge!, style: AppText.body(12, weight: FontWeight.w800)),
                              ),
                            ],
                          ],
                        ),
                        Text(subtitle, style: AppText.muted),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(owned ? 'Owned' : price, style: AppText.display(18)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
