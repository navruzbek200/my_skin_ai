import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/analysis_style.dart';

Future<bool> confirmAnalysisPhotoUpload(
  BuildContext context, {
  required String disclosure,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      scrollable: true,
      backgroundColor: AnalysisColors.canvas,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Tahlil uchun rasm yuborish'),
      titleTextStyle: Theme.of(dialogContext).textTheme.titleLarge?.copyWith(
        color: AnalysisColors.ink,
        fontWeight: FontWeight.w800,
      ),
      content: Text(disclosure),
      contentTextStyle: Theme.of(
        dialogContext,
      ).textTheme.bodyMedium?.copyWith(color: AnalysisColors.ink, height: 1.5),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          style: TextButton.styleFrom(foregroundColor: AnalysisColors.accent),
          child: const Text('Bekor qilish'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AnalysisColors.accent,
            foregroundColor: AnalysisColors.canvas,
          ),
          child: const Text('Rasmni yuborish'),
        ),
      ],
    ),
  );
  return confirmed == true;
}

String analysisPhotoPickerError(ImageSource source, PlatformException error) {
  final isCamera = source == ImageSource.camera;
  switch (error.code) {
    case 'camera_access_denied':
    case 'camera_access_denied_without_prompt':
    case 'photo_access_denied':
    case 'photo_access_denied_without_prompt':
      return isCamera
          ? 'Kamera ruxsati berilmadi. Galereyadan rasm tanlashingiz yoki qurilma sozlamalarini ochishingiz mumkin.'
          : 'Galereya ruxsati berilmadi. Kamera orqali rasm olishingiz yoki qurilma sozlamalarini ochishingiz mumkin.';
    case 'camera_access_restricted':
    case 'no_available_camera':
      return 'Kamerani ochib bo‘lmadi. Galereyadan rasm tanlang.';
    case 'photo_access_restricted':
      return 'Galereyani ochib bo‘lmadi. Kamera orqali rasm oling.';
    default:
      return 'Rasmni ochib bo‘lmadi. Boshqa rasm bilan qayta urinib ko‘ring.';
  }
}

Future<void> discardAnalysisPhoto(File? photo) async {
  if (photo == null) return;
  await FileImage(photo).evict();

  // The mobile pickers return app-owned temporary copies. A desktop picker
  // can return the user's original file, so never delete it here.
  if (!Platform.isAndroid && !Platform.isIOS) return;
  try {
    await photo.delete();
  } on FileSystemException {
    // The operating system may already have removed the cached copy.
  }
}
