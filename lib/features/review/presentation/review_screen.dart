import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/cubania_logo.dart';
import '../../../core/widgets/cubania_ui.dart';
import '../../auth/domain/student_profile.dart';
import '../application/review_controller.dart';
import '../application/review_state.dart';
import '../data/review_repository.dart';
import 'views/complete_view.dart';
import 'views/expired_view.dart';
import 'views/figure_review_view.dart';
import 'views/figure_selection_view.dart';
import 'views/quiz_offer_view.dart';
import 'views/quiz_view.dart';
import 'views/review_home_view.dart';
import 'views/review_locked_view.dart';
import 'views/songs_view.dart';
import 'widgets/step_map.dart';
import 'widgets/timer_ring.dart';

/// "Tu repaso de hoy": shows the screen for the current stage of the review.
class ReviewScreen extends ConsumerStatefulWidget {
  const ReviewScreen({super.key, required this.student});

  final StudentProfile student;

  @override
  ConsumerState<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends ConsumerState<ReviewScreen> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    // Timers can fire late after the phone sleeps; check the clock on return.
    _lifecycleListener = AppLifecycleListener(
      onResume: () => ref.read(reviewControllerProvider.notifier).checkExpiry(),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  /// "Empezar repaso": once a day, a reminder first.
  Future<void> _start() async {
    final controller = ref.read(reviewControllerProvider.notifier);

    if (await controller.shouldShowWelcome()) {
      if (!mounted) return;
      final accepted = await showConfirmSheet(
        context: context,
        icon: Icons.favorite_outline_rounded,
        title: 'Un recordatorio',
        message: 'Tu teléfono te da los pasos; tus amigos te dan el baile.',
        confirmLabel: 'Entendido, a repasar',
      );
      if (accepted != true || !mounted) return;
      await controller.markWelcomeShown();
    }

    await controller.start();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reviewControllerProvider);
    final controller = ref.read(reviewControllerProvider.notifier);
    final session = state.session;
    final deadline = state.deadline;
    final stage = state.stage;
    final inSession = StepMap.showsFor(stage);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (inSession)
              _FlowHeader(
                title: stage is ReviewCompleted
                    ? 'Repaso completado'
                    : 'Tu repaso de hoy',
                timer: state.isTimed && session != null && deadline != null
                    ? TimerRing(
                        deadline: deadline,
                        totalSeconds: session.durationSeconds,
                      )
                    : null,
              )
            else
              _TopBar(name: widget.student.firstName),
            if (inSession) ...[
              StepMap(stage: stage),
              const SizedBox(height: 22),
            ],
            if (state.errorMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: ErrorBanner(message: state.errorMessage!),
              ),
            Expanded(
              child: switch (stage) {
                ReviewLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
                ReviewLoadFailed(:final message) => _LoadFailed(
                  message: message,
                  onRetry: controller.refresh,
                ),
                _ => RefreshIndicator(
                  onRefresh: controller.refresh,
                  color: CubaniaColors.gold,
                  backgroundColor: CubaniaColors.surface,
                  // Pulling to refresh mid-session would restart the figures.
                  notificationPredicate: (notification) =>
                      (stage is ReviewHome || stage is ReviewLocked) &&
                      notification.depth == 0,
                  child: _stageView(state, controller),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _stageView(ReviewState state, ReviewController controller) {
    final firstName = widget.student.firstName;

    return switch (state.stage) {
      ReviewHome() => ReviewHomeView(
        firstName: firstName,
        level: state.level,
        streak: state.streak,
        busy: state.busy,
        onStart: _start,
      ),
      ReviewLocked() => ReviewLockedView(
        streak: state.streak,
        onUnlocked: controller.refresh,
      ),
      final ReviewQuizOffer stage => QuizOfferView(
        stage: stage,
        busy: state.busy,
        onAccept: controller.acceptQuiz,
        onDecline: controller.declineQuiz,
      ),
      final ReviewSelectingFigures stage => FigureSelectionView(
        stage: stage,
        busy: state.busy,
        onToggle: controller.toggleFigure,
        onContinue: controller.confirmFigures,
      ),
      ReviewWatchingFigures(:final index) => switch (state.currentFigure) {
        final figure? => FigureReviewView(
          figure: figure,
          index: index,
          total: state.selectedFigures.length,
          upcoming: [
            for (final next in state.selectedFigures.skip(index + 1)) next.name,
          ],
          busy: state.busy,
          onPrevious: controller.previousFigure,
          onNext: controller.nextFigure,
          onGoToMusic: controller.goToMusic,
          onLoadVideoUrl: controller.loadFigureVideoUrl,
        ),
        null => const SizedBox.shrink(),
      },
      final ReviewAnsweringQuiz stage => QuizView(
        stage: stage,
        busy: state.busy,
        onAnswer: controller.answer,
        onContinue: controller.continueQuiz,
      ),
      ReviewExpired() => ExpiredView(
        hasSelectedFigures: state.selectedFigures.isNotEmpty,
        busy: state.busy,
        onShowSongs: controller.showSongs,
        onDone: controller.refresh,
      ),
      ReviewListeningSongs(:final songs) => SongsView(
        songs: songs,
        busy: state.busy,
        onLoadStreamUrl: controller.loadSongAudioUrl,
        onLoadDownloadUrl: (songId) => controller.loadSongAudioUrl(
          songId,
          purpose: SongAudioPurpose.download,
        ),
        onFinish: controller.finish,
      ),
      ReviewCompleted(:final streakGrew) => CompleteView(
        firstName: firstName,
        streak: state.streak,
        streakGrew: streakGrew,
        busy: state.busy,
        onDone: controller.refresh,
      ),
      ReviewLoading() || ReviewLoadFailed() => const SizedBox.shrink(),
    };
  }
}

/// Outside a session: the logo and the student's avatar.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const CubaniaLogo(height: 40),
          StudentAvatar(name: name),
        ],
      ),
    );
  }
}

/// During a session: the title in the middle and the clock on the right.
class _FlowHeader extends StatelessWidget {
  const _FlowHeader({required this.title, required this.timer});

  final String title;
  final Widget? timer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            const SizedBox(width: 44),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CubaniaColors.textMuted,
                ),
              ),
            ),
            SizedBox(width: 44, child: timer),
          ],
        ),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: FeatureIcon(icon: Icons.cloud_off_rounded)),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center, style: CubaniaText.lead),
          const SizedBox(height: 24),
          FilledButton(onPressed: onRetry, child: const Text('Reintentar')),
        ],
      ),
    );
  }
}
