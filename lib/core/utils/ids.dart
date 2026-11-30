import 'dart:math';

final Random _random = Random.secure();

/// A random 20-character id, the same length Firestore uses for document ids.
String newId() {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(20, (_) => alphabet[_random.nextInt(alphabet.length)]).join();
}
