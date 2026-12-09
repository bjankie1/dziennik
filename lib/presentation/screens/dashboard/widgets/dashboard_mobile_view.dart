import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/school_calendar.dart';
import '../../../../core/utils/polish_date_formatter.dart';
import '../../../../domain/models/lesson_slot.dart';
import '../../../../domain/models/message_thread.dart';
import '../../../providers/school_providers.dart';
import '../../../providers/sync_provider.dart';
import '../../../widgets/common/grade_badge_pill.dart';
import '../../../widgets/common/justification_request_banner.dart';
import '../../grades/grade_details_modal.dart';
import 'dashboard_tasks_card.dart';
import 'dashboard_upcoming_exam_card.dart';

/// Ergonomic Mobile Dashboard View (`< 1024px`, `REQ-ARCH-01`, `REQ-ARCH-02`).
class DashboardMobileView extends ConsumerWidget {
  const DashboardMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studentAsync = ref.watch(studentProfileProvider);
    final scheduleAsync = ref.watch(todayScheduleProvider);
    final upcomingExam = ref.watch(upcomingExamProvider).value;
    final recentGradesAsync = ref.watch(recentGradesProvider);
    final messagesAsync = ref.watch(messagesProvider);
    final unreadMessagesCount = ref.watch(unreadMessagesCountProvider);
    final syncState = ref.watch(syncProvider);

    final messages =
        (messagesAsync.value ?? []).where((m) => !m.isArchived).toList();

    final now = ref.watch(currentTimeProvider);
    final isWeekend =
        now.weekday == DateTime.saturday || now.weekday == DateTime.sunday;
    final formattedDate = PolishDateFormatter.formatShortDayHeader(now);

    final lessons = scheduleAsync.value ?? [];
    final completedCount = lessons
        .where((l) => l.status == LessonStatus.canceled || l.isCompletedAt(now))
        .length;
    final firstLesson = lessons.isNotEmpty ? lessons.first : null;
    final lastLesson = lessons.isNotEmpty ? lessons.last : null;
    final cancelledLessons =
        lessons.where((l) => l.status == LessonStatus.canceled).toList();
    final effectiveCount = lessons.length - cancelledLessons.length;
    final startTimeStr =
        firstLesson != null ? 'Początek ${firstLesson.startTime}' : 'Brak lekcji';
    final endTimeStr = lastLesson != null
        ? 'Koniec zajęć: ${lastLesson.endTime} • $effectiveCount lekcji efektywnych'
        : 'Dzień wolny';
    final statusNoteStr = lessons.isEmpty
        ? (isWeekend ? 'Weekend' : 'Dzień wolny')
        : (cancelledLessons.isNotEmpty
            ? 'Lekcja ${cancelledLessons.first.lessonNumber} odwołana'
            : (lessons.any((l) => l.status == LessonStatus.substituted)
                ? 'Zastępstwo w planie'
                : 'Zgodnie z planem'));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(syncProvider.notifier).syncNow();
        },
        color: AppColors.primary,
        child: ListView(
          cacheExtent: 2000.0,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          children: [
            // Top Academic Status Micro-Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            formattedDate,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: AppColors.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 4,
                          height: 4,
                          decoration: const BoxDecoration(
                            color: AppColors.outlineVariant,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          SchoolCalendar.currentSemesterLabel(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLowest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.eco,
                          size: 14,
                          color: AppColors.secondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          ref.watch(attendanceSummaryProvider).hasData
                              ? '${ref.watch(attendanceSummaryProvider).physicalPercentage.toStringAsFixed(1)}% Frekw.'
                              : '${(studentAsync.value?.attendancePercentage ?? 0.0).toStringAsFixed(1)}% Frekw.',
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Sync Status Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: syncState.isDemoMode
                    ? const Color(0xFFFFFBEB)
                    : const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: syncState.isDemoMode
                      ? const Color(0xFFFDE68A)
                      : const Color(0xFFBBF7D0),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: syncState.isDemoMode
                          ? const Color(0xFFF59E0B).withValues(alpha: 0.15)
                          : const Color(0xFF16A34A).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      syncState.isDemoMode
                          ? Icons.science_outlined
                          : Icons.cloud_done_outlined,
                      size: 16,
                      color: syncState.isDemoMode
                          ? const Color(0xFFD97706)
                          : const Color(0xFF16A34A),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                syncState.isDemoMode
                                    ? 'Tryb demonstracyjny'
                                    : 'Połączono z Librus Synergia',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: syncState.isDemoMode
                                      ? const Color(0xFF92400E)
                                      : const Color(0xFF166534),
                                ),
                              ),
                            ),
                            if (syncState.connectedLogin != null &&
                                !syncState.isDemoMode) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  '(${syncState.connectedLogin})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF15803D),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          'Ostatnia synchronizacja: ${syncState.formattedLastSync}',
                          style: TextStyle(
                            fontSize: 11,
                            color: syncState.isDemoMode
                                ? const Color(0xFFB45309)
                                : const Color(0xFF15803D),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: syncState.isSyncing
                        ? null
                        : () async {
                            await ref.read(syncProvider.notifier).syncNow();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Zsynchronizowano dane z Librusem'),
                                  duration: Duration(seconds: 2),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: syncState.isDemoMode
                            ? const Color(0xFFD97706).withValues(alpha: 0.1)
                            : const Color(0xFF16A34A).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: syncState.isSyncing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primary,
                              ),
                            )
                          : Text(
                              'Odśwież',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: syncState.isDemoMode
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF16A34A),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            const JustificationRequestBanner(
              showDetailsLink: true,
              bottomSpacing: 10,
            ),

            // Daily Schedule Hero Card (Mobile)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      const Text(
                        'DZISIEJSZY PLAN ZAJĘĆ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (lessons.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$completedCount / ${lessons.length} zrealizowane',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryFixed.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              statusNoteStr,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (lessons.isEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer.withValues(
                              alpha: 0.5,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.weekend_rounded,
                            color: AppColors.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isWeekend
                                    ? 'Brak zajęć dzisiaj • Weekend 🎉'
                                    : 'Brak lekcji na dzisiaj • Dzień wolny 🎉',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isWeekend
                                    ? 'Odpocznij i zregeneruj siły przed nowym tygodniem.'
                                    : 'Ciesz się wolnym czasem lub powtórz materiał.',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    const SizedBox(height: 10),
                    Text(
                      startTimeStr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      endTimeStr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...lessons.take(4).map(
                          (l) {
                            final isInProgress = l.isHappeningAt(now);
                            final isCompleted = l.isCompletedAt(now);
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 3),
                              padding: EdgeInsets.symmetric(
                                horizontal: isInProgress ? 8 : 0,
                                vertical: isInProgress ? 6 : 2,
                              ),
                              decoration: isInProgress
                                  ? BoxDecoration(
                                      color: AppColors.primaryFixed
                                          .withValues(alpha: 0.25),
                                      borderRadius: BorderRadius.circular(8),
                                    )
                                  : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (isCompleted) ...[
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: AppColors.secondary,
                                        ),
                                        const SizedBox(width: 5),
                                      ] else if (isInProgress) ...[
                                        const Icon(
                                          Icons.play_circle_fill_rounded,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 5),
                                      ],
                                      Text(
                                        l.startTime,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: isInProgress
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isInProgress
                                              ? AppColors.primary
                                              : AppColors.onSurface,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          l.subjectName,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isInProgress
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: isInProgress
                                                ? AppColors.primary
                                                : AppColors.onSurface,
                                            decoration:
                                                l.status == LessonStatus.canceled
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (isInProgress)
                                        Text(
                                          'Zostało ${l.remainingMinutesAt(now)} min',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        )
                                      else if (l.room.isNotEmpty)
                                        ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 96,
                                          ),
                                          child: Text(
                                            'Sala ${l.room}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            textAlign: TextAlign.right,
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.outline,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (isInProgress) ...[
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(3),
                                      child: LinearProgressIndicator(
                                        value: l.progressAt(now),
                                        minHeight: 4,
                                        backgroundColor:
                                            AppColors.surfaceContainerHigh,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                  ],
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => context.go('/plan-lekcji'),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Flexible(
                            child: Text(
                              'Zobacz pełny plan lekcji',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (upcomingExam != null) ...[
              const SizedBox(height: 16),
              DashboardUpcomingExamCard(exam: upcomingExam),
            ],
            const SizedBox(height: 16),
            const DashboardTasksCard(isCompact: true),
            const SizedBox(height: 16),

            // Messages & Communications (Mobile)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: unreadMessagesCount > 0
                      ? AppColors.primary.withValues(alpha: 0.35)
                      : AppColors.outlineVariant.withValues(alpha: 0.3),
                  width: unreadMessagesCount > 0 ? 1.5 : 1.0,
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Flexible(
                            child: Text(
                              'WIADOMOŚCI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.onSurfaceVariant,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          if (unreadMessagesCount > 0) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                '$unreadMessagesCount ${unreadMessagesCount == 1 ? 'nowa' : 'nowe'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      TextButton(
                        onPressed: () => context.go('/wiadomosci'),
                        child: const Text('Wszystkie →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (messages.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(
                        child: Text(
                          'Brak wiadomości w skrzynce',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.outline,
                          ),
                        ),
                      ),
                    )
                  else
                    ...messages
                        .take(3)
                        .map((msg) => _buildMobileMessageItem(context, msg)),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Recent Grades (Mobile)
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      const Text(
                        'OSTATNIE OCENY',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go('/oceny'),
                        child: const Text('Wszystkie →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if ((recentGradesAsync.value ?? []).isNotEmpty)
                    ...recentGradesAsync.value!.take(3).map(
                          (g) {
                            String dateStr;
                            try {
                              dateStr = DateFormat('d MMM', 'pl_PL').format(g.date);
                            } catch (_) {
                              final d = g.date;
                              dateStr =
                                  '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}';
                            }
                            final weightLabel =
                                (g.isCountedToAverage && g.weight > 0)
                                    ? 'waga ${g.weight}'
                                    : 'Nieliczona';
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: GradeBadgePill(
                                value: g.rawValue,
                                numericValue: g.numericValue,
                                size: 38,
                              ),
                              title: Text(
                                g.subjectName,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                '${g.categoryName} • $weightLabel',
                                style: const TextStyle(fontSize: 11),
                              ),
                              trailing: Text(
                                dateStr,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AppColors.outline,
                                ),
                              ),
                              onTap: () => GradeDetailsModal.show(context, g),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileMessageItem(BuildContext context, MessageThread msg) {
    final timeStr = msg.formattedTimestamp;

    return InkWell(
      onTap: () => context.go('/wiadomosci/${msg.id}', extra: msg),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: msg.isUnread
              ? AppColors.primary.withValues(alpha: 0.05)
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: msg.isUnread
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.25))
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: msg.isUnread
                  ? AppColors.primary.withValues(alpha: 0.15)
                  : AppColors.surfaceContainerHigh,
              child: Text(
                msg.senderInitials,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: msg.isUnread
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          msg.senderName,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                msg.isUnread ? FontWeight.w800 : FontWeight.w600,
                            color: AppColors.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        timeStr,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    msg.subject,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          msg.isUnread ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
