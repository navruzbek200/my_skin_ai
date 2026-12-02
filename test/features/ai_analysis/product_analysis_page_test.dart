import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/pages/product_analysis_page.dart';
import 'package:real_beauty_ai/models/product_analysis_result.dart';
import 'package:real_beauty_ai/services/skin_api_service.dart';

class _MockSkinApiService extends Mock implements SkinApiService {}

void main() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    registerFallbackValue(File('test-photo.jpg'));
  });

  late _MockSkinApiService service;

  setUp(() {
    service = _MockSkinApiService();
    when(() => service.analyzeProduct(any())).thenAnswer(
      (_) async => const ProductAnalysisResult(
        productName: 'Test mahsuloti',
        productType: 'Yuz kremi',
        ingredients: [
          ProductIngredient(
            name: 'Glycerin',
            function: 'Namlikni ushlab turadi',
            rating: 'good',
          ),
        ],
        keyIngredients: ['Glycerin'],
        skinTypeSuitability: {
          'oily': SkinTypeSuitability(
            type: 'oily',
            score: 2,
            reason: 'Og‘ir krem',
          ),
          'sensitive': SkinTypeSuitability(
            type: 'sensitive',
            score: 5,
            reason: 'Yumshoq tarkib',
          ),
        },
        flags: [],
        recommendationUz: '',
        recommendationEn: '',
      ),
    );
    GetIt.instance.registerSingleton<SkinApiService>(service);
    addTearDown(GetIt.instance.reset);
  });

  testWidgets('Product photos require age and separate upload confirmation', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(picker, (call) async {
      calls.add(call);
      return 'assets/face tahlil.jpg';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    await tester.pumpWidget(const MaterialApp(home: ProductAnalysisScreen()));
    await tester.pumpAndSettle();
    final camera = find.text('Kamera orqali');
    final gallery = find.text('Galereyadan tanlash');
    await tester.ensureVisible(camera);
    await tester.tap(camera);
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
    verifyNever(() => service.analyzeProduct(any()));

    final ageConfirmation = find.byType(CheckboxListTile);
    await tester.ensureVisible(ageConfirmation);
    await tester.tap(ageConfirmation);
    await tester.pumpAndSettle();
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();

    expect(calls, hasLength(1));
    expect(calls.single.method, 'pickImage');
    expect(calls.single.arguments['requestFullMetadata'], false);
    expect(find.byType(AlertDialog), findsNothing);

    final analyze = find.text('Tarkibni tahlil qilish');
    await tester.ensureVisible(analyze);
    await tester.tap(analyze);
    await tester.pumpAndSettle();

    final consent = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.textContaining('Google Gemini API’ning bepul xizmatiga'),
    );
    expect(consent, findsOneWidget);
    final disclosure = tester.widget<Text>(consent).data!;
    expect(disclosure, contains('mahsulotlari va xizmatlarini yaxshilash'));
    expect(disclosure, contains('Google tekshiruvchilari'));
    expect(disclosure, contains('Faqat mahsulot tarkibi yozilgan yorliq'));
    expect(disclosure, contains('shaxsiy, maxfiy yoxud nozik ma’lumotlar'));
    expect(find.text('Rasmni yuborish'), findsOneWidget);
    await tester.tap(find.text('Bekor qilish'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(analyze, findsOneWidget);
    verifyNever(() => service.analyzeProduct(any()));

    await tester.tap(analyze);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rasmni yuborish'));
    await tester.pumpAndSettle();

    verify(() => service.analyzeProduct(any())).called(1);
    expect(find.text('Test mahsuloti'), findsOneWidget);
    expect(find.text('Siz tanlagan tur'), findsNothing);
  });

  testWidgets('Selected skin type appears first in the analysis results', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(picker, (_) async {
      return 'assets/face tahlil.jpg';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: const ProductAnalysisScreen(),
      ),
    );
    await tester.pumpAndSettle();
    final age = find.byType(CheckboxListTile);
    await tester.ensureVisible(age);
    await tester.tap(age);
    await tester.pumpAndSettle();
    final gallery = find.text('Galereyadan tanlash');
    await tester.ensureVisible(gallery);
    await tester.tap(gallery);
    await tester.pumpAndSettle();

    final skinType = find.widgetWithText(ChoiceChip, 'Sezgir');
    expect(skinType, findsOneWidget);
    await tester.ensureVisible(skinType);
    await tester.tap(skinType);
    await tester.pumpAndSettle();

    final analyze = find.text('Tarkibni tahlil qilish');
    await tester.ensureVisible(analyze);
    await tester.tap(analyze);
    await tester.pumpAndSettle();

    final consentScroll = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(Scrollable),
    );
    expect(consentScroll, findsOneWidget);
    final scroll = tester.state<ScrollableState>(consentScroll).position;
    expect(scroll.maxScrollExtent, greaterThan(0));
    await tester.drag(consentScroll, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(scroll.pixels, greaterThan(0));

    await tester.tap(find.text('Rasmni yuborish'));
    await tester.pumpAndSettle();

    expect(find.text('Siz tanlagan tur'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
    final sensitive = tester.getTopLeft(find.text('Yumshoq tarkib'));
    final oily = tester.getTopLeft(find.text('Og‘ir krem'));
    expect(sensitive.dy, lessThan(oily.dy));

    final ingredients = find.text('Barcha ingredientlar (1)');
    await tester.ensureVisible(ingredients);
    await tester.tap(ingredients);
    await tester.pumpAndSettle();
    expect(find.text('Namlikni ushlab turadi'), findsOneWidget);
  });
}
