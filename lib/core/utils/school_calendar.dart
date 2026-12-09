import '../../domain/models/subject.dart';

/// Polish school calendar helper providing real semester and school-year labels
/// instead of hardcoded `'Tydzień A'` / `'Semestr 1'` placeholders.
class SchoolCalendar {
  SchoolCalendar._();

  /// Returns the active semester (`1` or `2`).
  ///
  /// If [subjects] already contain any grade recorded in term 2, returns `2`.
  /// Otherwise uses the standard Polish school calendar:
  /// - September–January (months 9..12 and 1) -> Semester 1
  /// - February–August (months 2..8) -> Semester 2
  static int currentSemester({
    DateTime? now,
    List<Subject>? subjects,
  }) {
    if (subjects != null) {
      final hasTerm2Grades = subjects.any(
        (s) => s.grades.any((g) => g.term == 2),
      );
      if (hasTerm2Grades) return 2;
    }

    final dt = now ?? DateTime.now();
    return (dt.month >= 2 && dt.month <= 8) ? 2 : 1;
  }

  /// Returns the current Polish school year label, e.g. `'2026/2027'`.
  static String currentSchoolYearLabel({DateTime? now}) {
    final dt = now ?? DateTime.now();
    final startYear = dt.month >= 9 ? dt.year : dt.year - 1;
    return '$startYear/${startYear + 1}';
  }

  /// Short label for compact pills (e.g. mobile dashboard): `'Semestr 1'`.
  static String currentSemesterLabel({
    DateTime? now,
    List<Subject>? subjects,
  }) {
    return 'Semestr ${currentSemester(now: now, subjects: subjects)}';
  }

  /// Full badge label for desktop dashboard: `'Semestr 1 • 2026/2027'`.
  static String currentSemesterBadge({
    DateTime? now,
    List<Subject>? subjects,
  }) {
    final sem = currentSemester(now: now, subjects: subjects);
    final year = currentSchoolYearLabel(now: now);
    return 'Semestr $sem • $year';
  }
}
