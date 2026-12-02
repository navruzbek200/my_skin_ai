import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';

class VideoErrorView extends StatelessWidget {
  final IconData icon;
  final VoidCallback onRetry;

  const VideoErrorView({super.key, required this.icon, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onRetry,
      child: ColoredBox(
        color: AnalysisColors.surface,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: AnalysisColors.accent),
            const SizedBox(height: 8),
            Text(
              'Qayta urinish',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AnalysisColors.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
