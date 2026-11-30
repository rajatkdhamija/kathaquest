import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/core/services/auth_service.dart';
import 'package:kathaquest/core/storage/key_value_store.dart';

void main() {
  test('the device-only account keeps the same id across launches', () async {
    final store = MemoryStore();
    final first = await LocalAuthService(store).ensureSignedIn();
    final again = await LocalAuthService(store).ensureSignedIn();
    expect(first, startsWith('local-'));
    expect(again, first);
  });
}
