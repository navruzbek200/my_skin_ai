import 'dart:io';

import 'package:flutter/services.dart';
import 'package:real_beauty_ai/data/cosmetic_ingredient_catalog.dart';
import 'package:real_beauty_ai/models/product_analysis_result.dart';

class LocalProductAnalysisService {
  const LocalProductAnalysisService();

  static const _recognitionChannel = MethodChannel(
    'uz.realbeauty.app/product_text',
  );

  /// Sends the local file path to the platform recognizer, never to a server.
  Future<String> recognizeIngredients(File image) async {
    final text = await _recognitionChannel.invokeMethod<String>('recognize', {
      'path': image.path,
    });
    final recognized = text?.trim();
    if (recognized == null || recognized.isEmpty) {
      throw const FormatException('No readable label text');
    }
    return recognized;
  }

  ProductAnalysisResult analyzeIngredients(String text) {
    final label = text.trim().replaceAll('\u00a0', ' ');
    if (label.isEmpty || label.length > 16000) {
      throw const FormatException('No usable ingredient list');
    }

    final header = _ingredientHeader.firstMatch(label);
    var listText = label.substring(header?.end ?? 0).trim();
    final footer = _labelFooter.firstMatch(listText);
    if (footer != null) listText = listText.substring(0, footer.start);
    listText = listText.replaceAll(_ingredientHeader, '\n');

    final ingredients = <ProductIngredient>[];
    final known = <CosmeticIngredientReference>[];
    final flags = <IngredientFlag>[];
    final seen = <String>{};
    for (final name in _ingredientNames(listText)) {
      final reference = _findReference(name);
      if (reference == null && !_looksLikeIngredient(name)) continue;
      if (!seen.add(_ingredientKey(reference?.name ?? name))) continue;

      if (reference == null) {
        ingredients.add(
          ProductIngredient(
            name: name,
            function:
                'Qurilmadagi lug‘atda topilmadi. Yorliqdagi yozuvni tekshiring.',
            rating: 'unknown',
          ),
        );
        continue;
      }

      final caution = _cautionFor(reference.signal);
      ingredients.add(
        ProductIngredient(
          name: reference.name,
          function: reference.functionUz,
          rating: caution == null ? 'neutral' : 'caution',
        ),
      );
      known.add(reference);
      if (caution != null) {
        flags.add(
          IngredientFlag(
            ingredient: reference.name,
            concern: caution,
            severity: 'low',
          ),
        );
      }
    }

    if (ingredients.isEmpty ||
        (known.isEmpty && (header == null || ingredients.length < 2))) {
      throw const FormatException('No usable ingredient list');
    }

    final unknownCount = ingredients.length - known.length;
    final signals = known.map((ingredient) => ingredient.signal).toSet();
    final unknownUz = unknownCount == 0
        ? ''
        : ' $unknownCount ta nom lug‘atda topilmadi. Yorliqni tekshiring.';
    final unknownEn = unknownCount == 0
        ? ''
        : ' $unknownCount entries were not in the local glossary. Check the label.';
    return ProductAnalysisResult(
      ingredients: List.unmodifiable(ingredients),
      keyIngredients: known
          .where(
            (item) =>
                item.signal == CosmeticIngredientSignal.moisture ||
                item.signal == CosmeticIngredientSignal.oilCare,
          )
          .take(6)
          .map((item) => item.name)
          .toList(growable: false),
      skinTypeSuitability: known.isEmpty ? const {} : _skinTypeNotes(signals),
      flags: List.unmodifiable(flags),
      recommendationUz:
          '${known.length} ta ingredient qurilmadagi lug‘atda topildi.$unknownUz '
          'Faqat ingredientlar ro‘yxatidan mahsulotning ta’siri, xavfsizligi yoki teringizga '
          'mosligini aniq bilib bo‘lmaydi. Miqdor va mahsulot formulasi ham ahamiyatli.',
      recommendationEn:
          '${known.length} ingredients matched the local glossary.$unknownEn '
          'An ingredient list alone cannot establish how a product will perform or whether '
          'it will suit your skin. Concentrations and the complete formula matter.',
    );
  }
}

final _ingredientHeader = RegExp(
  r'(?:^|[\s(])(?:(?:(?:in)?active[ \t]+)?ingredients?(?:[ \t]+list)?|inci|tarkib[i]?|ingredientlar|состав|ингредиенты)[ \t]*(?::|[–—]|$)',
  caseSensitive: false,
  multiLine: true,
);
final _labelFooter = RegExp(
  r'''(?:^|[\n.;])[ \t]*(?:directions?(?:[ \t]+for[ \t]+use)?|how[ \t]+to[ \t]+use|warnings?|caution|storage|qo[‘’'ʻ]llash(?:[ \t]+usuli)?|ogohlantirish|применение|способ[ \t]+применения|предупреждение)[ \t]*(?::|$)''',
  caseSensitive: false,
  multiLine: true,
);
final _parenthetical = RegExp(r'\([^()]*\)');
final _spaces = RegExp(r'\s+');
final _terminalPunctuation = RegExp(r'[.\s]+$');
final _strengthSuffix = RegExp(r'[ \t]+\d{1,3}(?:[.,]\d+)?[ \t]*%$');
final _commaSpacing = RegExp(r'\s*,\s*(?=[0-9])');
final _slashSpacing = RegExp(r'\s*/\s*');
final _newlines = RegExp(r'[\r\n]+');
final _ingredientCharacters = RegExp(
  r"^[\p{L}\p{M}\p{N} .,'’+/%&()\[\]‐–-]+$",
  unicode: true,
);
final _containsLetters = RegExp(r'\p{L}', unicode: true);
final _numericBoundary = RegExp('[0-9]');

String _ingredientKey(String value) => value
    .toLowerCase()
    .trim()
    .replaceAll(_spaces, ' ')
    .replaceAll(_slashSpacing, '/')
    .replaceAll(_commaSpacing, ',')
    .replaceAll(_terminalPunctuation, '')
    .replaceAll(_strengthSuffix, '');

final _referencesByName = <String, CosmeticIngredientReference>{
  for (final item in cosmeticIngredientCatalog)
    for (final label in [item.name, ...item.aliases])
      _ingredientKey(label): item,
};

CosmeticIngredientReference? _findReference(String text) =>
    _referencesByName[_ingredientKey(text)] ??
    _referencesByName[_ingredientKey(text.replaceAll(_parenthetical, ' '))];

bool _looksLikeIngredient(String text) =>
    text.length >= 2 &&
    text.length <= 90 &&
    _containsLetters.hasMatch(text) &&
    _ingredientCharacters.hasMatch(text);

Iterable<String> _ingredientNames(String listText) sync* {
  for (final part in _ingredientParts(listText)) {
    final lines = part
        .split(_newlines)
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    for (var index = 0; index < lines.length; index++) {
      var name = lines[index];
      if (index + 1 < lines.length && _findReference(name) == null) {
        final joined = '$name ${lines[index + 1]}';
        if (_findReference(joined) != null) {
          name = joined;
          index++;
        }
      }
      yield name.replaceAll(_terminalPunctuation, '');
    }
  }
}

Iterable<String> _ingredientParts(String text) sync* {
  var start = 0;
  var depth = 0;
  for (var index = 0; index < text.length; index++) {
    final character = text[index];
    if (character == '(' || character == '[') depth++;
    if ((character == ')' || character == ']') && depth > 0) depth--;
    if (depth != 0) continue;
    final numericComma =
        character == ',' &&
        index > 0 &&
        index + 1 < text.length &&
        _numericBoundary.hasMatch(text[index - 1]) &&
        _numericBoundary.hasMatch(text[index + 1]);
    if ((character == ',' && !numericComma) ||
        character == ';' ||
        character == '•' ||
        character == '·' ||
        character == '|') {
      yield text.substring(start, index);
      start = index + 1;
    }
  }
  yield text.substring(start);
}

String? _cautionFor(CosmeticIngredientSignal? signal) => switch (signal) {
  CosmeticIngredientSignal.fragrance =>
    'Xushbo‘y moddalarga sezgir terida ta’sirlanish bo‘lishi mumkin.',
  CosmeticIngredientSignal.dryingAlcohol =>
    'Konsentratsiyaga qarab quruq yoki sezgir terini quritishi mumkin.',
  CosmeticIngredientSignal.exfoliant =>
    'Ta’siri formuladagi miqdor va kislotalikka bog‘liq. Sezgir terida ehtiyot bo‘ling.',
  _ => null,
};

Map<String, SkinTypeSuitability> _skinTypeNotes(
  Set<CosmeticIngredientSignal?> signals,
) {
  final hasMoisture = signals.contains(CosmeticIngredientSignal.moisture);
  final hasOilCare = signals.contains(CosmeticIngredientSignal.oilCare);
  final hasFragrance = signals.contains(CosmeticIngredientSignal.fragrance);
  final hasIrritants =
      signals.contains(CosmeticIngredientSignal.dryingAlcohol) ||
      signals.contains(CosmeticIngredientSignal.exfoliant);

  final notes = <String, String>{
    'normal':
        'Mahsulot turi va yo‘riqnomasiga qarang. Yengil loson yoki gel ko‘pincha qulay bo‘ladi.',
    'dry': hasMoisture
        ? 'Yorliqda namlikni ushlashga yordam beradigan ingredient bor. Mahsulot teksturasi ham muhim.'
        : 'Quruq joylar uchun namlovchi krem teksturasi ko‘proq qulay bo‘lishi mumkin.',
    'oily': hasOilCare
        ? 'Yorliqda yog‘li jiloga mo‘ljallangan parvarishda ishlatiladigan ingredient bor. Mahsulot teksturasini ham tekshiring.'
        : 'Yengil gel yoki loson og‘ir kremdan ko‘ra qulayroq bo‘lishi mumkin.',
    'combination':
        'Yog‘li va quruq joylar mahsulotga turlicha reaksiya qilishi mumkin. Tekstura va yorliqdagi ko‘rsatmaga qarang.',
    'sensitive': hasFragrance
        ? 'Tarkibda xushbo‘y ingredient bor. Xushbo‘y moddalarga sezgir bo‘lsangiz, yorliqni tekshiring.'
        : hasIrritants
        ? 'Aniqlangan ayrim ingredientlar sezgir terini ta’sirlantirishi mumkin. To‘liq yorliqni tekshiring.'
        : 'To‘liq tarkibni tekshiring. Yorliqdan shaxsiy ta’sirlanishni oldindan bilib bo‘lmaydi.',
  };
  return Map.unmodifiable({
    for (final note in notes.entries)
      // Keep the existing result model without inventing a numerical score.
      note.key: SkinTypeSuitability(
        type: note.key,
        score: 0,
        reason: note.value,
      ),
  });
}
