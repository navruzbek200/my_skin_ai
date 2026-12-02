import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:real_beauty_ai/models/ai_skin_scores.dart';
import 'package:real_beauty_ai/models/product_analysis_result.dart';
import 'package:real_beauty_ai/services/skin_api_service.dart';

void main() {
  test('no-face response does not require scores', () {
    final result = AiSkinAnalysisResult.fromJson({'face_detected': false});

    expect(result.faceDetected, isFalse);
    expect(result.scores, isEmpty);
  });

  test('missing API configuration prevents a photo upload', () async {
    final api = SkinApiService();
    final image = File('does-not-exist.jpg');

    await expectLater(api.analyzeFace(image), throwsStateError);
    await expectLater(api.analyzeProduct(image), throwsStateError);
  });

  test('a detected face must have scores', () {
    expect(
      () => AiSkinAnalysisResult.fromJson({
        'face_detected': true,
        'scores': <String, dynamic>{},
      }),
      throwsFormatException,
    );
  });

  test('an API error payload is not a product analysis result', () {
    expect(
      () => ProductAnalysisResult.fromJson({'error': 'unreadable label'}),
      throwsFormatException,
    );
  });
}
