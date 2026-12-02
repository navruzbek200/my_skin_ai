import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:real_beauty_ai/core/router/route_args.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';
import 'package:real_beauty_ai/logic/skin_logic.dart';

class AnalysisScreen extends StatefulWidget {
  final AnalysisArgs args;
  const AnalysisScreen({super.key, required this.args});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  bool _apiDone = false;
  bool _animDone = false;
  bool _waitingForApi = false;
  SkinAnalysisResult? _pendingNav;

  static const _accent = AnalysisColors.accent;
  static const _textDark = AnalysisColors.ink;
  static const _textMuted = AnalysisColors.muted;

  static const _steps = [
    'Savollar tahlil qilinmoqda',
    'Teri turi aniqlanmoqda',
    'Muammolar baholanmoqda',
    'Natijalar tayyorlanmoqda',
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    _ctrl.forward();
    _ctrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) setState(() => _animDone = true);
        if (!_apiDone && mounted) setState(() => _waitingForApi = true);
        _tryNavigate();
      }
    });
    _runAnalysis();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    _pendingNav = SkinLogic.analyze(widget.args.quizAnswers);
    if (mounted) {
      setState(() {
        _apiDone = true;
        _waitingForApi = false;
      });
    }
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!_animDone || !_apiDone || !mounted) return;
    final nav = _pendingNav;
    if (nav == null) return;
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) context.go('/results', extra: nav);
    });
  }

  bool _isDone(int i) {
    if (_waitingForApi && i == _steps.length - 1) return false;
    return _ctrl.value >= (i + 1) / _steps.length;
  }

  bool _isActive(int i) {
    if (_waitingForApi && i == _steps.length - 1) return true;
    return _ctrl.value > i / _steps.length && !_isDone(i);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AnalysisColors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 32),
                  Text(
                    'Tahlil qilinmoqda...',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _textDark,
                    ),
                  ).animate().fadeIn(duration: 400.ms),
                  const SizedBox(height: 8),
                  Text(
                    'Natija javoblaringiz asosida tayyorlanadi',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(fontSize: 14, color: _textMuted),
                  ).animate().fadeIn(delay: 200.ms),
                  const SizedBox(height: 32),
                  AnimatedBuilder(
                    animation: _ctrl,
                    builder: (_, _) {
                      final pct = (_ctrl.value * 100).toInt();
                      return SizedBox(
                        width: 180,
                        height: 180,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox.expand(
                              child: _waitingForApi
                                  ? const CircularProgressIndicator(
                                      strokeWidth: 10,
                                      strokeCap: StrokeCap.round,
                                      backgroundColor:
                                          AnalysisColors.accentSoft,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        _accent,
                                      ),
                                    )
                                  : CircularProgressIndicator(
                                      value: _ctrl.value,
                                      strokeWidth: 10,
                                      strokeCap: StrokeCap.round,
                                      backgroundColor:
                                          AnalysisColors.accentSoft,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                            _accent,
                                          ),
                                    ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _waitingForApi ? '99%' : '$pct%',
                                  style: GoogleFonts.nunito(
                                    fontSize: 42,
                                    fontWeight: FontWeight.w900,
                                    color: _textDark,
                                  ),
                                ),
                                Text(
                                  _waitingForApi ? 'kutilmoqda' : 'tayyor',
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    color: _textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ).animate().scale(duration: 600.ms, curve: Curves.elasticOut),
                  const SizedBox(height: 32),
                  _buildSteps(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSteps() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AnalysisColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AnalysisColors.border),
      ),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          return Column(
            children: List.generate(_steps.length, (i) {
              final done = _isDone(i);
              final active = _isActive(i);
              return Padding(
                padding: EdgeInsets.only(
                  bottom: i < _steps.length - 1 ? 16 : 0,
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: 300.ms,
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done
                            ? _accent
                            : active
                            ? AnalysisColors.accentSoft
                            : AnalysisColors.border,
                      ),
                      child: Center(
                        child: done
                            ? const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              )
                            : active
                            ? SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _accent,
                                  ),
                                ),
                              )
                            : Text(
                                '${i + 1}',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _textMuted,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _steps[i],
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: active || done
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: done || active ? _textDark : _textMuted,
                        ),
                      ),
                    ),
                    if (done) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Tayyor',
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _accent,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          );
        },
      ),
    ).animate().fadeIn(delay: 400.ms).slideY(begin: 0.1);
  }
}
