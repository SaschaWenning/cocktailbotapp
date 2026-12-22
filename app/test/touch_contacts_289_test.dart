import 'package:cocktailbot_app/touch_interaction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a held rejected contact does not lock the scroll recognizer', (
    tester,
  ) async {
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
    final a = await tester.startGesture(const Offset(150, 100), pointer: 81);
    final phantom = await tester.startGesture(
      const Offset(150, 200),
      pointer: 82,
    );
    await tester.pump();
    await a.up();
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThan(100));
    expect(opens, 0);
    await tester.pump(const Duration(seconds: 10));
    await phantom.up();
    await tester.pump();
    expect(opens, 0);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  for (final cancelLast in [false, true]) {
    testWidgets(
      'overlapping contacts cannot open menus and recover after ${cancelLast ? "cancel" : "up"}',
      (tester) async {
        final opened = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            home: TouchInteractionScope(
              child: Scaffold(
                body: Row(
                  children: [
                    ElevatedButton(
                      onPressed: () => opened.add('A'),
                      child: const Text('A'),
                    ),
                    ElevatedButton(
                      onPressed: () => opened.add('B'),
                      child: const Text('B'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final first = await tester.startGesture(
          tester.getCenter(find.text('A')),
          pointer: 21,
        );
        final second = await tester.startGesture(
          tester.getCenter(find.text('B')),
          pointer: 22,
        );
        await second.up();
        await tester.pump();
        // Even if only the first finger is left, it must not activate on up.
        if (cancelLast) {
          await first.cancel();
        } else {
          await first.up();
        }
        await tester.pump();
        expect(opened, isEmpty);
        await tester.tap(find.text('B'));
        await tester.pump();
        expect(opened, ['B']);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'a new contact works while an already rejected contact is still held',
    (tester) async {
      var starts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TouchInteractionScope(
            child: Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => starts++,
                  child: const Text('Start'),
                ),
              ),
            ),
          ),
        ),
      );
      final point = tester.getCenter(find.text('Start'));
      final a = await tester.startGesture(point, pointer: 31);
      final b = await tester.startGesture(point, pointer: 32);
      await b.up();
      final c = await tester.startGesture(point, pointer: 33);
      await a.up();
      await c.up();
      await tester.pump();
      expect(starts, 1);
      await tester.tap(find.text('Start'));
      await tester.pump();
      expect(starts, 2);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
