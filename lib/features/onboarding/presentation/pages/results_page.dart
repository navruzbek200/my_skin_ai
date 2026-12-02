import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async' show unawaited;
import 'package:real_beauty_ai/data/sources_data.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';
import 'package:real_beauty_ai/features/sources/presentation/pages/sources_page.dart';
import 'package:real_beauty_ai/models/skin_analysis_result.dart';
import 'package:real_beauty_ai/services/local_store.dart';
import 'package:go_router/go_router.dart';

class ResultsScreen extends StatefulWidget {
  final SkinAnalysisResult result;
  const ResultsScreen({super.key, required this.result});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _expandedBlocks = <int>{};
  static const _typeIconMap = <String, IconData>{
    'Quruq': Icons.water_drop_outlined,
    'Aralash': Icons.water_outlined,
    'Normal': Icons.spa_outlined,
    "Yog'li": Icons.grass_outlined,
  };

  SkinAnalysisResult get _result => widget.result;

  @override
  void initState() {
    super.initState();
    // Map to SkinResult for LocalStore + RoutineEngine — fire-and-forget.
    unawaited(LocalStore.instance.saveSkinProfile(_result.toSkinResult()));
    // Append to scan history (scores only, no image data).
    unawaited(LocalStore.instance.saveAnalysisToHistory(_result));
  }

  IconData get _typeIconData =>
      _typeIconMap[_result.skinType] ?? Icons.water_drop_outlined;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AnalysisColors.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        backgroundColor: AnalysisColors.canvas,
        foregroundColor: AnalysisColors.ink,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Tahlil natijasi',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildHeader(),
                const SizedBox(height: 24),
                _buildBaseRec(),
                if (_result.additionalBlocks.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _buildAdditionalSection(),
                ],
                const SizedBox(height: 24),
                _buildSourcesCard(context),
                const SizedBox(height: 16),
                _buildDisclaimer(),
                const SizedBox(height: 32),
                _buildCta(context),
                const SizedBox(height: 16),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: AspectRatio(
            aspectRatio: 1.9,
            child: Image.asset(
              'assets/skin_result_banner.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(0.3, 0.6),
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AnalysisColors.accentSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AnalysisColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AnalysisColors.canvas,
                foregroundColor: AnalysisColors.accent,
                child: Icon(_typeIconData, size: 25),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teri tipingiz',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: AnalysisColors.muted,
                      ),
                    ),
                    Text(
                      '${_result.skinType} teri',
                      style: GoogleFonts.nunito(
                        fontSize: 26,
                        height: 1.15,
                        fontWeight: FontWeight.w900,
                        color: AnalysisColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    ).animate().fadeIn(duration: 350.ms);
  }

  Widget _buildBaseRec() {
    return _SectionCard(
      title: 'Asosiy tavsiya',
      icon: Icons.fact_check_outlined,
      iconColor: AnalysisColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _result.baseRecommendation,
            style: GoogleFonts.nunito(
              fontSize: 14,
              color: AnalysisColors.ink,
              height: 1.65,
            ),
          ),
          _SourceFooter(ids: _result.baseSources),
        ],
      ),
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.12);
  }

  Widget _buildAdditionalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(
          text: "Qo'shimcha tavsiyalar",
          count: _result.additionalBlocks.length,
        ),
        const SizedBox(height: 12),
        ...List.generate(_result.additionalBlocks.length, (i) {
          final block = _result.additionalBlocks[i];
          final expanded = _expandedBlocks.contains(i);
          return _AdditionalCard(
            title: block['title'] ?? '',
            text: block['text'] ?? '',
            sources: block['sources'] ?? '',
            expanded: expanded,
            delay: 400 + i * 80,
            onToggle: () => setState(() {
              if (expanded) {
                _expandedBlocks.remove(i);
              } else {
                _expandedBlocks.add(i);
              }
            }),
          );
        }),
      ],
    );
  }

  /// Guideline 1.4.1: the citations behind the notes above have to be easy
  /// to find, so they get their own card here as well as a line under each
  /// note — not only a row buried in the account screen.
  Widget _buildSourcesCard(BuildContext context) {
    return Semantics(
      link: true,
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          context.push('/sources');
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AnalysisColors.border),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AnalysisColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: AnalysisColors.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manbalar',
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AnalysisColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Yuqoridagi maslahatlar qaysi manbalarga tayanishini ko'ring",
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AnalysisColors.muted,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 13,
                color: AnalysisColors.muted,
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: 620.ms);
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AnalysisColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AnalysisColors.warning.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: AnalysisColors.warning,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Bu kosmetik tahlil tibbiy tashxis hisoblanmaydi. '
              "Teri muammolari bo'lsa mutaxassisga murojaat qiling.",
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AnalysisColors.warning,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 650.ms);
  }

  Widget _buildCta(BuildContext context) {
    return FilledButton(
      onPressed: () {
        HapticFeedback.mediumImpact();
        context.go('/home');
      },
      style: FilledButton.styleFrom(
        backgroundColor: AnalysisColors.accent,
        foregroundColor: AnalysisColors.canvas,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: GoogleFonts.nunito(
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: const Text('Dasturni boshlash'),
    ).animate().fadeIn(delay: 700.ms).slideY(begin: 0.1);
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final int count;
  const _SectionLabel({required this.text, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AnalysisColors.ink,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: AnalysisColors.accentSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AnalysisColors.accent,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconColor;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AnalysisColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AnalysisColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _AdditionalCard extends StatelessWidget {
  final String title;
  final String text;
  final String sources;
  final bool expanded;
  final int delay;
  final VoidCallback onToggle;

  const _AdditionalCard({
    required this.title,
    required this.text,
    required this.sources,
    required this.expanded,
    required this.delay,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onToggle();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AnalysisColors.border),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AnalysisColors.accent,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AnalysisColors.ink,
                          ),
                        ),
                      ),
                      Icon(
                        expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: AnalysisColors.muted,
                        size: 22,
                      ),
                    ],
                  ),
                ),
                if (expanded)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          text,
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            color: AnalysisColors.muted,
                            height: 1.6,
                          ),
                        ),
                        _SourceFooter(ids: sources),
                      ],
                    ),
                  ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.05),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(delay: Duration(milliseconds: delay))
        .slideY(begin: 0.08);
  }
}

/// The citation line printed under a care note: publisher names, each one a
/// link out to the page it came from. Renders nothing for a result persisted
/// before citations shipped, which is why every call site can pass blind.
class _SourceFooter extends StatelessWidget {
  final String ids;
  const _SourceFooter({required this.ids});

  @override
  Widget build(BuildContext context) {
    final sources = sourcesByIds(ids);
    if (sources.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Manbalar',
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: AnalysisColors.muted,
            ),
          ),
          const SizedBox(height: 6),
          for (final s in sources)
            Semantics(
              link: true,
              label: '${s.title} — ${s.publisher}',
              child: GestureDetector(
                onTap: () => SourcesScreen.open(context, s.url),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2, right: 6),
                        child: Icon(
                          Icons.open_in_new_rounded,
                          size: 12,
                          color: AnalysisColors.accent,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${s.publisher} — ${s.title}',
                          style: GoogleFonts.nunito(
                            fontSize: 11.5,
                            color: AnalysisColors.accent,
                            height: 1.45,
                            decoration: TextDecoration.underline,
                            decorationColor: AnalysisColors.accent.withValues(
                              alpha: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
