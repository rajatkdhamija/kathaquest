import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide StoreProduct;

import '../../../core/storage/key_value_store.dart';
import '../domain/access.dart';
import '../domain/paywall_models.dart';

/// One-time purchases: an epic pack per realm (entitlement = realm id) and
/// lifetime all access (`all_access`). No subscriptions.
abstract interface class PurchasesService {
  /// Emits the active entitlements now and on every change.
  Stream<Set<String>> watchEntitlements();

  /// The products on sale, or null when the store is not reachable.
  Future<StoreOffer?> loadOffer();

  Future<PurchaseOutcome> buy(String productId);

  Future<PurchaseOutcome> restore();
}

/// RevenueCat, configured with the public SDK key for this platform. Every
/// product is a package in the current offering.
final class RevenueCatPurchasesService implements PurchasesService {
  RevenueCatPurchasesService._();

  final StreamController<Set<String>> _changes = StreamController<Set<String>>.broadcast();
  final Map<String, Package> _packages = {};
  Set<String> _active = const {};

  static Future<RevenueCatPurchasesService> create({required String apiKey}) async {
    final service = RevenueCatPurchasesService._();
    if (kDebugMode) await Purchases.setLogLevel(LogLevel.debug);
    await Purchases.configure(PurchasesConfiguration(apiKey));
    Purchases.addCustomerInfoUpdateListener(service._update);
    try {
      service._update(await Purchases.getCustomerInfo());
    } on PlatformException {
      // Offline: the listener reports entitlements once the store answers.
    }
    return service;
  }

  void _update(CustomerInfo info) {
    _active = info.entitlements.active.keys.toSet();
    if (kDebugMode) debugPrint('RevenueCat: active entitlements $_active');
    _changes.add(_active);
  }

  @override
  Stream<Set<String>> watchEntitlements() async* {
    yield _active;
    yield* _changes.stream;
  }

  @override
  Future<StoreOffer?> loadOffer() async {
    try {
      final offering = (await Purchases.getOfferings()).current;
      if (offering == null) return null;
      _packages.clear();
      for (final package in offering.availablePackages) {
        // Google Play can add a suffix (`id:base-plan`); the product id is before it.
        _packages[package.storeProduct.identifier.split(':').first] = package;
      }
      return StoreOffer({
        for (final MapEntry(:key, :value) in _packages.entries)
          key: StoreProduct(id: key, priceString: value.storeProduct.priceString),
      });
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PurchaseOutcome> buy(String productId) async {
    final package = _packages[productId];
    if (package == null) return const PurchaseFailed('This is not available right now.');
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _update(result.customerInfo);
      return PurchaseSucceeded(_active);
    } on PlatformException catch (error) {
      if (PurchasesErrorHelper.getErrorCode(error) == PurchasesErrorCode.purchaseCancelledError) {
        return const PurchaseCancelled();
      }
      return PurchaseFailed(error.message ?? 'The purchase did not go through.');
    }
  }

  @override
  Future<PurchaseOutcome> restore() async {
    try {
      _update(await Purchases.restorePurchases());
      return PurchaseSucceeded(_active);
    } on PlatformException catch (error) {
      return PurchaseFailed(error.message ?? 'Purchases could not be restored.');
    }
  }
}

/// A pretend store for debug builds without RevenueCat keys. Uses the launch
/// prices and keeps purchases on the device.
final class FakePurchasesService implements PurchasesService {
  FakePurchasesService(this._store, {this.delay = const Duration(milliseconds: 600)})
    : _active = {...?_store.getString(_key)?.split(',').where((id) => id.isNotEmpty)};

  static const String _key = 'fakeStore.entitlements';

  static const StoreOffer offer = StoreOffer({
    'epic_ramayana': StoreProduct(id: 'epic_ramayana', priceString: r'$3.99'),
    'epic_mahabharata': StoreProduct(id: 'epic_mahabharata', priceString: r'$3.99'),
    'epic_sakhis': StoreProduct(id: 'epic_sakhis', priceString: r'$3.99'),
    Products.lifetime: StoreProduct(id: Products.lifetime, priceString: r'$12.99'),
  });

  final KeyValueStore _store;
  final Duration delay;
  final StreamController<Set<String>> _changes = StreamController<Set<String>>.broadcast();
  Set<String> _active;

  Set<String> get active => _active;

  Future<void> setActive(Set<String> entitlements) async {
    _active = entitlements;
    await _store.setString(_key, entitlements.join(','));
    _changes.add(entitlements);
  }

  @override
  Stream<Set<String>> watchEntitlements() async* {
    yield _active;
    yield* _changes.stream;
  }

  @override
  Future<StoreOffer?> loadOffer() async => offer;

  @override
  Future<PurchaseOutcome> buy(String productId) async {
    await Future<void>.delayed(delay);
    final entitlement = productId == Products.lifetime ? Entitlements.allAccess : productId.replaceFirst('epic_', '');
    await setActive({..._active, entitlement});
    return PurchaseSucceeded(_active);
  }

  @override
  Future<PurchaseOutcome> restore() async => PurchaseSucceeded(_active);
}

/// Release builds without store keys: nothing to buy, nothing unlocked.
final class UnavailablePurchasesService implements PurchasesService {
  const UnavailablePurchasesService();

  @override
  Stream<Set<String>> watchEntitlements() => Stream.value(const {});

  @override
  Future<StoreOffer?> loadOffer() async => null;

  @override
  Future<PurchaseOutcome> buy(String productId) async => const PurchaseFailed('Purchases are not available right now.');

  @override
  Future<PurchaseOutcome> restore() async => const PurchaseFailed('Purchases are not available right now.');
}
