import '../../content/domain/content_models.dart';

/// RevenueCat entitlement and product ids.
abstract final class Entitlements {
  static const String allAccess = 'all_access';
}

abstract final class Products {
  static const String lifetime = 'lifetime_all';

  static String epic(String realmId) => 'epic_$realmId';
}

/// What this family has bought.
final class Access {
  const Access([this.entitlements = const {}]);

  final Set<String> entitlements;

  bool get hasAllAccess => entitlements.contains(Entitlements.allAccess);

  bool ownsRealm(String realmId) => hasAllAccess || entitlements.contains(realmId);

  /// Free chapters (the first of every realm) are always open.
  bool canPlay(Chapter chapter) => chapter.isFree || ownsRealm(chapter.realmId);
}
