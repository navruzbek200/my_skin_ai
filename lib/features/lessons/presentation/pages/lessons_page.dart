import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/data/yoga_data.dart'
    show yogaExercises, yogaVoiceExercises;
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';
import 'package:real_beauty_ai/widgets/lessons/yoga_section_header.dart';
import 'package:real_beauty_ai/widgets/lessons/yoga_video_card.dart';

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({super.key});

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  // Open on arrival. Collapsed-by-default left the tab showing two bars and
  // a screen of empty background, which reads as an unfinished section; the
  // accordion still builds its cards lazily, so this costs one section's
  // worth of video thumbs, not both.
  bool _yogaExpanded = true;
  bool _yogaVoiceExpanded = false;

  void _toggleYoga() => setState(() => _yogaExpanded = !_yogaExpanded);
  void _toggleYogaVoice() =>
      setState(() => _yogaVoiceExpanded = !_yogaVoiceExpanded);

  /// A collapsible block that holds nothing at all while it is shut.
  ///
  /// [buildCards] is called from inside the builder rather than passed as a
  /// prebuilt `child`, and that is the whole point. As a `child` the cards
  /// were constructed once and kept mounted no matter what the accordion was
  /// doing, so opening Darslar mounted all ten YogaVideoCards — ten
  /// VisibilityDetectors and ten registrations with VideoPlaybackManager —
  /// for two closed sections. The shell keeps every tab alive in an
  /// IndexedStack, so that cost was paid from launch and never given back.
  /// Collapsed now means an empty box; the cards are created on the way open
  /// and disposed on the way shut, which also releases their controllers.
  Widget _yogaAccordion({
    required bool expanded,
    required List<Widget> Function() buildCards,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: expanded ? 1.0 : 0.0),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      builder: (context, value, _) {
        if (value == 0) return const SizedBox.shrink();
        // ClipRect + Align(heightFactor) — cheaper than AnimatedSize, which
        // would measure the subtree on every frame of the reveal.
        return ClipRect(
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: value,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Column(children: buildCards()),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom + 90;

    return Scaffold(
      backgroundColor: AnalysisColors.canvas,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Title ─────────────────────────────────────────
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        'Darslar',
                        style: GoogleFonts.nunito(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: AnalysisColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kuniga bir necha daqiqa yuz mashqlari',
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        color: AnalysisColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 14)),

          const SliverToBoxAdapter(child: _YogaIntroCard()),

          const SliverToBoxAdapter(child: SizedBox(height: 18)),

          // ── Yuz Yoga accordion ─────────────────────────────
          SliverToBoxAdapter(
            child: YogaSectionHeader(
              isExpanded: _yogaExpanded,
              onTap: _toggleYoga,
              title: 'Yuz Yoga',
              count: yogaExercises.length,
            ),
          ),
          SliverToBoxAdapter(
            child: _yogaAccordion(
              expanded: _yogaExpanded,
              buildCards: () => [
                for (var i = 0; i < yogaExercises.length; i++)
                  YogaVideoCard(exercise: yogaExercises[i], index: i),
              ],
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // ── Yoga mashqlari (with narration) ────────────────
          SliverToBoxAdapter(
            child: YogaSectionHeader(
              isExpanded: _yogaVoiceExpanded,
              onTap: _toggleYogaVoice,
              title: 'Yoga mashqlari',
              avatarPath: 'assets/yoga avatar 2.jpg',
              count: yogaVoiceExercises.length,
            ),
          ),
          SliverToBoxAdapter(
            child: _yogaAccordion(
              expanded: _yogaVoiceExpanded,
              buildCards: () => [
                for (var i = 0; i < yogaVoiceExercises.length; i++)
                  YogaVideoCard(
                    exercise: yogaVoiceExercises[i],
                    index: i,
                    withAudio: true,
                  ),
              ],
            ),
          ),

          SliverToBoxAdapter(child: SizedBox(height: bottomPad)),
        ],
      ),
    );
  }
}

class _YogaIntroCard extends StatelessWidget {
  const _YogaIntroCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AnalysisColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AnalysisColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Yuz yogasi nima?',
                      style: GoogleFonts.nunito(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: AnalysisColors.accent,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/yoga avatar 2.jpg',
                    width: 96,
                    height: 86,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -0.35),
                    excludeFromSemantics: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Yuz yogasi yuz va bo‘yin mushaklari uchun qisqa mashqlardan iborat. '
              'Harakatlarni videoga qarab takrorlang. Mashqlar uchun jihoz kerak emas.',
              style: GoogleFonts.nunito(
                fontSize: 14,
                color: AnalysisColors.muted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                const _IntroChip(
                  icon: Icons.schedule_rounded,
                  label: '3–5 daqiqa',
                ),
                _IntroChip(
                  icon: Icons.play_circle_outline_rounded,
                  label:
                      '${yogaExercises.length + yogaVoiceExercises.length} ta video',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IntroChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _IntroChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AnalysisColors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AnalysisColors.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AnalysisColors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
