import 'package:cocktailbot_app/main.dart';
import 'package:cocktailbot_app/touch_interaction.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'a reverse drag during scroll cooldown still scrolls immediately',
    (tester) async {
      final controller = ScrollController();
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TouchInteractionScope(
            child: Scaffold(
              body: ListView.builder(
                controller: controller,
                itemCount: 100,
                itemBuilder: (_, i) =>
                    ListTile(title: Text('Item $i'), onTap: () => taps++),
              ),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      // Still inside the post-scroll action cooldown, start a new reverse drag.
      final before = controller.offset;
      final reverse = await tester.startGesture(const Offset(200, 200));
      await reverse.moveBy(const Offset(0, 100));
      await tester.pump();
      await reverse.moveBy(const Offset(0, 100));
      await tester.pump();
      expect(controller.offset, lessThan(before - 50));
      await reverse.up();
      await tester.pumpAndSettle();
      expect(taps, 0);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'overscroll at bottom allows immediate reversal without selecting a row',
    (tester) async {
      final controller = ScrollController();
      var opens = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TouchInteractionScope(
            child: Scaffold(
              body: ListView.builder(
                controller: controller,
                itemCount: 100,
                itemBuilder: (_, i) =>
                    ListTile(title: Text('Row $i'), onTap: () => opens++),
              ),
            ),
          ),
        ),
      );
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final end = controller.offset;
      final beyond = await tester.startGesture(const Offset(200, 400));
      await beyond.moveBy(const Offset(0, -100));
      await tester.pump();
      await beyond.up();
      await tester.pump(const Duration(milliseconds: 16));
      final reverse = await tester.startGesture(const Offset(200, 200));
      await reverse.moveBy(const Offset(0, 100));
      await tester.pump();
      await reverse.moveBy(const Offset(0, 100));
      await tester.pump();
      expect(controller.offset, lessThan(end - 50));
      await reverse.up();
      await tester.pumpAndSettle();
      expect(opens, 0);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets(
    'mouse and touch drags cannot become guarded actions, even returning to start',
    (tester) async {
      var starts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GuardedAction(
                onTap: () => starts++,
                child: FilledButton(
                  onPressed: () => starts += 100,
                  child: const Text('Prepare'),
                ),
              ),
            ),
          ),
        ),
      );
      for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
        final point = tester.getCenter(find.text('Prepare'));
        final gesture = await tester.startGesture(point, kind: kind);
        await gesture.moveBy(const Offset(0, 12));
        await gesture.moveTo(point);
        await gesture.up();
        await tester.pump();
        expect(starts, 0);
      }
      await tester.tap(find.byType(GuardedAction));
      expect(starts, 1);
    },
  );

  testWidgets(
    'entry gate requires a new down after delay, not just a late up',
    (tester) async {
      var starts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: GuardedAction(
                activationDelay: const Duration(milliseconds: 700),
                onTap: () => starts++,
                child: FilledButton(
                  onPressed: () {},
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        ),
      );
      final old = await tester.startGesture(
        tester.getCenter(find.text('Start')),
      );
      await tester.pump(const Duration(milliseconds: 800));
      await old.up();
      await tester.pump();
      expect(starts, 0);
      await tester.tap(find.byType(GuardedAction));
      expect(starts, 1);
    },
  );

  testWidgets(
    'recipe start opens confirmation and cancellation never prepares',
    (tester) async {
      final store = MachineStore();
      final recipe = Recipe(
        id: 'safe',
        name: 'Testdrink',
        description: '',
        category: DrinkCategory.cocktail,
        parts: [],
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (_, child) => TouchInteractionScope(child: child!),
          home: RecipeDetailPage(
            store: store,
            recipe: recipe,
            fallbackAsset: drinkAssets.first,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final start = find.byKey(const ValueKey('recipe-prepare-guard'));
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pump(const Duration(milliseconds: 800));
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('recipe-confirm-prepare')),
        findsOneWidget,
      );
      expect(find.text('Cocktail wird zubereitet'), findsNothing);
      // Repeated immediately forwarded clicks cannot confirm the new dialog.
      await tester.tap(find.byKey(const ValueKey('recipe-confirm-prepare')));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Cocktail wird zubereitet'), findsNothing);
      await tester.tap(find.text('Abbrechen'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Cocktail wird zubereitet'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
