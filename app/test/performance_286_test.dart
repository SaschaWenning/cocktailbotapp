import 'dart:convert';
import 'dart:typed_data';
import 'package:cocktailbot_app/main.dart';
import 'package:cocktailbot_app/preview_image_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

String source(int id) => 'data:image/jpeg;base64,${base64Encode([id])}';

class CountingStore extends MachineStore {
  final calls = <String, int>{};
  bool unavailable = false;
  int ingredientCalls = 0;
  @override
  RecipeAvailability availabilityFor(
    Recipe recipe, {
    double? targetVolumeMl,
    double? targetAlcoholPercent,
  }) {
    calls.update(recipe.id, (value) => value + 1, ifAbsent: () => 1);
    return unavailable
        ? RecipeAvailability.unavailable
        : RecipeAvailability.available;
  }

  @override
  String? availabilityIngredientName(
    Recipe recipe, {
    double? targetVolumeMl,
    double? targetAlcoholPercent,
  }) {
    ingredientCalls++;
    return 'Changed';
  }

  @override
  double recipeAlcoholPercent(Recipe recipe, {double? targetVolumeMl}) => 10;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'duplicate previews are shared and conversions stay sequential',
    () async {
      var active = 0;
      var maxActive = 0;
      var conversions = 0;
      final cache = PreviewImageCache(
        optimize: (bytes) async {
          active++;
          if (active > maxActive) maxActive = active;
          conversions++;
          await Future<void>.delayed(const Duration(milliseconds: 1));
          active--;
          return Uint8List.fromList(bytes);
        },
      );
      final first = cache.load(source(1));
      expect(identical(first, cache.load(source(1))), isTrue);
      final results = await Future.wait([
        first,
        cache.load(source(2)),
        cache.load(source(3)),
      ]);
      expect(maxActive, 1);
      expect(conversions, 3);
      expect(results.map((bytes) => bytes.single), [1, 2, 3]);
      expect(await cache.load(source(1)), [1]);
      expect(conversions, 3);
    },
  );

  test(
    'bounded preview cache evicts old images and retains recently used ones',
    () async {
      final calls = <int>[];
      final cache = PreviewImageCache(
        maxEntries: 2,
        maxBytes: 4,
        optimize: (bytes) async {
          calls.add(bytes.single);
          return Uint8List.fromList([bytes.single, 0]);
        },
      );
      await cache.load(source(1));
      await cache.load(source(2));
      await cache.load(source(1));
      await cache.load(source(3));
      await cache.load(source(1));
      expect(calls, [1, 2, 3]);
      await cache.load(source(2));
      expect(calls, [1, 2, 3, 2]);
    },
  );

  test(
    'a failed preview does not block the queue and can be retried',
    () async {
      var fails = true;
      final cache = PreviewImageCache(
        optimize: (bytes) async {
          if (bytes.single == 1 && fails) throw StateError('offline');
          return Uint8List.fromList(bytes);
        },
      );
      await expectLater(cache.load(source(1)), throwsStateError);
      expect(await cache.load(source(2)), [2]);
      fails = false;
      expect(await cache.load(source(1)), [1]);
    },
  );

  test(
    'store asks for a real preview once without changing original recipe data',
    () async {
      var requests = 0;
      final store = MachineStore(
        client: MockClient((request) async {
          requests++;
          expect(request.url.path, '/api/images/optimize');
          expect(request.url.queryParameters['preview'], '1');
          expect(request.bodyBytes, [7]);
          return http.Response.bytes([1, 2, 3], 200);
        }),
      );
      final image = source(7);
      expect(await store.previewImages.load(image), [1, 2, 3]);
      expect(await store.previewImages.load(image), [1, 2, 3]);
      expect(image, source(7));
      expect(requests, 1);
      store.dispose();
    },
  );

  testWidgets(
    '500 cocktails stay lazy and recycled cards reuse calculated values',
    (tester) async {
      final store = CountingStore()
        ..cocktailsPerPage = 1000
        ..recipeSortMode = RecipeSortMode.original;
      store.recipes.addAll(
        List.generate(
          500,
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
          home: Scaffold(
            body: AnimatedBuilder(
              animation: store,
              builder: (_, __) => RecipeOverview(
                store: store,
                category: DrinkCategory.cocktail,
                title: 'Cocktails',
                onOpenRecipe: (_, __) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RecipeCard).evaluate().length, lessThan(30));
      expect(store.calls.length, lessThan(30));
      expect(store.ingredientCalls, 0);
      final firstCount = store.calls['0'];
      final scroll = tester
          .widget<CustomScrollView>(find.byType(CustomScrollView))
          .controller!;
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(store.calls['0'], firstCount);
      expect(find.byType(RecipeCard).evaluate().length, lessThan(30));
      store.unavailable = true;
      store.notifyListeners();
      await tester.pumpAndSettle();
      expect(store.calls['0'], firstCount! + 1);
      expect(store.ingredientCalls, greaterThan(0));
      expect(find.textContaining('Changed'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
