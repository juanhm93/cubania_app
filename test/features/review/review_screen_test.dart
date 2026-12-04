import 'package:cubania_app/core/network/api_exception.dart';
import 'package:cubania_app/features/review/application/review_controller.dart';
import 'package:cubania_app/features/review/data/review_local_store.dart';
import 'package:cubania_app/features/review/domain/review_session.dart';
import 'package:cubania_app/features/review/domain/review_today.dart';
import 'package:cubania_app/features/review/presentation/review_screen.dart';
import 'package:cubania_app/features/review/presentation/widgets/timer_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

// Figures with a YouTube video are left out: the player needs a WebView,
// which widget tests don't have. The MP4 ("Canal 2") is tested with a URL
// that fails, so no video plugin is needed either.
void main() {
  late FakeReviewRepository repository;

  Widget screen() {
    return ProviderScope(
      overrides: [
        reviewRepositoryProvider.overrideWithValue(repository),
        reviewLocalStoreProvider.overrideWithValue(InMemoryReviewLocalStore()),
      ],
      child: MaterialApp(home: ReviewScreen(student: sampleStudent())),
    );
  }

  ReviewToday inProgressAt(
    String nextStep, {
    List<Map<String, dynamic>> selectedFigures = const [
      sampleFigureJson,
      sampleEarlierFigureJson,
    ],
  }) {
    return ReviewToday.fromJson(
      reviewTodayJson(
        status: 'in_progress',
        session: reviewSessionJson(
          nextStep: nextStep,
          selectedFigures: selectedFigures,
        ),
      ),
    );
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  setUp(() {
    repository = FakeReviewRepository()
      ..session = ReviewSession.fromJson(reviewSessionJson(nextStep: 'quiz'));
  });

  testWidgets('home shows the greeting, the streak and the start button', (
    tester,
  ) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    expect(find.text('¡Hola, Ana!'), findsOneWidget);
    expect(find.text('Quiz opcional'), findsOneWidget);
    expect(find.text('Empezar repaso'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('días seguidos'), findsOneWidget);
  });

  testWidgets('starting shows the reminder, then offers the quiz', (
    tester,
  ) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tapText(tester, 'Empezar repaso');
    expect(find.text('Un recordatorio'), findsOneWidget);

    await tapText(tester, 'Entendido, a repasar');
    expect(find.text('¿Te animas al quiz?'), findsOneWidget);
    expect(find.byType(TimerRing), findsOneWidget);
  });

  testWidgets('skipping the quiz asks for the figures', (tester) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    await tapText(tester, 'Empezar repaso');
    await tapText(tester, 'Entendido, a repasar');
    await tapText(tester, 'No, a la acción');

    expect(find.text('Elige 2 figuras'), findsOneWidget);
    expect(find.text('De Iniciación'), findsOneWidget);
    expect(find.text('0/2 elegidas'), findsOneWidget);
    expect(find.byType(TimerRing), findsOneWidget);

    await tapText(tester, 'Dile que no');
    await tapText(tester, 'Enchufla');

    expect(find.text('2/2 elegidas'), findsOneWidget);
    final continueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Repasar estas figuras'),
    );
    expect(continueButton.onPressed, isNotNull);
  });

  testWidgets('answering a question shows whether it was right', (
    tester,
  ) async {
    repository.today = inProgressAt('quiz', selectedFigures: const []);

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tapText(tester, 'Sí, me animo');

    expect(find.text('Pregunta 1 de 5'), findsOneWidget);
    expect(
      find.text('¿Qué figura termina con la pareja de frente?'),
      findsOneWidget,
    );

    await tapText(tester, 'Dile que no');

    expect(repository.answeredOptionIds, [70]);
    expect(find.text('¡Correcto!'), findsOneWidget);
    expect(find.text('Siguiente pregunta'), findsOneWidget);
  });

  testWidgets('finishing after the songs celebrates the streak', (
    tester,
  ) async {
    repository.today = inProgressAt('songs');

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    expect(find.text('La vida es un carnaval'), findsOneWidget);
    expect(find.text('Celia Cruz'), findsOneWidget);

    await tapText(tester, 'Terminar repaso');

    expect(find.text('¡Buen trabajo, Ana!'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('+1'), findsOneWidget);
  });

  testWidgets('the last figure asks before going to the music', (tester) async {
    repository.today = inProgressAt(
      'review_figures',
      selectedFigures: const [sampleEarlierFigureJson],
    );

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    expect(find.text('Figura 1 de 1 · Iniciación'), findsOneWidget);
    expect(find.text('Figura anterior'), findsNothing);

    await tapText(tester, 'Ir a la música');
    expect(find.text('¿Seguro que quieres continuar?'), findsOneWidget);

    await tapText(tester, 'Volver a los videos');
    expect(repository.songsCalls, 0);
    expect(find.text('Enchufla'), findsOneWidget);

    await tapText(tester, 'Ir a la música');
    await tapText(tester, 'Sí, ir a la música');

    expect(repository.viewedFigureIds, [31]);
    expect(find.text('Canciones para practicar'), findsOneWidget);
  });

  testWidgets('a figure with only its MP4 gets the player on Canal 2', (
    tester,
  ) async {
    repository
      ..today = inProgressAt(
        'review_figures',
        selectedFigures: const [sampleFileOnlyFigureJson],
      )
      // Fails, so the test needs no video plugin.
      ..figureVideoUrlError = const ApiException(
        message: 'No disponible',
        statusCode: 503,
      );

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    expect(find.text('Sombrero'), findsOneWidget);
    expect(repository.figureVideoUrlRequests, [(9, 44)]);
    expect(find.text('Canal 2'), findsNothing);
    expect(
      find.text('No se pudo cargar el video. Toca para reintentar'),
      findsOneWidget,
    );
  });

  testWidgets('a used day shows when the next review opens', (tester) async {
    repository.today = ReviewToday.fromJson(reviewTodayJson(status: 'locked'));

    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();

    expect(find.text('Ya repasaste hoy'), findsOneWidget);
    expect(find.text('Tu próximo repaso se abre en'), findsOneWidget);
    expect(find.text('Empezar repaso'), findsNothing);
  });
}
