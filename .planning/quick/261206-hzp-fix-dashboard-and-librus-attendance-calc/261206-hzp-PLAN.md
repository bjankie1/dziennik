---
quick_id: 261206-hzp
slug: fix-dashboard-and-librus-attendance-calc
title: Fix dashboard and Librus attendance calculation
created: 2026-12-06
status: planned
---

# Quick Plan: Fix Dashboard & Librus Attendance Calculation

## Objective
Fix all attendance calculation bugs across the Librus scraper (`functions/src/librus_client.js`) and Flutter UI (Dashboard Desktop/Mobile + Attendance screen) so attendance percentages are accurate, free of hardcoded fake constants (`142`, `98.6`, `94.2`), and 100% consistent across screens.

## Tasks

### Task 1: Fix Librus attendance scraper & summary parsing (`functions/src/librus_client.js`)
- **Files:** `functions/src/librus_client.js`, `functions/test/attendance_parsing.test.js`
- **Action:**
  1. Extract and export pure `parseAttendanceHtml(html)` helper used by `LibrusClient.fetchAttendance()`.
  2. Remove hardcoded `let presenceCount = 142;` (start from `0`).
  3. Parse Librus `/przegladaj_nb/uczen` summary table (and fallback text regex) to extract official `presenceCount`, `absenceCount`, `excusedCount`, `lateCount`, `exemptedCount`, and `officialPercentage` (handling Polish decimal comma `,`).
  4. Separate `exemptedCount` (`zw`) from `excusedCount` (`u`) so exemptions do not reduce attendance percentage.
  5. Include `lateCount` in the numerator of the attendance formula: `(presenceCount + lateCount) / (presenceCount + lateCount + absenceCount + excusedCount) * 100`.
  6. Update `functions/test/attendance_parsing.test.js` to import and test the real `parseAttendanceHtml` function (summary table parsing, Polish comma decimals, lates counted as present, exemptions excluded from denominator, no fake `142` baseline).
- **Verify:** `node --test functions/test/attendance_parsing.test.js`

### Task 2: Unify Flutter attendance summary calculation & fix Dashboard UI
- **Files:**
  - `lib/domain/models/attendance_summary.dart` (new)
  - `lib/data/repositories/firestore/firestore_attendance_data_source.dart`
  - `lib/data/repositories/firestore/firestore_schedule_data_source.dart`
  - `lib/presentation/providers/school_providers.dart`
  - `lib/presentation/screens/attendance/attendance_screen.dart`
  - `lib/presentation/screens/dashboard/widgets/dashboard_metrics_column.dart`
  - `lib/presentation/screens/dashboard/widgets/dashboard_mobile_view.dart`
  - `test/domain/models/attendance_summary_test.dart` (new)
- **Action:**
  1. Create `AttendanceSummary` model with `AttendanceSummary.compute({required List<AttendanceRecord> records, Map<String, dynamic>? stats})` as the single source of truth for `physicalPercentage`, `settledPercentage`, counts, and `meetsAnnualGoal` / `meetsLegalMinimum`.
  2. Remove hardcoded `142` / `94.2` / `98.6` fallbacks in `FirestoreAttendanceDataSource.getAttendanceStats()` and `FirestoreScheduleDataSource.getStudentProfile()`.
  3. Add `attendanceSummaryProvider` in `school_providers.dart`.
  4. Wire `AttendanceScreen`, `DashboardMetricsColumn`, and `DashboardMobileView` to `attendanceSummaryProvider` so all three show the exact same attendance percentage formatted to 1 decimal place.
  5. Make `'Cel roczny: 90% ...'` label, badge color, and progress bar flex in `DashboardMetricsColumn` dynamic and clamped (`0..100`).
  6. Add comprehensive unit tests in `test/domain/models/attendance_summary_test.dart`.
- **Verify:** `flutter test test/domain/models/attendance_summary_test.dart` and `flutter analyze` on modified files.
