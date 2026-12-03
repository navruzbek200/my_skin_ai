import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:real_beauty_ai/features/sources/presentation/pages/sources_page.dart';
import 'package:real_beauty_ai/models/product_analysis_result.dart';
import 'package:real_beauty_ai/services/local_product_analysis_service.dart';

import '../widgets/analysis_style.dart';
import 'ai_analysis_photo.dart';

class ProductAnalysisScreen extends StatefulWidget {
  const ProductAnalysisScreen({super.key});

  @override
  State<ProductAnalysisScreen> createState() => _ProductAnalysisScreenState();
}

enum _ScreenState { idle, reading, editing, done }

class _ProductAnalysisScreenState extends State<ProductAnalysisScreen> {
  final _picker = ImagePicker();
  final _ingredients = TextEditingController();
  final _analysis = const LocalProductAnalysisService();
  File? _imageFile;
  _ScreenState _state = _ScreenState.idle;
  ProductAnalysisResult? _result;
  bool _pickingImage = false;
  String? _ingredientError;
  String? _selectedSkinType;

  static const _skinTypes = {
    'oily': 'Yog‘li',
    'dry': 'Quruq',
    'combination': 'Aralash',
    'sensitive': 'Sezgir',
    'normal': 'Normal',
  };

  Future<void> _pickImage(ImageSource source) async {
    if (_pickingImage || _state != _ScreenState.idle) return;
    _pickingImage = true;
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      final image = File(picked.path);
      if (!mounted || _state != _ScreenState.idle) {
        unawaited(discardAnalysisPhoto(image));
        return;
      }
      setState(() {
        _imageFile = image;
        _state = _ScreenState.reading;
      });
      await _readLabel(image);
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(analysisPhotoPickerError(source, error))),
      );
    } finally {
      _pickingImage = false;
    }
  }

  Future<void> _readLabel(File image) async {
    try {
      final text = await _analysis.recognizeIngredients(image);
      if (!mounted) return;
      _ingredients.text = text;
      _showEditor(text.trim().isEmpty ? _unreadableLabel : null);
    } catch (_) {
      if (mounted) _showEditor(_unreadableLabel);
    } finally {
      if (!mounted) unawaited(discardAnalysisPhoto(image));
    }
  }

  static const _unreadableLabel =
      'Yorliq o‘qilmadi. Tarkibni qo‘lda kiriting yoki boshqa rasm tanlang.';

  void _showEditor([String? message]) {
    setState(() {
      _ingredientError = message;
      _state = _ScreenState.editing;
    });
  }

  void _analyze() {
    try {
      final result = _analysis.analyzeIngredients(_ingredients.text);
      final image = _imageFile;
      FocusScope.of(context).unfocus();
      _ingredients.clear();
      setState(() {
        _imageFile = null;
        _ingredientError = null;
        _result = result;
        _state = _ScreenState.done;
      });
      unawaited(discardAnalysisPhoto(image));
    } on FormatException {
      setState(() {
        _ingredientError =
            'Yorliqdagi ingredient nomlarini yozing va ularni vergul bilan ajrating.';
      });
    }
  }

  void _reset() {
    final image = _imageFile;
    _ingredients.clear();
    setState(() {
      _imageFile = null;
      _result = null;
      _ingredientError = null;
      _state = _ScreenState.idle;
    });
    unawaited(discardAnalysisPhoto(image));
  }

  @override
  void dispose() {
    if (_state != _ScreenState.reading) {
      unawaited(discardAnalysisPhoto(_imageFile));
    }
    _ingredients.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AnalysisColors.canvas,
      appBar: AppBar(
        backgroundColor: AnalysisColors.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: AnalysisColors.ink,
        leading: const BackButton(),
        title: Text(
          'Mahsulot tarkibi',
          style: _productText(20, weight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_state == _ScreenState.idle) ..._buildPicker(),
                  if (_imageFile != null) _buildPhotoPreview(),
                  if (_state == _ScreenState.editing) ...[
                    const SizedBox(height: 18),
                    _buildIngredientEditor(),
                    const SizedBox(height: 18),
                    _buildSkinTypeQuestion(),
                    const SizedBox(height: 18),
                    _primaryButton(
                      label: 'Tarkibni tahlil qilish',
                      onPressed: _analyze,
                    ),
                    _changePhotoButton(),
                  ],
                  if (_state == _ScreenState.reading) _buildLoading(),
                  if (_state == _ScreenState.done && _result != null) ...[
                    const SizedBox(height: 18),
                    ..._buildResults(_result!),
                    const SizedBox(height: 18),
                    _primaryButton(label: 'Yangi tahlil', onPressed: _reset),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPicker() {
    return [
      ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
          aspectRatio: 8 / 5,
          child: Image.asset(
            AnalysisImages.product,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      ),
      const SizedBox(height: 18),
      Text(
        'Kosmetika yorlig‘ini suratga oling',
        style: _productText(25, weight: FontWeight.w800, height: 1.2),
      ),
      const SizedBox(height: 6),
      Text(
        'Tarkib ro‘yxati aniq ko‘rinsin. Surat va ingredientlar qurilmangizda tahlil qilinadi.',
        style: _productText(14, color: AnalysisColors.muted, height: 1.45),
      ),
      const SizedBox(height: 16),
      _primaryButton(
        icon: Icons.camera_alt_outlined,
        label: 'Kamera orqali',
        onPressed: () => _pickImage(ImageSource.camera),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _pickImage(ImageSource.gallery),
        style: OutlinedButton.styleFrom(
          foregroundColor: AnalysisColors.accent,
          side: const BorderSide(color: AnalysisColors.border),
          minimumSize: const Size(0, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: _productText(15, weight: FontWeight.w800),
        ),
        icon: const Icon(Icons.photo_library_outlined),
        label: const Text('Galereyadan tanlash'),
      ),
      TextButton(
        key: const ValueKey('manual-ingredients'),
        onPressed: _showEditor,
        child: const Text('Tarkibni qo‘lda kiritish'),
      ),
    ];
  }

  Widget _buildPhotoPreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: ColoredBox(
        color: AnalysisColors.surface,
        child: Image.file(
          _imageFile!,
          width: double.infinity,
          height: 176,
          fit: BoxFit.contain,
          semanticLabel: 'Tanlangan mahsulot rasmi',
        ),
      ),
    );
  }

  Widget _buildIngredientEditor() {
    return _ProductSection(
      title: 'Ingredientlar ro‘yxati',
      child: TextField(
        controller: _ingredients,
        minLines: 3,
        maxLines: 6,
        maxLength: 6000,
        style: _productText(14, height: 1.4),
        keyboardType: TextInputType.multiline,
        textInputAction: TextInputAction.newline,
        autocorrect: false,
        enableSuggestions: false,
        onChanged: (_) {
          if (_ingredientError != null) setState(() => _ingredientError = null);
        },
        decoration: InputDecoration(
          hintText: 'Aqua, Glycerin, Niacinamide',
          errorText: _ingredientError,
          errorMaxLines: 3,
          helperText:
              'Ro‘yxatni yorliq bilan solishtirib, kerak bo‘lsa tuzating.',
          helperMaxLines: 3,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildSkinTypeQuestion() {
    final options = <String?, String>{null: 'Barchasi', ..._skinTypes};
    return _ProductSection(
      title: 'Teringiz turi qanday?',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ixtiyoriy. Tanlovingiz natijalarni shu ekranda tartiblaydi.',
            style: _productText(13, color: AnalysisColors.muted, height: 1.35),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 3,
            children: [
              for (final option in options.entries)
                ChoiceChip(
                  label: Text(option.value),
                  labelStyle: _productText(13, weight: FontWeight.w700),
                  selected: option.key == _selectedSkinType,
                  selectedColor: AnalysisColors.accentSoft,
                  checkmarkColor: AnalysisColors.accent,
                  side: BorderSide(
                    color: option.key == _selectedSkinType
                        ? AnalysisColors.accent
                        : AnalysisColors.border,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedSkinType = option.key);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _changePhotoButton() {
    return TextButton(
      key: const ValueKey('discard-ingredient-edit'),
      onPressed: _reset,
      style: TextButton.styleFrom(
        foregroundColor: AnalysisColors.accent,
        minimumSize: const Size(0, 48),
        textStyle: _productText(14, weight: FontWeight.w700).copyWith(
          inherit: false,
        ),
      ),
      child: Text(_imageFile == null ? 'Orqaga' : 'Boshqa rasm tanlash'),
    );
  }

  Widget _buildLoading() {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Semantics(
        liveRegion: true,
        child: _ProductSection(
          title: 'Yorliq o‘qilmoqda',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LinearProgressIndicator(
                color: AnalysisColors.accent,
                backgroundColor: AnalysisColors.accentSoft,
              ),
              const SizedBox(height: 10),
              Text(
                'Qurilma rasm ichidagi ingredient nomlarini izlamoqda.',
                style: _productText(14, color: AnalysisColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildResults(ProductAnalysisResult result) {
    final recommended = result.recommendationUz.trim().isNotEmpty
        ? result.recommendationUz
        : result.recommendationEn;
    final sections = [
      if (result.skinTypeSuitability.isNotEmpty) _buildSuitability(result),
      if (result.keyIngredients.isNotEmpty)
        _ProductSection(
          title: 'Asosiy ingredientlar',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final ingredient in result.keyIngredients)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AnalysisColors.accentSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text(
                      ingredient,
                      style: _productText(
                        13,
                        weight: FontWeight.w700,
                        color: AnalysisColors.accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      if (result.flags.isNotEmpty)
        _ProductSection(
          title: 'Ogohlantirish',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final flag in result.flags)
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${flag.ingredient} ',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: switch (flag.severity) {
                            'high' => AnalysisColors.danger,
                            'medium' => AnalysisColors.warning,
                            _ => AnalysisColors.ink,
                          },
                        ),
                      ),
                      TextSpan(text: flag.concern),
                    ],
                  ),
                  style: _productText(14, height: 1.4),
                ),
            ],
          ),
        ),
      if (recommended.trim().isNotEmpty)
        _ProductSection(
          title: 'Tavsiya',
          child: Text(recommended, style: _productText(14, height: 1.5)),
        ),
      if (result.ingredients.isNotEmpty)
        _IngredientsExpander(ingredients: result.ingredients),
    ];

    return [
      Text(
        result.productName ?? result.productType ?? 'Tahlil natijasi',
        style: _productText(25, weight: FontWeight.w800, height: 1.2),
      ),
      if (result.productType != null &&
          result.productName != null &&
          result.productType != result.productName) ...[
        const SizedBox(height: 4),
        Text(
          result.productType!,
          style: _productText(14, color: AnalysisColors.muted),
        ),
      ],
      for (final section in sections) ...[const SizedBox(height: 12), section],
      const SizedBox(height: 12),
      Text(
        'Natija ingredientlar haqida umumiy ma’lumot beradi. Tarkib ro‘yxatidan mahsulotning teringizga aniq mosligini bilib bo‘lmaydi. Allergiyangiz bo‘lsa, asl yorliqni tekshiring va mutaxassis bilan maslahatlashing.',
        style: _productText(13, color: AnalysisColors.muted, height: 1.45),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => SourcesScreen.open(
            context,
            'https://single-market-economy.ec.europa.eu/sectors/cosmetics/cosmetic-ingredient-database_en',
          ),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: const Text('Ingredientlar manbasi — CosIng'),
        ),
      ),
    ];
  }

  Widget _buildSuitability(ProductAnalysisResult result) {
    final values = result.skinTypeSuitability;
    final type = _selectedSkinType;
    final selected = values[type];

    return _ProductSection(
      title: 'Teri turi bo‘yicha ma’lumot',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (selected != null && type != null)
            _SuitabilityRow(
              label: _skinTypes[type] ?? type,
              suitability: selected,
              highlighted: true,
            ),
          for (final entry in values.entries)
            if (entry.key != type)
              _SuitabilityRow(
                label: _skinTypes[entry.key] ?? entry.key,
                suitability: entry.value,
              ),
        ],
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    IconData? icon,
  }) {
    final style = FilledButton.styleFrom(
      backgroundColor: AnalysisColors.accent,
      foregroundColor: AnalysisColors.canvas,
      disabledBackgroundColor: AnalysisColors.surface,
      disabledForegroundColor: AnalysisColors.muted,
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: _productText(15, weight: FontWeight.w800),
    );

    if (icon != null) {
      return FilledButton.icon(
        onPressed: onPressed,
        style: style,
        icon: Icon(icon),
        label: Text(label),
      );
    }
    return FilledButton(onPressed: onPressed, style: style, child: Text(label));
  }
}

TextStyle _productText(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = AnalysisColors.ink,
  double? height,
}) {
  return GoogleFonts.nunito(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

BoxDecoration _sectionDecoration() {
  return BoxDecoration(
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AnalysisColors.border),
  );
}

class _ProductSection extends StatelessWidget {
  const _ProductSection({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _sectionDecoration(),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: _productText(17, weight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _SuitabilityRow extends StatelessWidget {
  const _SuitabilityRow({
    required this.label,
    required this.suitability,
    this.highlighted = false,
  });

  final String label;
  final SkinTypeSuitability suitability;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlighted ? AnalysisColors.accentSoft : AnalysisColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? AnalysisColors.accent : AnalysisColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlighted)
            Text(
              'Siz tanlagan tur',
              style: _productText(
                12,
                weight: FontWeight.w800,
                color: AnalysisColors.accent,
              ),
            ),
          Text(label, style: _productText(15, weight: FontWeight.w800)),
          if (suitability.reason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              suitability.reason,
              style: _productText(13, color: AnalysisColors.muted, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _IngredientsExpander extends StatelessWidget {
  const _IngredientsExpander({required this.ingredients});

  final List<ProductIngredient> ingredients;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: _sectionDecoration(),
      child: ExpansionTile(
        title: Text(
          'Barcha ingredientlar (${ingredients.length})',
          style: _productText(17, weight: FontWeight.w800),
        ),
        textColor: AnalysisColors.ink,
        iconColor: AnalysisColors.accent,
        collapsedIconColor: AnalysisColors.muted,
        shape: const Border(),
        collapsedShape: const Border(),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final ingredient in ingredients)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ingredient.name,
                    style: _productText(
                      14,
                      weight: FontWeight.w800,
                      color: switch (ingredient.rating) {
                        'good' => AnalysisColors.success,
                        'caution' => AnalysisColors.warning,
                        _ => AnalysisColors.ink,
                      },
                    ),
                  ),
                  if (ingredient.function.isNotEmpty)
                    Text(
                      ingredient.function,
                      style: _productText(13, color: AnalysisColors.muted),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
