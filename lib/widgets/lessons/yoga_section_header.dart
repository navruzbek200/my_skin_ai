import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';

import 'lesson_styles.dart';

class YogaSectionHeader extends StatelessWidget {
  final bool isExpanded;
  final VoidCallback onTap;
  final String title;
  final String avatarPath;

  /// How many clips are inside. Shown under the title so a shut section says
  /// what opening it is worth — the chevron alone promised nothing.
  final int? count;

  const YogaSectionHeader({
    super.key,
    required this.isExpanded,
    required this.onTap,
    this.title = 'Yoga mashqlari',
    this.avatarPath = 'assets/yoga_avatar.jpg',
    this.count,
  });

  void _toggle() {
    HapticFeedback.selectionClick();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: isExpanded,
      label: count == null ? title : '$title, $count ta mashq',
      onTap: _toggle,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Material(
            color: AnalysisColors.canvas,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                LessonStyles.yogaSectionRadius,
              ),
              side: const BorderSide(color: AnalysisColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _toggle,
              overlayColor: const WidgetStatePropertyAll(
                AnalysisColors.accentSoft,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.asset(
                        avatarPath,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.square(
                          dimension: 48,
                          child: ColoredBox(
                            color: AnalysisColors.accentSoft,
                            child: Icon(
                              Icons.self_improvement,
                              color: AnalysisColors.accent,
                              size: 24,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.nunito(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AnalysisColors.ink,
                            ),
                          ),
                          if (count != null)
                            Text(
                              '$count ta mashq',
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                color: AnalysisColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: AnalysisColors.accentSoft,
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AnalysisColors.accent,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
