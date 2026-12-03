import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_beauty_ai/services/local_product_analysis_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const service = LocalProductAnalysisService();

  test(
    'reads an ingredient list without its directions or duplicated aliases',
    () {
      final result = service.analyzeIngredients('''
Everyday hydration cream
INGREDIENTS: Aqua/Water/Eau, Glycerin, 1,2-Hexanediol,
Sodium
Hyaluronate, Niacinamide, Uncatalogued Root Extract, Water.
Directions: Apply gently.
''');

      expect(result.ingredients.map((ingredient) => ingredient.name), [
        'Aqua',
        'Glycerin',
        '1,2-Hexanediol',
        'Sodium Hyaluronate',
        'Niacinamide',
        'Uncatalogued Root Extract',
      ]);
      expect(result.ingredients.last.rating, 'unknown');
      expect(result.ingredients.last.function, isNotEmpty);
      expect(result.keyIngredients, containsAll(['Glycerin', 'Niacinamide']));
    },
  );

  test('distinguishes fatty alcohol from drying alcohol and fragrance', () {
    final result = service.analyzeIngredients(
      'Aqua, Cetearyl Alcohol, Alcohol Denat., Fragrance (Parfum)',
    );

    expect(result.flags.map((flag) => flag.ingredient), [
      'Alcohol Denat.',
      'Parfum',
    ]);
    expect(result.ingredients[1].rating, 'neutral');
    expect(result.skinTypeSuitability.keys, [
      'normal',
      'dry',
      'oily',
      'combination',
      'sensitive',
    ]);
    expect(
      result.skinTypeSuitability.values.every((entry) => entry.score == 0),
      isTrue,
    );
    expect(
      result.skinTypeSuitability['sensitive']?.reason,
      contains('xushbo‘y'),
    );
  });

  test('does not guess when a package has no readable ingredient list', () {
    expect(() => service.analyzeIngredients(''), throwsFormatException);
    expect(
      () =>
          service.analyzeIngredients('ADVANCED GLOW\nNet 30 mL\nUse every day'),
      throwsFormatException,
    );
  });

  test('recognizes common ingredient names on a Cyrillic label', () {
    final result = service.analyzeIngredients(
      'Состав: вода, глицерин, ниацинамид, пантенол.\nПрименение: утром.',
    );
    expect(result.ingredients.map((ingredient) => ingredient.name), [
      'Aqua',
      'Glycerin',
      'Niacinamide',
      'Panthenol',
    ]);
  });

  test('keeps active and inactive names from a sunscreen ingredient label', () {
    final result = service.analyzeIngredients('''
Active ingredient: Zinc Oxide 10%, Titanium Dioxide 5%.
Inactive ingredients: Water, Glycerin.
Warnings: For external use only.
''');

    expect(result.ingredients.map((entry) => entry.name), [
      'Zinc Oxide',
      'Titanium Dioxide',
      'Aqua',
      'Glycerin',
    ]);
  });

  test('the photo goes only to the native recognition channel', () async {
    const channel = MethodChannel('uz.realbeauty.app/product_text');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    MethodCall? received;
    messenger.setMockMethodCallHandler(channel, (call) async {
      received = call;
      return '  Aqua, Glycerin\n';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    expect(
      await service.recognizeIngredients(File('/test/label.jpg')),
      'Aqua, Glycerin',
    );
    expect(received?.method, 'recognize');
    expect(received?.arguments, {'path': '/test/label.jpg'});
  });
}
