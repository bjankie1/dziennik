---
quick_id: 261206-hzp
slug: fix-dashboard-and-librus-attendance-calc
status: complete
completed: 2026-12-06
commits:
  - f6ac1ed
  - 70f38c1
---

# Quick Task Summary: Fix Dashboard & Librus Attendance Calculation

## Changes Made

### 1. Librus Attendance Scraper (`functions/src/librus_client.js`)
- Extracted and exported pure `parseAttendanceHtml(html)` helper used by `LibrusClient.fetchAttendance()`.
- Removed hardcoded fake baseline `let presenceCount = 142;` (now starts at `0`).
- Added `_parseAttendanceSummary($)` to parse Librus's summary table (`Okres 1` / `Okres 2` / `Razem` / `Cały rok`, handling Polish decimal commas `,`) and inline `Frekwencja: X%` fallback to extract real `presenceCount` and `officialPercentage`.
- Separated `exempted` (`zw`) into `exemptedCount` so exemptions no longer reduce attendance percentage.
- Included `lateCount` (`sp` / `su`) in the numerator of the attendance formula: `(presenceCount + lateCount) / (presenceCount + lateCount + absenceCount + excusedCount) * 100`.
- Updated `functions/test/attendance_parsing.test.js` to test the real exported `parseAttendanceHtml` function directly (7/7 tests passing; 104/104 total `functions` tests passing).

### 2. Unified Flutter Attendance Calculation & Dashboard UI
- Created `lib/domain/models/attendance_summary.dart` with `AttendanceSummary.compute(...)` as the single source of truth for `physicalPercentage`, `settledPercentage`, counts, and goal/minimum checks.
- Removed hardcoded fake defaults (`142`, `94.2`, `98.6`) from `FirestoreAttendanceDataSource.getAttendanceStats()` and `FirestoreScheduleDataSource.getStudentProfile()`.
- Added `attendanceSummaryProvider` in `lib/presentation/providers/school_providers.dart`.
- Wired `AttendanceScreen`, `DashboardMetricsColumn` (desktop), and `DashboardMobileView` (mobile) to `attendanceSummaryProvider` so all screens display the exact same attendance percentage formatted to 1 decimal place.
- Made `DashboardMetricsColumn`'s annual goal label (`Cel roczny: 90% ...`), status color, and progress bar flex dynamic and safely clamped to `0..100`.
- Added unit tests in `test/domain/models/attendance_summary_test.dart` (4/4 passing; 0 analyzer errors/warnings on modified files).

## Verification
- `npm test` in `functions/`: **104/104 passed** (including 7/7 in `test/attendance_parsing.test.js`).
- `flutter test test/domain/models/attendance_summary_test.dart`: **4/4 passed**.
- `flutter analyze` on all 8 modified/new Dart files: **0 errors, 0 warnings**.
