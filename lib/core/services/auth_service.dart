import 'package:firebase_auth/firebase_auth.dart';

import '../storage/key_value_store.dart';
import '../utils/ids.dart';

/// The parent account. Starts anonymous; can later be upgraded to Google or
/// Apple sign-in without losing the uid or any progress.
abstract interface class AuthService {
  /// Signs in if needed and returns the account uid.
  Future<String> ensureSignedIn();
}

final class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String> ensureSignedIn() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final credential = await _auth.signInAnonymously();
    return credential.user!.uid;
  }
}

/// A device-only account id, used while Firebase is not connected.
final class LocalAuthService implements AuthService {
  LocalAuthService(this._store);

  static const String _key = 'auth.localUid';

  final KeyValueStore _store;

  @override
  Future<String> ensureSignedIn() async {
    final existing = _store.getString(_key);
    if (existing != null) return existing;
    final uid = 'local-${newId()}';
    await _store.setString(_key, uid);
    return uid;
  }
}
