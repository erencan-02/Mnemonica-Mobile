import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mnemonica/main.dart';
import 'package:mnemonica/src/game/modes.dart';
import 'package:mnemonica/src/state/store.dart';
import 'package:mnemonica/src/ui/cards.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> pumpApp(WidgetTester tester, {Map<String, Object> stored = const {}}) async {
  SharedPreferences.setMockInitialValues(stored);
  final store = await AppStore.load();
  // A phone-sized screen.
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(StoreScope(store: store, child: const MnemonicaApp()));
  await tester.pumpAndSettle();
  return store;
}

void main() {
  testWidgets('the menu lists every listed mode', (tester) async {
    await pumpApp(tester);
    for (final mode in menuModes) {
      expect(find.text(mode.title), findsOneWidget);
    }
    expect(find.text('Grid'), findsNothing);
  });

  testWidgets('a question can be answered, is counted, and moves on', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Number → Card'));
    await tester.pumpAndSettle();
    expect(find.text('Question 1 of 52'), findsOneWidget);

    // Tap the first of the four choices.
    await tester.tap(find.byType(PlayingCard).first);
    await tester.pumpAndSettle();
    expect(find.textContaining(RegExp('Correct|Not quite')), findsOneWidget);
    expect(store.deckStats.values.fold(0, (sum, t) => sum + t.attempts), 1);

    await tester.tap(find.text('Next →'));
    await tester.pumpAndSettle();
    expect(find.text('Question 2 of 52'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every mode opens without layout errors', (tester) async {
    final store = await pumpApp(tester);
    for (final mode in menuModes) {
      await tester.tap(find.text(mode.title));
      await tester.pumpAndSettle();
      final total = questionTargets(mode, store.range, store.stack).length;
      expect(find.text('Question 1 of $total'), findsOneWidget, reason: mode.id);
      expect(tester.takeException(), isNull, reason: mode.id);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('settings are restored from storage', (tester) async {
    final store = await pumpApp(
      tester,
      stored: {'mnemonica.settings': '{"stack":"aronson","limitEnabled":true,"start":5,"limit":9}'},
    );
    expect(store.stack.id, 'aronson');
    expect(store.range.positions, [5, 6, 7, 8, 9]);
  });
}
