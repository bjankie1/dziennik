import 'package:edusync/domain/models/attendance_record.dart';
import 'package:edusync/domain/models/lesson_slot.dart';
import 'package:edusync/presentation/providers/school_providers.dart';
import 'package:edusync/presentation/screens/schedule/widgets/agenda_lesson_card.dart';
import 'package:edusync/presentation/screens/schedule/widgets/agenda_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pl_PL');
  });

  const lesson7Teacher =
      'Duda-Radicchio Wioletta przesunięcie Doradztwo zawodowe- Joanna Romanowska';

  const lesson7 = LessonSlot(
    lessonNumber: 7,
    subjectName: 'Matematyka',
    startTime: '13:35',
    endTime: '14:20',
    room: 'Sala szkolna',
    teacher: lesson7Teacher,
    status: LessonStatus.normal,
  );

  final monday = DateTime(2026, 12, 28);

  Widget wrapCard({
    required LessonSlot slot,
    required DateTime date,
    required double width,
    double textScale = 1.0,
  }) {
    return ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(
          size: Size(width, 900),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width - 24,
                  child: AgendaLessonCard(slot: slot, date: date),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  for (final width in [360.0, 390.0]) {
    testWidgets(
      'Lesson 7 renders subject horizontally and wraps long teacher inside card at ${width.toInt()}px',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          wrapCard(slot: lesson7, date: monday, width: width),
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(AgendaLessonCard)),
        );
        container
            .read(currentTimeProvider.notifier)
            .setNow(DateTime(2026, 12, 28, 10, 0));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final cardRect = tester.getRect(find.byType(AgendaLessonCard));
        final subjectRect = tester.getRect(find.text('Matematyka'));
        final teacherRect = tester.getRect(find.text(lesson7Teacher));

        expect(subjectRect.height, lessThan(40));
        expect(subjectRect.width, greaterThan(60));
        expect(teacherRect.top, greaterThanOrEqualTo(subjectRect.bottom - 1));
        expect(teacherRect.right, lessThanOrEqualTo(cardRect.right + 0.5));
      },
    );
  }

  testWidgets(
    'Normal short lesson stays on a single horizontal row when space permits',
    (tester) async {
      // Ahem test font renders wide square glyphs, so use 460px width for exact lesson 6 labels.
      const width = 460.0;
      await tester.binding.setSurfaceSize(const Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const normalLesson = LessonSlot(
        lessonNumber: 6,
        subjectName: 'Matematyka',
        startTime: '12:40',
        endTime: '13:25',
        room: 'Sala szkolna',
        teacher: 'Henkelman Maja',
        status: LessonStatus.normal,
      );

      await tester.pumpWidget(
        wrapCard(slot: normalLesson, date: monday, width: width),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaLessonCard)),
      );
      container
          .read(currentTimeProvider.notifier)
          .setNow(DateTime(2026, 12, 28, 10, 0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final subjectRect = tester.getRect(find.text('Matematyka'));
      final teacherRect = tester.getRect(find.text('Henkelman Maja'));

      expect((subjectRect.center.dy - teacherRect.center.dy).abs(), lessThan(8));
      expect(teacherRect.left, greaterThan(subjectRect.right));
    },
  );

  testWidgets(
    'AgendaView handles live badge, pending attendance banner, and Lesson 7 at 360px with 1.3x text scale',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final weekMap = <int, List<LessonSlot>>{
        1: const [
          LessonSlot(
            lessonNumber: 5,
            subjectName: 'Język angielski',
            startTime: '11:45',
            endTime: '12:30',
            room: 'Sala szkolna',
            teacher: 'Tychańska Magdalena',
            status: LessonStatus.normal,
          ),
          LessonSlot(
            lessonNumber: 6,
            subjectName: 'Fizyka',
            startTime: '12:40',
            endTime: '13:25',
            room: 'Sala 204',
            teacher: 'Nowak Piotr',
            status: LessonStatus.normal,
            attendanceType: AttendanceType.absent,
            attendanceJustificationStatus: JustificationStatus.requested,
          ),
          lesson7,
        ],
      };

      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 900),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: 336,
                    child: AgendaView(
                      currentWeekMonday: monday,
                      weekMap: weekMap,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaView)),
      );
      container.read(selectedScheduleDayProvider.notifier).setDay(0);
      container
          .read(currentTimeProvider.notifier)
          .setNow(DateTime(2026, 12, 28, 12, 0));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Dziś'), findsOneWidget);
      expect(find.text('Trwa teraz • Zostało 30 min'), findsOneWidget);
      expect(find.text('Oczekuje na weryfikację'), findsNWidgets(2));
      expect(find.text('WERYFIKACJA'), findsOneWidget);
    },
  );

  testWidgets(
    'LessonDetailsModal keeps Lesson 7 long teacher text inside Dialog bounds at 360px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        wrapCard(slot: lesson7, date: monday, width: 360),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaLessonCard)),
      );
      container
          .read(currentTimeProvider.notifier)
          .setNow(DateTime(2026, 12, 28, 10, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AgendaLessonCard));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      final dialogFinder = find.byType(Dialog);
      expect(dialogFinder, findsOneWidget);

      final dialogRect = tester.getRect(dialogFinder);
      final teacherFinder = find.descendant(
        of: dialogFinder,
        matching: find.text(lesson7Teacher),
      );
      expect(teacherFinder, findsOneWidget);

      final teacherRect = tester.getRect(teacherFinder);
      expect(teacherRect.left, greaterThanOrEqualTo(dialogRect.left - 0.5));
      expect(teacherRect.right, lessThanOrEqualTo(dialogRect.right + 0.5));
    },
  );

  testWidgets(
    'LessonDetailsModal handles long originalRoom and substituteTeacher without overflow at 360px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const substitutedLesson = LessonSlot(
        lessonNumber: 7,
        subjectName: 'Matematyka',
        startTime: '13:35',
        endTime: '14:20',
        room: 'Sala gimnastyczna A',
        originalRoom: 'Sala komputerowa 204',
        teacher: 'Duda-Radicchio Wioletta',
        substituteTeacher: 'Romanowska Joanna (zastępstwo)',
        status: LessonStatus.substituted,
      );

      await tester.pumpWidget(
        wrapCard(slot: substitutedLesson, date: monday, width: 360),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgendaLessonCard)),
      );
      container
          .read(currentTimeProvider.notifier)
          .setNow(DateTime(2026, 12, 28, 10, 0));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(AgendaLessonCard));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Empty teacher string hides person_outline icon in AgendaLessonCard',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      const noTeacherLesson = LessonSlot(
        lessonNumber: 7,
        subjectName: 'Matematyka',
        startTime: '13:35',
        endTime: '14:20',
        room: 'Sala szkolna',
        teacher: '   ',
        status: LessonStatus.normal,
      );

      await tester.pumpWidget(
        wrapCard(slot: noTeacherLesson, date: monday, width: 360),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.person_outline), findsNothing);
    },
  );
}
