import 'dart:convert';
import 'package:cocktailbot_app/main.dart';
import 'package:cocktailbot_app/touch_interaction.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('ghost clicks are cancelled even on ordinary Flutter buttons', (
    tester,
  ) async {
    final clicks = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: TouchInteractionScope(
          child: Scaffold(
            body: Row(
              children: [
                ElevatedButton(
                  onPressed: () => clicks.add('left'),
                  child: const Text('Left'),
                ),
                ElevatedButton(
                  onPressed: () => clicks.add('right'),
                  child: const Text('Right'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Left'));
    final ghost = await tester.startGesture(
      tester.getCenter(find.text('Right')),
      kind: PointerDeviceKind.mouse,
    );
    await ghost.up();
    await tester.pump();
    expect(clicks, ['left']);
    await tester.pump(const Duration(milliseconds: 650));
    final mouse = await tester.startGesture(
      tester.getCenter(find.text('Right')),
      kind: PointerDeviceKind.mouse,
    );
    await mouse.up();
    await tester.pump();
    expect(clicks, ['left', 'right']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'ordinary list tiles cannot activate immediately after a finger scroll',
    (tester) async {
      var clicks = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: TouchInteractionScope(
            child: Scaffold(
              body: ListView.builder(
                itemCount: 100,
                itemBuilder: (_, i) =>
                    ListTile(title: Text('Item $i'), onTap: () => clicks++),
              ),
            ),
          ),
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pump();
      await tester.tap(find.byType(ListTile).hitTestable().first);
      await tester.pump();
      expect(clicks, 0);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 650));
      await tester.tap(find.byType(ListTile).hitTestable().first);
      await tester.pump();
      expect(clicks, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final size in [const Size(1024, 600), const Size(390, 844)]) {
    testWidgets(
      'image choice stays open until confirmed and can be changed at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final store = MachineStore(
          client: MockClient((request) async {
            expect(request.url.path, '/api/images/local');
            return http.Response(
              jsonEncode({
                'ok': true,
                'images': [
                  for (var i = 0; i < 50; i++)
                    {
                      'id': '$i',
                      'name': 'Bild $i.png',
                      'source': 'Pictures',
                      'sizeBytes': 100,
                    },
                ],
              }),
              200,
            );
          }),
        );
        UsbImageChoice? result;
        await tester.pumpWidget(
          MaterialApp(
            theme: buildTheme(Brightness.dark, store.appColors),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    result = await showDialog<UsbImageChoice>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => UsbImagePickerDialog(store: store),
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
        final confirm = find.byKey(const ValueKey('image-picker-confirm'));
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
        await tester.tap(find.byKey(const ValueKey('image-choice-0')));
        await tester.pump();
        expect(find.byType(UsbImagePickerDialog), findsOneWidget);
        expect(result, isNull);
        await tester.drag(
          find.byKey(const ValueKey('image-picker-grid')),
          const Offset(0, -150),
        );
        await tester.pumpAndSettle();
        expect(find.byType(UsbImagePickerDialog), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('image-picker-search')),
          'Bild 49.png',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('image-choice-49')));
        await tester.pump();
        expect(result, isNull);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(result?.id, '49');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        store.dispose();
      },
    );
  }
}
