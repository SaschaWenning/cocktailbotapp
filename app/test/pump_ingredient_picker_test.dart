import 'package:cocktailbot_app/main.dart';
import 'package:cocktailbot_app/pump_ingredient_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('long list stays open during scrolling and parent rebuilds', (
    tester,
  ) async {
    late StateSetter rebuild;
    PumpIngredientSelection? result;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () async {
                    result = await choosePumpIngredient(
                      context: context,
                      options: List.generate(
                        100,
                        (i) => PumpIngredientOption(
                          id: '$i',
                          name: 'Ingredient $i',
                        ),
                      ),
                      selectedId: '0',
                      translate: (text) => text,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey('pump-ingredient-list')),
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    rebuild(() {});
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    final last = find.byKey(const ValueKey('pump-ingredient-option-99'));
    await tester.scrollUntilVisible(
      last,
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(last);
    await tester.pumpAndSettle();
    expect(result?.id, '99');
    expect(find.byType(Dialog), findsNothing);
  });

  testWidgets('search preserves disabled assignments and fits with keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    PumpIngredientSelection? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await choosePumpIngredient(
                  context: context,
                  options: const [
                    PumpIngredientOption(
                      id: 'gin',
                      name: 'Gin',
                      enabled: false,
                      subtitle: 'Pumpe 5',
                    ),
                    PumpIngredientOption(id: 'juice', name: 'Apfelsaft'),
                  ],
                  selectedId: null,
                  translate: (text) => text,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gin'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.enterText(find.byType(TextField), 'APFEL');
    await tester.pumpAndSettle();
    expect(find.text('Gin'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Apfelsaft'));
    await tester.pumpAndSettle();
    expect(result?.id, 'juice');
  });

  testWidgets('cancel and unassign have distinct results', (tester) async {
    PumpIngredientSelection? result = const PumpIngredientSelection('original');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await choosePumpIngredient(
                  context: context,
                  options: const [
                    PumpIngredientOption(id: null, name: 'Nicht zugeordnet'),
                  ],
                  selectedId: 'original',
                  translate: (text) => text,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nicht zugeordnet'));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.id, isNull);
  });

  testWidgets(
    'calibration stores a selected ingredient and keeps duplicates disabled',
    (tester) async {
      final store = MachineStore();
      store.ingredients.add(
        Ingredient(
          id: 'apple-test',
          name: 'Apfelsaft Test',
          kind: IngredientKind.nonAlcoholic,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 560,
                child: PumpCalibrationCard(
                  store: store,
                  pump: store.pumps.first,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('pump-ingredient-1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Gin');
      await tester.pumpAndSettle();
      final gin = find.byKey(const ValueKey('pump-ingredient-option-gin'));
      expect(tester.widget<ListTile>(gin).enabled, isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('pump-ingredient-search')),
        'Apfelsaft Test',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('pump-ingredient-option-apple-test')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(store.pumps.first.ingredientId, 'apple-test');
      final saved = await SharedPreferences.getInstance();
      expect(saved.getString('machine_state'), contains('apple-test'));
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
