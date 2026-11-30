import 'package:flutter_test/flutter_test.dart';

import 'helpers/test_app.dart';

void main() {
  testWidgets('opens on the quest map and switches between the three tabs', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(find.text('Choose your quest'), findsOneWidget);
    expect(find.text('Saving on this device (Firebase not connected)'), findsOneWidget);
    expect(find.text('Content: 5 realms, 2 chapters, 2 cards'), findsOneWidget);

    await tester.tap(find.text('Cards'));
    await tester.pumpAndSettle();
    expect(find.text('My cards'), findsOneWidget);

    await tester.tap(find.text('Parent'));
    await tester.pumpAndSettle();
    expect(find.text('Parent settings'), findsOneWidget);

    await tester.tap(find.text('Quests'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your quest'), findsOneWidget);
  });
}
