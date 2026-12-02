import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/pages/face_analysis_page.dart';
import 'package:real_beauty_ai/models/ai_skin_scores.dart';
import 'package:real_beauty_ai/services/skin_api_service.dart';

class _MockSkinApiService extends Mock implements SkinApiService {}

void main() {
  const picker = MethodChannel('plugins.flutter.io/image_picker');

  setUpAll(() => registerFallbackValue(File('test-photo.jpg')));

  testWidgets('Face answers shape presentation and upload needs consent', (
    tester,
  ) async {
    final service = _MockSkinApiService();
    when(() => service.analyzeFace(any())).thenAnswer(
      (_) async => const AiSkinAnalysisResult(
        faceDetected: true,
        scores: [
          AiSkinScore(key: 'acne_severity', label: 'Acne', score: 2.3),
          AiSkinScore(key: 'pores', label: 'Pores', score: 7.81),
        ],
      ),
    );
    GetIt.instance.registerSingleton<SkinApiService>(service);
    addTearDown(GetIt.instance.reset);

    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(picker, (call) async {
      calls.add(call);
      return 'assets/face tahlil.jpg';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(picker, null));

    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    Future<void> tapText(String text) async {
      final target = find.text(text);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(const MaterialApp(home: FaceAnalysisScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Galereyadan tanlash'), findsNothing);
    await tapText('Poralar');
    await tapText('Davom etish');
    expect(find.text('Galereyadan tanlash'), findsNothing);
    await tester.tap(find.byTooltip('Orqaga'));
    await tester.pumpAndSettle();
    await tapText('Davom etish');
    await tapText('Tez yog‘lanadi');
    await tapText('Suratga o‘tish');
    expect(calls, isEmpty);
    await tapText('Galereyadan tanlash');
    expect(calls.single.arguments['requestFullMetadata'], false);

    await tapText('Tahlil qilish');
    expect(find.textContaining('My Skin AI serveriga'), findsOneWidget);
    await tapText('Bekor qilish');
    verifyNever(() => service.analyzeFace(any()));

    await tapText('Tahlil qilish');
    await tapText('Rasmni yuborish');
    verify(() => service.analyzeFace(any())).called(1);

    final pores = find.text('Poralar');
    final acne = find.text('Akne darajasi');
    await tester.ensureVisible(pores);
    expect(tester.getTopLeft(pores).dy, lessThan(tester.getTopLeft(acne).dy));
    expect(find.text('7.81 / 10'), findsOneWidget);
    expect(find.textContaining('Yengil, yog‘siz namlagich'), findsOneWidget);
    expect(
      find.textContaining('American Academy of Dermatology'),
      findsOneWidget,
    );
  });
}
