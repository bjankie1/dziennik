import 'package:edusync/core/utils/school_calendar.dart';
import 'package:edusync/domain/models/grade.dart';
import 'package:edusync/domain/models/subject.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SchoolCalendar', () {
    test('returns Semester 1 for September through January', () {
      expect(SchoolCalendar.currentSemester(now: DateTime(2026, 9, 1)), 1);
      expect(SchoolCalendar.currentSemester(now: DateTime(2026, 12, 8)), 1);
      expect(SchoolCalendar.currentSemester(now: DateTime(2027, 1, 20)), 1);
    });

    test('returns Semester 2 for February through August', () {
      expect(SchoolCalendar.currentSemester(now: DateTime(2027, 2, 1)), 2);
      expect(SchoolCalendar.currentSemester(now: DateTime(2027, 5, 15)), 2);
      expect(SchoolCalendar.currentSemester(now: DateTime(2027, 6, 25)), 2);
    });

    test('detects Semester 2 early when term-2 grades already exist', () {
      final subjects = [
        Subject(
          id: 'mat',
          name: 'Matematyka',
          teacherName: 'Jan Kowalski',
          grades: [
            Grade(
              id: 'g1',
              subjectName: 'Matematyka',
              rawValue: '5',
              numericValue: 5.0,
              weight: 2,
              category: GradeCategory.exam,
              categoryName: 'Sprawdzian',
              comment: '',
              teacher: 'Jan Kowalski',
              date: DateTime(2027, 1, 25),
              term: 2,
            ),
          ],
        ),
      ];

      expect(
        SchoolCalendar.currentSemester(
          now: DateTime(2027, 1, 25),
          subjects: subjects,
        ),
        2,
      );
    });

    test('formats Polish school year and badge cleanly', () {
      expect(
        SchoolCalendar.currentSchoolYearLabel(now: DateTime(2026, 12, 8)),
        '2026/2027',
      );
      expect(
        SchoolCalendar.currentSchoolYearLabel(now: DateTime(2027, 3, 10)),
        '2026/2027',
      );
      expect(
        SchoolCalendar.currentSemesterBadge(now: DateTime(2026, 12, 8)),
        'Semestr 1 • 2026/2027',
      );
      expect(
        SchoolCalendar.currentSemesterBadge(now: DateTime(2027, 3, 10)),
        'Semestr 2 • 2026/2027',
      );
    });
  });
}
