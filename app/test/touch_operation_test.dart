import 'package:cocktailbot_app/main.dart';
import 'package:cocktailbot_app/touch_interaction.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> keyboard(
    WidgetTester tester,
    ValueChanged<String> changed,
  ) async {
    var text = '';
    await tester.pumpWidget(
      MaterialApp(
        home: TouchInteractionScope(
          child: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) {
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: CocktailBotVirtualKeyboard(
                    colors: AppColorThemeConfig.defaults(),
                    numeric: false,
                    shift: false,
                    value: TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(offset: text.length),
                    ),
                    obscureText: false,
                    onCharacter: (letter) {
                      update(() => text += letter);
                      changed(text);
                    },
                    onBackspace: () {},
                    onClear: () {},
                    onSpace: () {},
                    onEnter: () {},
                    onDone: () {},
                    onClose: () {},
                    onShift: () {},
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'recorded QDtech q plus phantom t contact produces no wrong letter and recovers',
    (tester) async {
      var text = '';
      await keyboard(tester, (value) => text = value);
      final q = find.byKey(const ValueKey('virtual-key-q'));
      final t = find.byKey(const ValueKey('virtual-key-t'));
      final first = await tester.startGesture(tester.getCenter(q), pointer: 11);
      await tester.pump(const Duration(milliseconds: 11));
      final phantom = await tester.startGesture(
        tester.getCenter(t),
        pointer: 12,
      );
      await tester.pump(const Duration(milliseconds: 66));
      await phantom.up();
      await tester.pump(const Duration(milliseconds: 21));
      await first.up();
      await tester.pump();
      expect(text, '');
      // Fresh one-finger input must work immediately, with no stuck lock.
      await tester.tap(q);
      await tester.pump();
      expect(text, 'q');
      await tester.tap(find.byKey(const ValueKey('virtual-key-m')));
      await tester.pump();
      expect(text, 'qm');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'held phantom contact does not stall new keyboard taps or activate on late up',
    (tester) async {
      var text = '';
      await keyboard(tester, (value) => text = value);
      final q = find.byKey(const ValueKey('virtual-key-q'));
      final t = find.byKey(const ValueKey('virtual-key-t'));
      final first = await tester.startGesture(tester.getCenter(q), pointer: 71);
      final phantom = await tester.startGesture(
        tester.getCenter(t),
        pointer: 72,
      );
      await tester.pump();
      await first.up();
      await tester.pump();
      expect(text, '');
      // The physical phantom remains held, even over the SAME key recognizer.
      await tester.tap(t);
      await tester.pump();
      await tester.tap(q);
      await tester.pump();
      expect(text, 'tq');
      await tester.pump(const Duration(seconds: 10));
      await phantom.up();
      await tester.pump();
      expect(text, 'tq');
      await tester.tap(q);
      await tester.pump();
      expect(text, 'tqq');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'keyboard ignores stale mouse clicks without dropping rapid touch letters',
    (tester) async {
      var text = '';
      await keyboard(tester, (value) => text = value);
      Future<void> press(String letter, PointerDeviceKind kind) async {
        final point = tester.getCenter(
          find.byKey(ValueKey('virtual-key-$letter')),
        );
        final gesture = await tester.startGesture(point, kind: kind);
        await gesture.up();
        await tester.pump();
      }

      await press('q', PointerDeviceKind.touch);
      await press('m', PointerDeviceKind.mouse);
      await press('w', PointerDeviceKind.touch);
      await press('p', PointerDeviceKind.mouse);
      await press('e', PointerDeviceKind.touch);
      expect(text, 'qwe');
      await tester.pump(const Duration(milliseconds: 650));
      await press('r', PointerDeviceKind.mouse);
      expect(text, 'qwer');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'sliding between distant keys and pointer cancellation type no letters',
    (tester) async {
      var text = '';
      await keyboard(tester, (value) => text = value);
      final first = tester.getCenter(
        find.byKey(const ValueKey('virtual-key-q')),
      );
      final last = tester.getCenter(
        find.byKey(const ValueKey('virtual-key-m')),
      );
      final slide = await tester.startGesture(first);
      await slide.moveTo(last);
      await slide.up();
      await tester.pump();
      final cancelled = await tester.startGesture(first);
      await cancelled.cancel();
      await tester.pump();
      expect(text, isEmpty);
      await tester.tap(find.byKey(const ValueKey('virtual-key-q')));
      await tester.pump();
      expect(text, 'q');
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('small move out and back is not a deliberate tap', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: DeliberateTap(
              onTap: () => taps++,
              child: const SizedBox(width: 200, height: 100),
            ),
          ),
        ),
      ),
    );
    final point = tester.getCenter(find.byType(DeliberateTap));
    final slide = await tester.startGesture(point);
    await slide.moveBy(const Offset(12, 0));
    await slide.moveTo(point);
    await slide.up();
    await tester.pump();
    expect(taps, 0);
    await tester.tap(find.byType(DeliberateTap));
    expect(taps, 1);
  });

  testWidgets('scroll and immediate follow-up touch do not open a cocktail', (
    tester,
  ) async {
    var opens = 0;
    final store = MachineStore()..cocktailsPerPage = 100;
    store.recipes.addAll(
      List.generate(
        30,
        (i) => Recipe(
          id: '$i',
          name: 'Cocktail $i',
          description: '',
          category: DrinkCategory.cocktail,
          parts: [],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: TouchInteractionScope(
          child: Scaffold(
            body: RecipeOverview(
              store: store,
              category: DrinkCategory.cocktail,
              title: 'Cocktails',
              onOpenRecipe: (_, __) => opens++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final point = tester.getCenter(find.byType(RecipeCard).first);
    final drag = await tester.startGesture(point);
    await drag.moveBy(const Offset(0, -180));
    await tester.pump();
    await drag.up();
    await tester.pump(const Duration(milliseconds: 10));
    expect(opens, 0);
    final visible = find.byType(RecipeCard).hitTestable().first;
    await tester.tap(visible);
    await tester.pump();
    expect(opens, 0);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 650));
    await tester.tap(find.byType(RecipeCard).hitTestable().first);
    await tester.pump();
    expect(opens, 1);
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });

  testWidgets(
    'all generic choices keep their selected values and disabled entries',
    (tester) async {
      int? selected = 1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: TouchDropdownField<int>(
                  initialValue: 1,
                  decoration: const InputDecoration(labelText: 'Testauswahl'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Eins')),
                    DropdownMenuItem(
                      value: 2,
                      enabled: false,
                      child: Text('Zwei'),
                    ),
                    DropdownMenuItem(value: 3, child: Text('Drei')),
                  ],
                  onChanged: (value) => selected = value,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(TouchDropdownField<int>));
      await tester.pumpAndSettle();
      expect(find.text('Testauswahl'), findsNWidgets(2));
      await tester.tap(find.text('Zwei'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.tap(find.text('Drei'));
      await tester.pumpAndSettle();
      expect(selected, 3);
      expect(find.text('Drei'), findsOneWidget);
    },
  );

  testWidgets(
    'recipe ingredient choice scrolls, searches and saves a long list',
    (tester) async {
      final store = MachineStore();
      store.ingredients.addAll(
        List.generate(
          50,
          (i) => Ingredient(
            id: 'new-$i',
            name: 'Neue Zutat $i',
            kind: IngredientKind.nonAlcoholic,
          ),
        ),
      );
      final recipe = Recipe(
        id: 'example',
        name: 'Testrezept',
        description: '',
        category: DrinkCategory.cocktail,
        parts: [
          RecipePart(
            ingredientId: store.ingredients.first.id,
            amountMl: 200,
            automatic: true,
          ),
        ],
      );
      store.recipes.add(recipe);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        RecipeEditorPage(store: store, recipe: recipe),
                  ),
                ),
                child: const Text('Editor öffnen'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Editor öffnen'));
      await tester.pumpAndSettle();
      final field = find.byWidgetPredicate(
        (w) => w is TouchDropdownField && w.decoration.labelText == 'Zutat',
      );
      await tester.scrollUntilVisible(
        field,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('pump-ingredient-list')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pump-ingredient-search')),
        'Neue Zutat 49',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Neue Zutat 49'));
      await tester.pumpAndSettle();
      final save = find.text('Änderungen speichern');
      await tester.scrollUntilVisible(
        save,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(save);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(recipe.parts.single.ingredientId, 'new-49');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('machine_state'), contains('new-49'));
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
