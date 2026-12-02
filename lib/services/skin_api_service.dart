import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:real_beauty_ai/core/constants/api_constants.dart';
import 'package:real_beauty_ai/models/ai_skin_scores.dart';
import 'package:real_beauty_ai/models/product_analysis_result.dart';

class SkinApiService {
  final Dio? _dio;

  SkinApiService() : _dio = _createClient();

  static Dio? _createClient() {
    final origin = Uri.tryParse(skinApiBaseUrl.trim());
    if (origin == null ||
        origin.scheme != 'https' ||
        origin.host.isEmpty ||
        origin.authority.contains('@') ||
        (origin.path.isNotEmpty && origin.path != '/') ||
        origin.hasQuery ||
        origin.hasFragment) {
      return null;
    }
    return Dio(
      BaseOptions(
        baseUrl: origin.origin,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        followRedirects: false,
      ),
    );
  }

  Future<bool> healthCheck() async {
    try {
      final response = await _dio?.get('/health');
      return response?.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<AiSkinAnalysisResult> analyzeFace(File imageFile) async =>
      AiSkinAnalysisResult.fromJson(await _upload('/analyze', imageFile));

  Future<ProductAnalysisResult> analyzeProduct(File imageFile) async =>
      ProductAnalysisResult.fromJson(
        await _upload('/analyze-product', imageFile),
      );

  Future<Map<String, dynamic>> _upload(String path, File imageFile) async {
    final dio = _dio;
    if (dio == null) throw StateError('Skin analysis API is not configured');

    final image = await _encodePhoto(imageFile);
    final response = await dio.post<Map<String, dynamic>>(
      path,
      data: FormData.fromMap({'file': image}),
    );
    final data = response.data;
    if (data == null) throw const FormatException('Empty analysis response');
    return data;
  }

  // Re-encode decoded pixels so the upload omits EXIF and the original name.
  Future<MultipartFile> _encodePhoto(File imageFile) async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(imageFile.path);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        const longestSide = 1280;
        if (width <= longestSide && height <= longestSide) {
          return const ui.TargetImageSize();
        }
        return width >= height
            ? const ui.TargetImageSize(width: longestSide)
            : const ui.TargetImageSize(height: longestSide);
      },
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final png = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (png == null) throw const FormatException('Unable to encode image');
        return MultipartFile.fromBytes(
          png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
          filename: 'analysis.png',
          contentType: DioMediaType('image', 'png'),
        );
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
