import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:image_picker/image_picker.dart';
import 'package:real_beauty_ai/data/sources_data.dart';
import 'package:real_beauty_ai/features/sources/presentation/pages/sources_page.dart';
import 'package:real_beauty_ai/models/ai_skin_scores.dart';
import 'package:real_beauty_ai/services/skin_api_service.dart';

import '../widgets/analysis_style.dart';
import 'ai_analysis_photo.dart';

class FaceAnalysisScreen extends StatefulWidget {
  const FaceAnalysisScreen({super.key});

  @override
  State<FaceAnalysisScreen> createState() => _FaceAnalysisScreenState();
}

enum _FaceStep { focus, skin, photo }

enum _ScreenState { idle, picked, analyzing, done, error }

enum _SkinFeel {
  dry(
    'Tortishadi yoki quruq tuyuladi',
    'Yumshoq tozalash vositasidan foydalaning va yuvinishdan keyin namlagich surting.',
    'aad_dry',
  ),
  oily(
    'Tez yog‘lanadi',
    'Yengil, yog‘siz namlagich tanlab ko‘ring.',
    'aad_oily',
  ),
  combination(
    'Ba’zi joylari quruq, boshqalari yog‘li',
    'Quruq joylarni namlang va yog‘lanadigan joylar uchun yengil teksturani tanlang.',
    'aad_moisturizer',
  ),
  sensitive(
    'Oson achishadi yoki qizaradi',
    'Yangi parvarish vositasini avval terining kichik joyida sinab ko‘ring.',
    'aad_patch_test',
  ),
  balanced(
    'Bir maromda, quruqlik yoki yog‘lilik sezilmaydi',
    'Yumshoq tozalash, namlash va quyoshdan himoyalanishni davom ettiring.',
    'aad_basics',
  ),
  unsure(
    'Hali bilmayman',
    'Teringiz qaysi joylarda tortishishi yoki yog‘lanishini kun davomida kuzating.',
  );

  const _SkinFeel(this.answer, this.careTip, [this.sourceId]);

  final String answer;
  final String careTip;
  final String? sourceId;
}

const _scoreLabels = {
  'acne_severity': 'Akne darajasi',
  'oiliness': 'Teri yog‘liligi',
  'pores': 'Poralar',
  'wrinkles': 'Ajinlar',
  'pigmentation': 'Pigmentatsiya',
  'skin_tone': 'Teri toni',
};

class _FaceAnalysisScreenState extends State<FaceAnalysisScreen> {
  final _picker = ImagePicker();
  _FaceStep _step = _FaceStep.focus;
  _ScreenState _state = _ScreenState.idle;
  String? _focusKey;
  _SkinFeel? _skinFeel;
  File? _imageFile;
  AiSkinAnalysisResult? _result;
  bool _pickingImage = false;
  bool _confirmingUpload = false;

  Future<void> _pickImage(ImageSource source) async {
    if (_step != _FaceStep.photo || _pickingImage) return;
    _pickingImage = true;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
        requestFullMetadata: false,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null) return;
      final image = File(picked.path);
      if (!mounted || _step != _FaceStep.photo) {
        unawaited(discardAnalysisPhoto(image));
        return;
      }
      setState(() {
        _imageFile = image;
        _state = _ScreenState.picked;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AnalysisColors.ink,
          content: Text(analysisPhotoPickerError(source, error)),
        ),
      );
    } finally {
      _pickingImage = false;
    }
  }

  Future<void> _analyze() async {
    final image = _imageFile;
    if (image == null ||
        _confirmingUpload ||
        _state == _ScreenState.analyzing) {
      return;
    }

    _confirmingUpload = true;
    try {
      final allowed = await confirmAnalysisPhotoUpload(
        context,
        disclosure:
            'Selfi terining ko‘rinishini baholash uchun My Skin AI serveriga yuboriladi. '
            'Server rasmni faqat tahlil davomida xotirada qayta ishlaydi va so‘rov tugaganda o‘chiradi. '
            'Selfi boshqa AI xizmatlariga yuborilmaydi.',
      );
      if (!mounted || !allowed || image != _imageFile) return;

      setState(() => _state = _ScreenState.analyzing);
      final result = await GetIt.instance<SkinApiService>().analyzeFace(image);
      if (!mounted) return;
      setState(() {
        _result = result;
        _state = _ScreenState.done;
        _imageFile = null;
      });
      unawaited(discardAnalysisPhoto(image));
    } catch (_) {
      if (!mounted) return;
      setState(() => _state = _ScreenState.error);
    } finally {
      _confirmingUpload = false;
      if (!mounted && _state == _ScreenState.analyzing) {
        unawaited(discardAnalysisPhoto(image));
      }
    }
  }

  void _resetPhoto({bool restart = false}) {
    final image = _imageFile;
    setState(() {
      _imageFile = null;
      _result = null;
      _state = _ScreenState.idle;
      if (restart) {
        _step = _FaceStep.focus;
        _focusKey = null;
        _skinFeel = null;
      }
    });
    unawaited(discardAnalysisPhoto(image));
  }

  bool get _canExit =>
      _step == _FaceStep.focus || _state == _ScreenState.analyzing;

  void _goBack() {
    if (_canExit) {
      Navigator.of(context).maybePop();
    } else if (_state != _ScreenState.idle) {
      _resetPhoto();
    } else {
      setState(() => _step = _FaceStep.values[_step.index - 1]);
    }
  }

  @override
  void dispose() {
    if (_state != _ScreenState.analyzing) {
      unawaited(discardAnalysisPhoto(_imageFile));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final question = _step != _FaceStep.photo;

    return PopScope<void>(
      canPop: _canExit,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_canExit) _goBack();
      },
      child: Scaffold(
        backgroundColor: AnalysisColors.canvas,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: AnalysisColors.canvas,
          foregroundColor: AnalysisColors.ink,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: 'Orqaga',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _goBack,
          ),
          title: const Text(
            'Yuz tahlili',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  if (_state != _ScreenState.done) _buildProgress(),
                  Expanded(
                    child: SingleChildScrollView(
                      key: ValueKey((_step, _state)),
                      primary: false,
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: switch (_step) {
                        _FaceStep.focus => _buildFocusQuestion(),
                        _FaceStep.skin => _buildSkinQuestion(),
                        _FaceStep.photo => _buildPhotoStep(),
                      },
                    ),
                  ),
                  if (question) _buildQuestionAction(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProgress() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (_step.index + 1) / _FaceStep.values.length,
                minHeight: 3,
                backgroundColor: AnalysisColors.border,
                color: AnalysisColors.accent,
                semanticsLabel: 'Tahlil bosqichi',
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${_step.index + 1} / ${_FaceStep.values.length}',
            style: const TextStyle(
              color: AnalysisColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionAction() {
    final focusQuestion = _step == _FaceStep.focus;
    final canContinue = focusQuestion ? _focusKey != null : _skinFeel != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: _primaryButton(
        focusQuestion ? 'Davom etish' : 'Suratga o‘tish',
        canContinue
            ? () => setState(
                () => _step = focusQuestion ? _FaceStep.skin : _FaceStep.photo,
              )
            : null,
      ),
    );
  }

  Widget _buildFocusQuestion() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Qaysi ko‘rsatkich sizni qiziqtiradi?'),
        const SizedBox(height: 8),
        _bodyText('Tanlagan ko‘rsatkichingiz natijada birinchi chiqadi.'),
        const SizedBox(height: 20),
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: AspectRatio(
            aspectRatio: 2.35,
            child: Image.asset(
              AnalysisImages.face,
              fit: BoxFit.cover,
              alignment: const Alignment(0, -0.18),
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 16),
        _answerList<String>(
          options: _scoreLabels,
          selection: _focusKey,
          onChanged: (value) => setState(() => _focusKey = value),
        ),
      ],
    );
  }

  Widget _buildSkinQuestion() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Odatda teringiz qanday tuyuladi?'),
        const SizedBox(height: 8),
        _bodyText(
          'Javobingizga mos parvarish eslatmasini ko‘rsatamiz. Savol javoblari shu seansda qoladi.',
        ),
        const SizedBox(height: 24),
        _answerList<_SkinFeel>(
          options: {for (final feel in _SkinFeel.values) feel: feel.answer},
          selection: _skinFeel,
          onChanged: (value) => setState(() => _skinFeel = value),
        ),
      ],
    );
  }

  Widget _answerList<T>({
    required Map<T, String> options,
    required T? selection,
    required ValueChanged<T?> onChanged,
  }) {
    return RadioGroup<T>(
      groupValue: selection,
      onChanged: onChanged,
      child: Column(
        children: [
          for (final answer in options.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: answer.key == selection
                    ? AnalysisColors.accentSoft
                    : AnalysisColors.canvas,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: answer.key == selection
                        ? AnalysisColors.accent
                        : AnalysisColors.border,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: RadioListTile<T>(
                  value: answer.key,
                  activeColor: AnalysisColors.accent,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                  title: Text(
                    answer.value,
                    style: const TextStyle(
                      color: AnalysisColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPhotoStep() {
    if (_state == _ScreenState.done) return _buildResults(_result!);

    final photo = _imageFile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(photo == null ? 'Selfi oling' : 'Selfini tekshiring'),
        const SizedBox(height: 8),
        _bodyText(
          photo == null
              ? 'Yuzingizni ro‘paradan, bir tekis yorug‘likda va filtr ishlatmasdan suratga oling.'
              : 'Yuzingiz kadrda to‘liq va aniq ko‘rinishiga ishonch hosil qiling.',
        ),
        const SizedBox(height: 20),
        if (photo == null) ...[
          _infoPanel(
            'Rasm maxfiyligi',
            'Selfi roziligingizdan keyin My Skin AI serveriga yuboriladi. Tahlil terining ko‘rinishini taxminiy baholaydi.',
          ),
          const SizedBox(height: 20),
          _primaryButton('Kamera orqali', () => _pickImage(ImageSource.camera)),
          const SizedBox(height: 8),
          _secondaryButton(
            'Galereyadan tanlash',
            () => _pickImage(ImageSource.gallery),
          ),
        ] else ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: ColoredBox(
              color: AnalysisColors.surface,
              child: Image.file(
                photo,
                width: double.infinity,
                height: 280,
                fit: BoxFit.contain,
                semanticLabel: 'Tanlangan selfi',
                errorBuilder: (_, _, _) => const SizedBox(
                  height: 128,
                  child: Center(child: Text('Rasmni ko‘rsatib bo‘lmadi.')),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_state == _ScreenState.analyzing)
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(color: AnalysisColors.accent),
                SizedBox(height: 12),
                Text(
                  'Tahlil qilinmoqda…',
                  style: TextStyle(color: AnalysisColors.muted, fontSize: 15),
                ),
              ],
            )
          else ...[
            if (_state == _ScreenState.error) ...[
              _infoPanel(
                'Rasmni tahlil qilib bo‘lmadi',
                'Qayta urinib ko‘ring yoki boshqa rasm tanlang.',
              ),
              const SizedBox(height: 16),
            ],
            _primaryButton(
              _state == _ScreenState.error ? 'Qayta urinish' : 'Tahlil qilish',
              _analyze,
            ),
            const SizedBox(height: 8),
            _secondaryButton('Boshqa rasm tanlash', _resetPhoto),
          ],
        ],
      ],
    );
  }

  Widget _buildResults(AiSkinAnalysisResult result) {
    if (!result.faceDetected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Yuz aniqlanmadi'),
          const SizedBox(height: 10),
          _bodyText('Yuzingiz aniq ko‘rinadigan boshqa selfini tanlang.'),
          const SizedBox(height: 24),
          _primaryButton('Boshqa rasm tanlash', _resetPhoto),
        ],
      );
    }

    final scores = result.scores.toList();
    final focusIndex = scores.indexWhere((score) => score.key == _focusKey);
    if (focusIndex > 0) scores.insert(0, scores.removeAt(focusIndex));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Yuzingiz tahlili'),
        const SizedBox(height: 8),
        _bodyText(
          'Bu teri ko‘rinishining taxminiy kosmetik bahosi. Teri muammosi bo‘lsa, dermatologga murojaat qiling.',
        ),
        const SizedBox(height: 24),
        for (final score in scores)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildScore(score),
          ),
        if (_skinFeel case final skinFeel?) ...[
          const SizedBox(height: 12),
          _infoPanel(
            'Javobingizga mos parvarish eslatmasi',
            skinFeel.careTip,
            source: sourceById(skinFeel.sourceId),
          ),
        ],
        const SizedBox(height: 24),
        _primaryButton('Yangi tahlil', () => _resetPhoto(restart: true)),
      ],
    );
  }

  Widget _buildScore(AiSkinScore score) {
    final highlighted = score.key == _focusKey;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlighted ? AnalysisColors.accentSoft : AnalysisColors.canvas,
        border: Border.all(
          color: highlighted ? AnalysisColors.accent : AnalysisColors.border,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlighted) ...[
            const Text(
              'Tanlagan ko‘rsatkichingiz',
              style: TextStyle(
                color: AnalysisColors.accent,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  _scoreLabels[score.key] ?? score.label,
                  style: const TextStyle(
                    color: AnalysisColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${score.score} / 10',
                style: const TextStyle(
                  color: AnalysisColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: (score.score / 10).clamp(0.0, 1.0),
                minHeight: 4,
                color: AnalysisColors.accent,
                backgroundColor: AnalysisColors.border,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: const TextStyle(
          color: AnalysisColors.ink,
          fontFamily: 'serif',
          fontSize: 34,
          height: 1.1,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _bodyText(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: AnalysisColors.muted,
        fontSize: 15,
        height: 1.45,
      ),
    );
  }

  Widget _infoPanel(String title, String body, {SkinSource? source}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AnalysisColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AnalysisColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          _bodyText(body),
          if (source != null)
            TextButton.icon(
              onPressed: () => SourcesScreen.open(context, source.url),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text('Manba — ${source.publisher}'),
              style: TextButton.styleFrom(
                foregroundColor: AnalysisColors.accent,
                padding: const EdgeInsets.only(top: 6),
                alignment: Alignment.centerLeft,
              ),
            ),
        ],
      ),
    );
  }

  Widget _primaryButton(String label, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AnalysisColors.accent,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }

  Widget _secondaryButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AnalysisColors.ink,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: const BorderSide(color: AnalysisColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
