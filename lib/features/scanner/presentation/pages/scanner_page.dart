import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_region_gate.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';
import 'package:real_beauty_ai/models/skin_analysis_result.dart';
import 'package:real_beauty_ai/models/skin_result.dart';
import 'package:real_beauty_ai/services/analysis_region_service.dart';
import 'package:real_beauty_ai/services/local_store.dart';

class ScannerScreen extends StatelessWidget {
  const ScannerScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      AnalysisRegionBuilder(builder: _buildForRegion);

  Widget _buildForRegion(
    BuildContext context,
    AnalysisRegionStatus status,
    VoidCallback retry,
  ) {
    final history = LocalStore.instance.getAnalysisHistory();
    final profile = LocalStore.instance.getSkinProfile();
    final showPhotoAnalysis = status == AnalysisRegionStatus.available;

    return Scaffold(
      backgroundColor: AnalysisColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  profile == null ? 'Teri tahlilini boshlang' : 'Teri tahlili',
                  style: GoogleFonts.nunito(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: AnalysisColors.ink,
                  ),
                ),
              ).animate().fadeIn(duration: 400.ms),
              const SizedBox(height: 4),
              Text(
                'Tahlil usulini tanlang',
                style: GoogleFonts.nunito(
                  fontSize: 15,
                  color: AnalysisColors.muted,
                ),
              ).animate().fadeIn(delay: 100.ms),
              const SizedBox(height: 24),
              if (profile != null) ...[
                _ProfileSummaryCard(profile: profile),
                const SizedBox(height: 18),
              ],
              if (showPhotoAnalysis) ...[
                _buildScanCard(
                  context,
                  image: AnalysisImages.face,
                  title: 'Yuz tahlili',
                  subtitle:
                      'Surat orqali terining 6 ta ko‘rsatkichini baholash',
                  route: '/ai-face',
                  delay: 150.ms,
                ),
                const SizedBox(height: 12),
                _buildScanCard(
                  context,
                  image: AnalysisImages.product,
                  title: 'Mahsulot tarkibi tahlili',
                  subtitle: 'Yorliqdagi ingredientlarni tekshiring',
                  route: '/ai-product',
                  delay: 200.ms,
                ),
              ] else
                AnalysisRegionNotice(status: status, retry: retry),
              const SizedBox(height: 12),
              _buildScanCard(
                context,
                image: 'assets/face tahlil.jpg',
                title: 'Savollar orqali tahlil',
                subtitle: '10 ta savolga javob berib, teri turingizni aniqlang',
                route: '/quiz',
                delay: 250.ms,
              ),
              const SizedBox(height: 8),
              const _AiDisclaimer().animate().fadeIn(delay: 300.ms),
              if (history.isNotEmpty) ...[
                const SizedBox(height: 24),
                _ScanHistorySection(history: history),
              ],
              if (showPhotoAnalysis) ...[
                const SizedBox(height: 28),
                const _HowItWorksSection(),
              ],
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScanCard(
    BuildContext context, {
    required String image,
    required String title,
    required String subtitle,
    required String route,
    required Duration delay,
  }) {
    return Semantics(
      button: true,
      child: Material(
        color: AnalysisColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AnalysisColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(route),
          overlayColor: const WidgetStatePropertyAll(AnalysisColors.accentSoft),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    image,
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.nunito(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AnalysisColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: AnalysisColors.muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    color: AnalysisColors.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(6),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: AnalysisColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(delay: delay).slideY(begin: 0.08);
  }
}

// ── Progress / history section ────────────────────────────────

class _ScanHistorySection extends StatelessWidget {
  final List<SkinAnalysisResult> history;
  const _ScanHistorySection({required this.history});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Natijalar',
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AnalysisColors.ink,
          ),
        ).animate().fadeIn(delay: 200.ms),
        const SizedBox(height: 12),
        if (history.length < 2)
          const _EmptyStateCard()
        else
          _ComparisonCard(latest: history[0], previous: history[1]),
      ],
    ).animate().fadeIn(delay: 250.ms).slideY(begin: 0.08);
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: AnalysisColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AnalysisColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AnalysisColors.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.show_chart_rounded,
              color: AnalysisColors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Birinchi tahlilingiz saqlandi',
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AnalysisColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "O'zgarishni ko'rish uchun yana tahlil qiling",
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AnalysisColors.muted,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComparisonCard extends StatelessWidget {
  final SkinAnalysisResult latest;
  final SkinAnalysisResult previous;

  const _ComparisonCard({required this.latest, required this.previous});

  static String _fmtDate(DateTime dt) {
    const months = [
      'yan',
      'fev',
      'mar',
      'apr',
      'may',
      'iyun',
      'iyul',
      'avg',
      'sen',
      'okt',
      'noy',
      'dek',
    ];
    return '${dt.day} ${months[dt.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AnalysisColors.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.trending_up_rounded,
                  color: AnalysisColors.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "So'nggi va oldingi tahlil",
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AnalysisColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SkinTypeRow(
            label: "So'nggi",
            skinType: latest.skinType,
            date: _fmtDate(latest.takenAt),
          ),
          const SizedBox(height: 8),
          _SkinTypeRow(
            label: 'Oldingi',
            skinType: previous.skinType,
            date: _fmtDate(previous.takenAt),
            muted: true,
          ),
        ],
      ),
    );
  }
}

class _SkinTypeRow extends StatelessWidget {
  final String label;
  final String skinType;
  final String date;
  final bool muted;

  const _SkinTypeRow({
    required this.label,
    required this.skinType,
    required this.date,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: muted ? AnalysisColors.muted : AnalysisColors.accent,
          ),
          child: const SizedBox(width: 6, height: 6),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AnalysisColors.muted,
                ),
              ),
              Text(
                '$skinType teri',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: muted ? AnalysisColors.muted : AnalysisColors.ink,
                ),
              ),
              Text(
                date,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  color: AnalysisColors.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AiDisclaimer extends StatelessWidget {
  const _AiDisclaimer();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Text(
            'Teri tahlili — tibbiy tashxis emas',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: AnalysisColors.muted,
            ),
          ),
          Semantics(
            link: true,
            child: TextButton(
              onPressed: () => context.push('/sources'),
              style: TextButton.styleFrom(
                foregroundColor: AnalysisColors.accent,
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                'Manbalar',
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  decorationColor: AnalysisColors.accent,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Current profile ───────────────────────────────────────────

class _ProfileSummaryCard extends StatelessWidget {
  final SkinResult profile;
  const _ProfileSummaryCard({required this.profile});

  static const _typeIcons = <String, IconData>{
    'Quruq': Icons.water_drop_outlined,
    'Aralash': Icons.water_outlined,
    'Normal': Icons.auto_awesome_outlined,
    "Yog'li": Icons.grass_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final concerns = profile.additionalBlocks
        .map((b) => b['title'] ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AnalysisColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AnalysisColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AnalysisColors.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _typeIcons[profile.skinType] ?? Icons.auto_awesome_outlined,
                  size: 22,
                  color: AnalysisColors.accent,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Teri tipingiz',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AnalysisColors.muted,
                      ),
                    ),
                    Text(
                      '${profile.skinType} teri',
                      style: GoogleFonts.nunito(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: AnalysisColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (concerns.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              "E'tibor talab qiladigan jihatlar",
              style: GoogleFonts.nunito(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                color: AnalysisColors.muted,
              ),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final c in concerns)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AnalysisColors.accentSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      c,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AnalysisColors.accent,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.08);
  }
}

// ── How it works ──────────────────────────────────────────────

class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection();

  static const _steps = [
    (
      icon: Icons.camera_alt_rounded,
      title: 'Rasmga oling yoki yuklang',
      body: 'Yuzingizni yoki mahsulot tarkibi yozilgan yorliqni rasmga oling.',
    ),
    (
      icon: Icons.auto_awesome_outlined,
      title: 'Tahlil natijalarini oling',
      body:
          'Yuz tahlili 6 ta ko‘rsatkichni baholaydi. Mahsulot yorlig‘i qurilmada o‘qiladi.',
    ),
    (
      icon: Icons.event_available_outlined,
      title: 'Kunlik rejani bajaring',
      body:
          "Natijaga mos ertalabki va kechki parvarish qadamlari «Bugun» bo'limida paydo bo'ladi.",
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Qanday ishlaydi',
          style: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AnalysisColors.ink,
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _steps.length; i++) ...[
          _StepRow(index: i + 1, step: _steps[i]),
          if (i != _steps.length - 1) const SizedBox(height: 12),
        ],
      ],
    ).animate().fadeIn(delay: 260.ms).slideY(begin: 0.06);
  }
}

class _StepRow extends StatelessWidget {
  final int index;
  final ({IconData icon, String title, String body}) step;

  const _StepRow({required this.index, required this.step});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AnalysisColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AnalysisColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AnalysisColors.accentSoft,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(step.icon, size: 17, color: AnalysisColors.accent),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$index. ${step.title}',
                  style: GoogleFonts.nunito(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AnalysisColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  step.body,
                  style: GoogleFonts.nunito(
                    fontSize: 12.5,
                    color: AnalysisColors.muted,
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
