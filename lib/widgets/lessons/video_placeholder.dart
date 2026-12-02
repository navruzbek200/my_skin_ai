import 'package:flutter/material.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';

class VideoPlaceholder extends StatelessWidget {
  const VideoPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AnalysisColors.surface,
      child: Center(
        child: SizedBox(
          width: 32,
          height: 32,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: AnalysisColors.accent,
          ),
        ),
      ),
    );
  }
}
