import 'package:edusync/domain/models/attendance_record.dart';
import 'package:edusync/domain/models/attendance_summary.dart';
import 'package:flutter_test/flutter_test.dart';

AttendanceRecord _record({
  required String id,
  required AttendanceType type,
  JustificationStatus status = JustificationStatus.none,
}) {
  return AttendanceRecord(
    id: id,
    date: DateTime(2026, 9, 10),
    lessonNumber: 1,
    subjectName: 'Matematyka',
    type: type,
    timeSlot: '08:00 - 08:45',
    justificationStatus: status,
  );
}

void main() {
  group('AttendanceSummary.compute', () {
    test('counts lates as present and excludes exempted (zw) from penalty', () {
      final records = [
        _record(id: '1', type: AttendanceType.late),
        _record(id: '2', type: AttendanceType.excusedLate),
        _record(id: '3', type: AttendanceType.absent),
        _record(id: '4', type: AttendanceType.excused),
        _record(id: '5', type: AttendanceType.exempted),
      ];

      final summary = AttendanceSummary.compute(
        records: records,
        stats: const {'presenceCount': 6},
      );

      // Total countable = 6 presence + 2 lates + 1 absent + 1 excused = 10
      // (exempted is NOT in countable denominator)
      expect(summary.hasData, isTrue);
      expect(summary.presenceCount, 6);
      expect(summary.latesCount, 2);
      expect(summary.unexcusedCount, 1);
      expect(summary.excusedCount, 1);
      expect(summary.exemptedCount, 1);
      expect(summary.totalLessons, 10);
      // Physical = (6 + 2) / 10 = 80.0%
      expect(summary.physicalPercentage, closeTo(80.0, 0.01));
      // Settled = (6 + 2 + 1) / 10 = 90.0%
      expect(summary.settledPercentage, closeTo(90.0, 0.01));
      expect(summary.meetsAnnualGoal, isFalse);
      expect(summary.meetsLegalMinimum, isTrue);
    });

    test('prefers Librus officialPercentage when provided in stats', () {
      final summary = AttendanceSummary.compute(
        records: [_record(id: '1', type: AttendanceType.absent)],
        stats: const {
          'presenceCount': 200,
          'officialPercentage': 93.4,
          'percentage': 93.4,
        },
      );

      expect(summary.hasData, isTrue);
      expect(summary.physicalPercentage, closeTo(93.4, 0.01));
      expect(summary.meetsAnnualGoal, isTrue);
    });

    test('does not invent fake 142 presence or 98.6% when empty', () {
      final summary = AttendanceSummary.compute(
        records: const [],
        stats: null,
      );

      expect(summary.hasData, isFalse);
      expect(summary.presenceCount, 0);
      expect(summary.totalLessons, 0);
      expect(summary.physicalPercentage, 0.0);
      expect(summary.meetsAnnualGoal, isFalse);
    });

    test('handles pending justification without double-counting', () {
      final records = [
        _record(
          id: '1',
          type: AttendanceType.absent,
          status: JustificationStatus.requested,
        ),
        _record(
          id: '2',
          type: AttendanceType.absent,
          status: JustificationStatus.approved,
        ),
      ];

      final summary = AttendanceSummary.compute(
        records: records,
        stats: const {'presenceCount': 8},
      );

      expect(summary.unexcusedCount, 0);
      expect(summary.pendingCount, 1);
      expect(summary.excusedCount, 1);
      expect(summary.totalLessons, 10);
      expect(summary.physicalPercentage, closeTo(80.0, 0.01));
      expect(summary.settledPercentage, closeTo(90.0, 0.01));
    });

    test('does not produce bogus ~2.8% when presenceCount is 0 and only absences/lates exist', () {
      final records = [
        _record(id: 'l1', type: AttendanceType.late),
        _record(id: 'l2', type: AttendanceType.late),
        for (int i = 0; i < 70; i++)
          _record(id: 'a$i', type: AttendanceType.absent),
      ];

      final summary = AttendanceSummary.compute(
        records: records,
        stats: const {'presenceCount': 0, 'percentage': null},
      );

      expect(summary.hasData, isFalse);
      expect(summary.physicalPercentage, 0.0);
    });
  });
}
