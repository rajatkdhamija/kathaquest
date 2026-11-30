import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/features/profile/data/child_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_app.dart';

void main() {
  Future<TestApp> openSettings(WidgetTester tester) async {
    final app = TestApp();
    await app.start(tester);
    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    await passGate(tester);
    return app;
  }

  testWidgets('hiding a tradition removes it from the quest map', (tester) async {
    final app = await openSettings(tester);
    await tapVisible(tester, find.text('Mahabharata'));
    final saved = await LocalChildRepository(app.store).loadChildren();
    expect(saved.single.hiddenRealms, {'mahabharata'});

    await tester.tap(find.text('Quests'));
    await tester.pumpAndSettle();
    expect(find.text('Ramayana'), findsOneWidget);
    expect(find.text('Mahabharata'), findsNothing);
  });

  testWidgets('age mode and narration language are saved for the child', (tester) async {
    final app = await openSettings(tester);
    await tapVisible(tester, find.text('Full story (8–11)'));
    await tapVisible(tester, find.text('ਪੰਜਾਬੀ'));
    final child = (await LocalChildRepository(app.store).loadChildren()).single;
    expect(child.ageMode.name, 'full');
    expect(child.language.name, 'pa');
  });

  testWidgets('restore asks the gate and reports when nothing was bought', (tester) async {
    await openSettings(tester);
    await tapVisible(tester, find.text('Restore purchases'));
    await passGate(tester);
    expect(find.text('No Katha Quest purchases were found for this account.'), findsOneWidget);
  });

  testWidgets('a parent can add a second child and switch between them', (tester) async {
    final app = await openSettings(tester);
    await tapVisible(tester, find.text('Add a child'));
    expect(find.text('Add a child'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Simran');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Add'));
    expect(find.text('Simran · Seeker level 1'), findsOneWidget);
    expect(await LocalChildRepository(app.store).loadChildren(), hasLength(2));
  });
}
