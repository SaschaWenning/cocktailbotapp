import 'package:cocktailbot_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final size in [
    const Size(1024, 600),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets(
      'three note lines stay visible and Enter adds another line at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
      var text = 'Minze\nLimette\nEis';
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: StatefulBuilder(
                  builder: (_, update) => CocktailBotVirtualKeyboard(
                    colors: AppColorThemeConfig.defaults(),
                    numeric: false,
                    multiline: true,
                    shift: false,
                    value: TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(offset: text.length),
                    ),
                    obscureText: false,
                    onCharacter: (_) {},
                    onBackspace: () {},
                    onClear: () {},
                    onSpace: () {},
                    onEnter: () => update(() => text += '\n'),
                    onDone: () {},
                    onClose: () {},
                    onShift: () {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final preview = find.byKey(const ValueKey('keyboard-preview-text'));
        final viewport = find.byKey(const ValueKey('keyboard-preview-scroll'));
        expect(tester.widget<Text>(preview).maxLines, isNull);
        expect(
          tester.widget<SingleChildScrollView>(viewport).scrollDirection,
          Axis.vertical,
        );
        expect(
          tester.getSize(preview).height,
          lessThanOrEqualTo(tester.getSize(viewport).height),
        );
        expect(tester.widget<Text>(preview).data, '$text▌');
        await tester.tap(find.byKey(const ValueKey('virtual-key-Enter')));
        await tester.pump();
        expect(text.endsWith('\n'), isTrue);
        expect(tester.widget<Text>(preview).data, '$text▌');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
