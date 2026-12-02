import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:real_beauty_ai/core/router/route_args.dart';
import 'package:real_beauty_ai/data/quiz_data.dart';
import 'package:real_beauty_ai/features/ai_analysis/presentation/widgets/analysis_style.dart';
import 'package:real_beauty_ai/features/skin_quiz/presentation/bloc/quiz_cubit.dart';
import 'package:real_beauty_ai/models/quiz_question.dart';
import 'package:go_router/go_router.dart';
import 'package:real_beauty_ai/services/local_store.dart';

class QuizScreen extends StatelessWidget {
  const QuizScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => QuizCubit(), child: const _QuizBody());
  }
}

// ── Quiz body ─────────────────────────────────────────────────

class _QuizBody extends StatefulWidget {
  const _QuizBody();

  @override
  State<_QuizBody> createState() => _QuizBodyState();
}

class _QuizBodyState extends State<_QuizBody> with TickerProviderStateMixin {
  final _textControllers = <int, TextEditingController>{};
  late final AnimationController _slideCtrl;
  bool _forward = true;
  int _prevIndex = 0;
  bool _exiting = false;

  /// Last question actually rendered. Held so the screen has something to draw
  /// during the frame between completing the quiz and the route being replaced.
  QuizInProgress? _lastInProgress;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(vsync: this, duration: 300.ms);
    _slideCtrl.forward();

    if (!LocalStore.instance.privacyAccepted) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showPrivacyNotice());
    }
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    for (final c in _textControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Dialogs ───────────────────────────────────────────────────

  void _showExitConfirm() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AnalysisColors.canvas,
        surfaceTintColor: Colors.transparent,
        scrollable: true,
        title: Text(
          'Chiqasizmi?',
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            color: AnalysisColors.ink,
            fontSize: 17,
          ),
        ),
        content: Text(
          'Javoblaringiz saqlanmaydi.',
          style: GoogleFonts.nunito(
            fontSize: 14,
            color: AnalysisColors.muted,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Bekor qilish',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w600,
                color: AnalysisColors.muted,
                fontSize: 14,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _exit();
            },
            child: Text(
              'Chiqish',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AnalysisColors.accent,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showValidationHint() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Iltimos, bitta javobni tanlang',
          style: GoogleFonts.nunito(fontSize: 14, color: Colors.white),
        ),
        backgroundColor: AnalysisColors.accent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showPrivacyNotice() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AnalysisColors.canvas,
        surfaceTintColor: Colors.transparent,
        scrollable: true,
        title: Text(
          "Ma'lumotlar va maxfiylik",
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w800,
            color: AnalysisColors.ink,
            fontSize: 17,
          ),
        ),
        content: Text(
          'Savolnoma javoblaringiz faqat qurilmangizda saqlanadi va '
          'uchinchi tomon serverlariga yuborilmaydi.\n\n'
          'Savolnoma natijasi qurilmangizda '
          'hisoblanadi va kosmetik tavsiya xarakteriga ega.',
          style: GoogleFonts.nunito(
            fontSize: 13,
            color: AnalysisColors.muted,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              LocalStore.instance.acceptPrivacy();
              Navigator.of(context).pop();
            },
            child: Text(
              'Qabul qilaman',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AnalysisColors.accent,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation ────────────────────────────────────────────────

  /// The one place that decides what "back" means, so the X button, the system
  /// back gesture and the predictive-back callback cannot drift apart: step to
  /// the previous question if there is one, otherwise leave the quiz.
  void _handleBack() {
    final cubit = context.read<QuizCubit>();
    final s = cubit.state;
    // Finished: the replacement route is already on its way in, and anything
    // done here would be undoing a quiz nobody is looking at any more.
    if (s is! QuizInProgress) return;
    // Only "Keyingi" used to commit what was typed, so leaving a free-text
    // question backwards dropped it from the answers. The text stayed in the
    // field, which hid the loss until the exit prompt decided there was
    // nothing worth warning about and closed the quiz on it.
    _syncTextarea(s.currentIndex);
    if (s.currentIndex > 0) {
      HapticFeedback.lightImpact();
      cubit.previous();
      return;
    }
    _tryExit();
  }

  /// Commits the text field for [index] to the cubit, if that question has one.
  void _syncTextarea(int index) {
    if (quizQuestions[index].type != QuestionType.textarea) return;
    final ctrl = _textControllers[index];
    if (ctrl != null) context.read<QuizCubit>().setAnswer(ctrl.text);
  }

  void _tryExit() {
    if (context.read<QuizCubit>().hasAnyAnswer) {
      _showExitConfirm();
    } else {
      _exit();
    }
  }

  // Guarded exit: prevents double-pop (back gesture + X tap, or double tap)
  // from popping the route below the quiz and leaving an empty navigator.
  void _exit() {
    if (_exiting) return;
    _exiting = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (context.canPop()) {
        context.pop();
      } else {
        // Quiz was the only route (e.g. deep link) — go home instead of
        // popping into a black screen.
        context.go('/home');
      }
      // Still here a frame later means the route did not actually go away.
      // Leaving the latch set would silently swallow every later attempt to
      // close the quiz, so clear it and let the next tap try again.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _exiting = false;
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
    // A post-frame callback only runs after a frame, and a frame only happens
    // if something asked for one. Tapping X on the first question with nothing
    // answered marks no widget dirty, so the pop above sat queued until some
    // unrelated repaint — a "Keyingi" tap — finally produced a frame, and the
    // quiz closed then instead. Ask for the frame the callback is waiting on.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _goNext() {
    final cubit = context.read<QuizCubit>();
    // Read the index from the cubit, never from the state captured when this
    // button was built: a tap can be delivered after `previous()` has already
    // moved on, and acting on the stale index writes the answer to the wrong
    // question and advances from the wrong place.
    final state = cubit.state;
    if (state is! QuizInProgress) return;

    _syncTextarea(state.currentIndex);
    if (!cubit.isCurrentAnswered()) {
      _showValidationHint();
      return;
    }
    HapticFeedback.lightImpact();
    cubit.next();
  }

  // ── UI helpers ────────────────────────────────────────────────

  QuizGroup _group(int idx) {
    for (final g in quizGroups) {
      if (idx >= g.range.$1 && idx <= g.range.$2) return g;
    }
    return quizGroups.first;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuizCubit, QuizState>(
      listener: (context, state) {
        if (state is QuizInProgress && state.currentIndex != _prevIndex) {
          _forward = state.isMovingForward;
          _prevIndex = state.currentIndex;
          _slideCtrl.reset();
          _slideCtrl.forward();
        } else if (state is QuizCompleted) {
          // Replacing, not pushing. A pushed quiz stays on the stack under the
          // analysis screen, and closing that lands back on a finished quiz:
          // there is no question left to draw, so the screen came up blank,
          // and the next back press ran the exit path against a completed
          // state. The quiz is done — it should not be somewhere "back" can
          // return to.
          context.pushReplacement(
            '/analysis',
            extra: AnalysisArgs(quizAnswers: List<dynamic>.from(state.answers)),
          );
        }
      },
      builder: (context, state) {
        // Completion and the route swap are a frame apart, and for that frame
        // this route is still mounted with nothing left to show. Redrawing the
        // question it just finished keeps the handover silent; returning an
        // empty box flashed a blank screen instead.
        if (state is QuizInProgress) _lastInProgress = state;
        final s = state is QuizInProgress ? state : _lastInProgress;
        if (s == null) return const SizedBox.shrink();
        final question = quizQuestions[s.currentIndex];
        final progress = (s.currentIndex + 1) / quizQuestions.length;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (_, _) => _handleBack(),
          child: Scaffold(
            backgroundColor: AnalysisColors.canvas,
            body: SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      _buildTopBar(s.currentIndex, progress),
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _slideCtrl,
                          builder: (ctx, child) {
                            final t = CurvedAnimation(
                              parent: _slideCtrl,
                              curve: Curves.easeOutCubic,
                            ).value;
                            final dx = _forward
                                ? (1 - t) * 48.0
                                : (t - 1) * 48.0;
                            return Transform.translate(
                              offset: Offset(dx, 0),
                              child: Opacity(
                                opacity: t.clamp(0.0, 1.0),
                                child: child,
                              ),
                            );
                          },
                          child: _buildBody(
                            key: ValueKey(s.currentIndex),
                            state: s,
                            question: question,
                          ),
                        ),
                      ),
                      _buildNav(s),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(int current, double progress) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 24, 16),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _handleBack,
                tooltip: current > 0 ? 'Oldingi savol' : 'Yopish',
                color: AnalysisColors.ink,
                icon: Icon(
                  current > 0 ? Icons.arrow_back_rounded : Icons.close_rounded,
                ),
              ),
              Expanded(
                child: Text(
                  'Teri savolnomasi',
                  style: GoogleFonts.nunito(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AnalysisColors.ink,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                      backgroundColor: AnalysisColors.border,
                      color: AnalysisColors.accent,
                      semanticsLabel: 'Savolnoma bosqichi',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${current + 1} / ${quizQuestions.length}',
                  style: const TextStyle(
                    color: AnalysisColors.muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody({
    required Key key,
    required QuizInProgress state,
    required QuizQuestion question,
  }) {
    return SingleChildScrollView(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildQuestionHeading(state, question),
          const SizedBox(height: 20),
          _buildAnswerArea(state, question),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildQuestionHeading(QuizInProgress state, QuizQuestion question) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _group(state.currentIndex).title,
          style: const TextStyle(
            color: AnalysisColors.accent,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          header: true,
          child: Text(
            question.text,
            style: const TextStyle(
              color: AnalysisColors.ink,
              fontFamily: 'serif',
              fontSize: 28,
              height: 1.16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnswerArea(QuizInProgress state, QuizQuestion question) {
    return switch (question.type) {
      QuestionType.scale => _buildScale(state, question),
      QuestionType.textarea => _buildTextarea(state, question),
      QuestionType.choice => _buildChoice(state, question),
    };
  }

  Widget _buildScale(QuizInProgress state, QuizQuestion question) {
    final val = (state.answers[state.currentIndex] as int?) ?? 0;
    final labels = question.scaleLabels ?? [];
    return Column(
      children: List.generate(labels.length, (i) {
        return _OptionCard(
          label: labels[i],
          selected: i == val,
          onTap: () {
            HapticFeedback.selectionClick();
            context.read<QuizCubit>().setAnswer(i);
          },
        );
      }),
    );
  }

  Widget _buildTextarea(QuizInProgress state, QuizQuestion question) {
    _textControllers[state.currentIndex] ??= TextEditingController(
      text: state.answers[state.currentIndex] is String
          ? state.answers[state.currentIndex] as String
          : '',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            question.hint ?? 'Javobingizni yozing',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AnalysisColors.muted,
            ),
          ),
        ),
        TextField(
          controller: _textControllers[state.currentIndex],
          maxLines: 5,
          cursorColor: AnalysisColors.accent,
          style: GoogleFonts.nunito(
            fontSize: 15,
            color: AnalysisColors.ink,
            height: 1.5,
          ),
          decoration: InputDecoration(
            hintText: 'Javobingizni yozing',
            hintStyle: GoogleFonts.nunito(
              color: AnalysisColors.muted,
              fontSize: 14,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AnalysisColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: AnalysisColors.accent,
                width: 1.5,
              ),
            ),
            filled: true,
            fillColor: AnalysisColors.surface,
            contentPadding: const EdgeInsets.all(16),
          ),
        ),
      ],
    );
  }

  Widget _buildChoice(QuizInProgress state, QuizQuestion question) {
    final options = question.options ?? [];
    final selected = state.answers[state.currentIndex] is int
        ? state.answers[state.currentIndex] as int
        : -1;
    return Column(
      children: List.generate(options.length, (i) {
        return _OptionCard(
          label: options[i],
          selected: i == selected,
          onTap: () {
            HapticFeedback.selectionClick();
            context.read<QuizCubit>().setAnswer(i);
          },
        );
      }),
    );
  }

  Widget _buildNav(QuizInProgress state) {
    final isLast = state.currentIndex == quizQuestions.length - 1;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _goNext,
          style: FilledButton.styleFrom(
            backgroundColor: AnalysisColors.accent,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 52),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(isLast ? 'Yakunlash' : 'Keyingi'),
        ),
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(
            backgroundColor: selected
                ? AnalysisColors.accentSoft
                : AnalysisColors.canvas,
            foregroundColor: AnalysisColors.ink,
            minimumSize: const Size(double.infinity, 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            side: BorderSide(
              color: selected ? AnalysisColors.accent : AnalysisColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AnalysisColors.accent : AnalysisColors.muted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
