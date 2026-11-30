/// Something the family can buy: an epic pack or lifetime all access.
final class StoreProduct {
  const StoreProduct({required this.id, required this.priceString});

  /// Store product id (`epic_ramayana`, `lifetime_all`).
  final String id;

  /// Price in the store's currency, e.g. `$3.99` or `₹249`.
  final String priceString;
}

/// The products on sale now, by product id.
final class StoreOffer {
  const StoreOffer(this.products);

  final Map<String, StoreProduct> products;

  StoreProduct? operator [](String productId) => products[productId];
}

sealed class PurchaseOutcome {
  const PurchaseOutcome();
}

final class PurchaseSucceeded extends PurchaseOutcome {
  const PurchaseSucceeded(this.entitlements);

  /// Entitlements active after the purchase or restore.
  final Set<String> entitlements;
}

final class PurchaseCancelled extends PurchaseOutcome {
  const PurchaseCancelled();
}

final class PurchaseFailed extends PurchaseOutcome {
  const PurchaseFailed(this.message);

  final String message;
}
