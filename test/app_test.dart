import 'package:flutter_test/flutter_test.dart';
import 'package:kathaquest/features/profile/data/child_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_app.dart';

void main() {
  testWidgets('first launch asks for a first name, then opens the quest map', (tester) async {
    final app = TestApp(children: const []);
    await app.start(tester);
    expect(find.text('Katha Quest'), findsOneWidget);
    expect(find.text('Start my quest'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Meher');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('8–11 · Full story'));
    await tapVisible(tester, find.text('हिन्दी'));
    await tapVisible(tester, find.text('Start my quest'));

    expect(find.text('Choose your quest'), findsOneWidget);
    expect(find.text('Meher · Seeker level 1'), findsOneWidget);
    final saved = await LocalChildRepository(app.store).loadChildren();
    expect(saved.single.name, 'Meher');
    expect(saved.single.language.name, 'hi');
    // Realm titles follow the child's narration language.
    expect(find.text('रामायण'), findsOneWidget);
  });

  testWidgets('the Parent tab asks the parent gate; leaving locks it again', (tester) async {
    final app = TestApp();
    await app.start(tester);

    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Parent settings'), findsNothing);

    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    await passGate(tester);
    expect(find.text('Parent settings'), findsOneWidget);

    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(find.text('My cards'), findsOneWidget);
    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    expect(find.text('Grown-ups only'), findsOneWidget);
  });

  testWidgets('the quest map shows open realms with progress and the coming-soon ones', (tester) async {
    await TestApp().start(tester);
    expect(find.text('Aarav · Seeker level 1'), findsOneWidget);
    expect(find.text('Ramayana'), findsOneWidget);
    expect(find.text('0 of 6 chapters'), findsOneWidget);
    expect(find.text('0 of 7 sakhis'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Jataka tales'), 150);
    expect(find.text('Included in All access'), findsNWidgets(2));
  });
}
