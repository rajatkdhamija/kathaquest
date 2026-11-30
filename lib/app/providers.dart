import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/audio_service.dart';
import '../core/services/media_resolver.dart';
import '../core/storage/key_value_store.dart';
import '../features/content/data/content_repository.dart';
import '../features/content/domain/content_models.dart';
import '../features/paywall/data/purchases_service.dart';
import '../features/profile/data/child_repository.dart';

/// How this build is wired, decided once at start-up.
final class AppEnvironment {
  const AppEnvironment({required this.firebaseReady, this.usesFakeStore = false});

  /// Firebase is configured and initialised.
  final bool firebaseReady;

  /// No RevenueCat key in a debug build: the pretend store is in use.
  final bool usesFakeStore;
}

/// The parent account: a Firebase anonymous account, or a device-only id while
/// Firebase is not connected.
final class Account {
  const Account({required this.uid, required this.isCloud});

  final String uid;

  /// Saved to Firestore (true) or only on this device (false).
  final bool isCloud;
}

Never _notOverridden(String name) => throw UnimplementedError('$name is provided by bootstrap() or a test override');

final environmentProvider = Provider<AppEnvironment>((ref) => _notOverridden('environmentProvider'));

final keyValueStoreProvider = Provider<KeyValueStore>((ref) => _notOverridden('keyValueStoreProvider'));

/// Resolves once sign-in finishes. Screens never wait on it to start.
final accountProvider = FutureProvider<Account>((ref) => _notOverridden('accountProvider'));

final contentRepositoryProvider = Provider<ContentRepository>((ref) => BundledContentRepository());

/// Every realm, chapter and card. Refresh with `ref.invalidate(contentProvider)`.
final contentProvider = FutureProvider<ContentLibrary>((ref) => ref.watch(contentRepositoryProvider).load());

final mediaResolverProvider = Provider<MediaResolver>((ref) => BundledMediaResolver());

final audioServiceProvider = Provider<AudioService>((ref) => _notOverridden('audioServiceProvider'));

final childRepositoryProvider = Provider<ChildRepository>((ref) => _notOverridden('childRepositoryProvider'));

final purchasesServiceProvider = Provider<PurchasesService>((ref) => _notOverridden('purchasesServiceProvider'));

/// The current time. Overridden in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
