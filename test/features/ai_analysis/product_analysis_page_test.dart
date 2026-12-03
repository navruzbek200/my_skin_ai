import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/pages/product_analysis_page.dart';

void main() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');
  const ocr = MethodChannel('uz.realbeauty.app/product_text');
  const photoPath = 'assets/face tahlil.jpg';

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'reads the label locally and analyzes the corrected ingredients',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final ocrCalls = <MethodCall>[];
      messenger.setMockMethodCallHandler(picker, (call) async {
        expect(call.arguments['requestFullMetadata'], isFalse);
        return photoPath;
      });
      messenger.setMockMethodCallHandler(ocr, (call) async {
        ocrCalls.add(call);
        return 'Ingredients: Aqua, Glycerin.';
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(picker, null);
        messenger.setMockMethodCallHandler(ocr, null);
      });

      await tester.pumpWidget(const MaterialApp(home: ProductAnalysisScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(CheckboxListTile), findsNothing);

      final gallery = find.text('Galereyadan tanlash');
      await tester.ensureVisible(gallery);
      await tester.tap(gallery);
      await tester.pumpAndSettle();

      expect(ocrCalls.single.method, 'recognize');
      expect(ocrCalls.single.arguments, {'path': photoPath});
      final editor = find.byType(TextField);
      expect(
        tester.widget<TextField>(editor).controller?.text,
        contains('Glycerin'),
      );
      await tester.ensureVisible(editor);
      await tester.enterText(
        editor,
        'Ingredients: Aqua, Glycerin, Niacinamide.',
      );

      final sensitive = find.widgetWithText(ChoiceChip, 'Sezgir');
      await tester.ensureVisible(sensitive);
      await tester.tap(sensitive);
      await tester.pumpAndSettle();

      final analyze = find.text('Tarkibni tahlil qilish');
      await tester.ensureVisible(analyze);
      await tester.tap(analyze);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Siz tanlagan tur'), findsOneWidget);
      expect(find.text('Barcha ingredientlar (3)'), findsOneWidget);
      expect(find.textContaining('/5'), findsNothing);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets('supports manual analysis after local text recognition fails', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (_) async => photoPath);
    messenger.setMockMethodCallHandler(ocr, (_) async {
      throw PlatformException(code: 'unreadable');
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(picker, null);
      messenger.setMockMethodCallHandler(ocr, null);
    });

    await tester.pumpWidget(const MaterialApp(home: ProductAnalysisScreen()));
    await tester.pumpAndSettle();
    final gallery = find.text('Galereyadan tanlash');
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();

    final editor = find.byType(TextField);
    expect(editor, findsOneWidget);
    expect(tester.widget<TextField>(editor).controller?.text, isEmpty);
    expect(find.textContaining('qo‘lda kiriting'), findsWidgets);
    await tester.ensureVisible(editor);
    await tester.enterText(editor, 'Aqua, Glycerin.');

    final analyze = find.text('Tarkibni tahlil qilish');
    await tester.ensureVisible(analyze);
    await tester.tap(analyze);
    await tester.pumpAndSettle();
    expect(find.text('Barcha ingredientlar (2)'), findsOneWidget);
  });
}
