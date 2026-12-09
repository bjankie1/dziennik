import 'attendance_record.dart';

/// Unified attendance statistics computed consistently for both Dashboard
/// (desktop & mobile) and the Attendance (`/frekwencja`) screen.
class AttendanceSummary {
  final int presenceCount;
  final int unexcusedCount;
  final int pendingCount;
  final int excusedCount;
  final int exemptedCount;
  final int latesCount;
  final int totalLessons;
  final double physicalPercentage;
  final double settledPercentage;
  final bool hasData;

  const AttendanceSummary({
    required this.presenceCount,
    required this.unexcusedCount,
    required this.pendingCount,
    required this.excusedCount,
    required this.exemptedCount,
    required this.latesCount,
    required this.totalLessons,
    required this.physicalPercentage,
    required this.settledPercentage,
    required this.hasData,
  });

  static const empty = AttendanceSummary(
    presenceCount: 0,
    unexcusedCount: 0,
    pendingCount: 0,
    excusedCount: 0,
    exemptedCount: 0,
    latesCount: 0,
    totalLessons: 0,
    physicalPercentage: 0.0,
    settledPercentage: 0.0,
    hasData: false,
  );

  int get totalAbsences => unexcusedCount + pendingCount + excusedCount;
  bool get meetsAnnualGoal => hasData && physicalPercentage >= 90.0;
  bool get meetsLegalMinimum => !hasData || physicalPercentage >= 50.0;

  /// Computes attendance stats from parsed [records] and backend [stats].
  ///
  /// Rules (Polish school / Librus convention):
  /// - Lates (`late`, `excusedLate`) count as present in the numerator.
  /// - Exemptions (`exempted` / `zw`) do not reduce attendance percentage.
  /// - If Librus provided an `officialPercentage` in the summary table, it is
  ///   used as [physicalPercentage] so the UI matches Librus 1:1.
  factory AttendanceSummary.compute({
    required List<AttendanceRecord> records,
    Map<String, dynamic>? stats,
  }) {
    int unexcused = 0;
    int pending = 0;
    int excused = 0;
    int exempted = 0;
    int lates = 0;
    int presentRecords = 0;

    for (final r in records) {
      if (r.type == AttendanceType.late || r.type == AttendanceType.excusedLate) {
        lates++;
      } else if (r.type == AttendanceType.exempted) {
        exempted++;
      } else if (r.type == AttendanceType.present) {
        presentRecords++;
      } else if (r.justificationStatus == JustificationStatus.requested) {
        pending++;
      } else if (r.type == AttendanceType.excused ||
          r.justificationStatus == JustificationStatus.approved) {
        excused++;
      } else if (r.type == AttendanceType.absent) {
        unexcused++;
      }
    }

    final int backendPresence = (stats?['presenceCount'] as num?)?.toInt() ?? 0;
    final int presenceCount =
        backendPresence > presentRecords ? backendPresence : presentRecords;

    final int effectiveLates =
        lates > 0 ? lates : ((stats?['lateCount'] as num?)?.toInt() ?? 0);
    final int effectiveUnexcused = records.isNotEmpty
        ? unexcused
        : ((stats?['absenceCount'] as num?)?.toInt() ?? 0);
    final int effectiveExcused = records.isNotEmpty
        ? excused
        : ((stats?['excusedCount'] as num?)?.toInt() ?? 0);
    final int effectiveExempted = records.isNotEmpty
        ? exempted
        : ((stats?['exemptedCount'] as num?)?.toInt() ?? 0);

    // Countable lessons exclude exemptions (zw).
    final int totalLessons = presenceCount +
        effectiveLates +
        effectiveUnexcused +
        pending +
        effectiveExcused;

    final double? officialPct =
        (stats?['officialPercentage'] as num?)?.toDouble();
    final double? backendPct = (stats?['percentage'] as num?)?.toDouble();

    final double physicalPercentage;
    final bool hasData;
    if (officialPct != null) {
      physicalPercentage = officialPct.clamp(0.0, 100.0);
      hasData = true;
    } else if (presenceCount > 0 && totalLessons > 0) {
      physicalPercentage =
          (((presenceCount + effectiveLates) / totalLessons) * 100)
              .clamp(0.0, 100.0);
      hasData = true;
    } else if (backendPct != null) {
      physicalPercentage = backendPct.clamp(0.0, 100.0);
      hasData = true;
    } else {
      physicalPercentage = 0.0;
      hasData = false;
    }

    final double settledPercentage;
    if (presenceCount > 0 && totalLessons > 0) {
      settledPercentage =
          (((presenceCount + effectiveLates + effectiveExcused) /
                      totalLessons) *
                  100)
              .clamp(0.0, 100.0);
    } else {
      settledPercentage = physicalPercentage;
    }

    return AttendanceSummary(
      presenceCount: presenceCount,
      unexcusedCount: effectiveUnexcused,
      pendingCount: pending,
      excusedCount: effectiveExcused,
      exemptedCount: effectiveExempted,
      latesCount: effectiveLates,
      totalLessons: totalLessons,
      physicalPercentage: physicalPercentage,
      settledPercentage: settledPercentage,
      hasData: hasData,
    );
  }
}
