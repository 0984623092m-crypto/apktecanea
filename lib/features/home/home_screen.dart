import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/theme_mode.dart';
import '../schedule/lecture_card.dart';
import 'home_header.dart';
import '../../data/attendance.dart';
import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import '../../data/version.dart';
import '../admin/approvals_screen.dart';
import '../subjects/subject_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    super.key,
    required this.user,
    required this.syncFailed,
    required this.onRefresh,
    required this.onShowSchedule,
  });

  final User user;
  final bool syncFailed;
  final Future<void> Function() onRefresh;
  final VoidCallback onShowSchedule;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final Timer _clock;
  String? _version;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  void _showAccount() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ThemeSwitcher(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('تسجيل الخروج'),
                onTap: () {
                  Navigator.pop(context);
                  signOut(ref);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAlerts(List<String> alerts, bool canApprove) {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            if (canApprove)
              ListTile(
                leading: const Icon(Icons.how_to_reg),
                title: const Text('طلبات التسجيل'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    this.context,
                    MaterialPageRoute(builder: (_) => const ApprovalsScreen()),
                  );
                },
              ),
            for (final alert in alerts)
              ListTile(leading: const Icon(Icons.notifications_none), title: Text(alert)),
            if (alerts.isEmpty && !canApprove) const ListTile(title: Text('لا إشعارات')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final claims = Claims.of(widget.user);
    final theme = Theme.of(context);
    final colors = theme.extension<StatusColors>()!;
    final now = DateTime.now();

    final study = myStudy(store, claims);
    final entries = study.rows('schedule_entries');
    final lecture = currentOrNext(entries, now);
    final exam = nextExam(study.rows('exams'), now);
    final today = entriesOn(entries, now);
    final log = AttendanceLog(widget.user.id);
    final unmarked = today.where(
      (e) =>
          e['session_type'] == 'practical' &&
          timeOn(now, e['end_time'] as String).isBefore(now) &&
          !log.read(e['subject_id'] as String).containsKey(dateKey(now)),
    );
    final pinned = store.rows('events').where((e) => e['is_pinned'] == true);

    String subjectName(Item row) => study.subjects[row['subject_id']]!['name'] as String;
    void openSubject(Item row) => Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SubjectScreen(user: widget.user, subjectId: row['subject_id'] as String),
      ),
    );

    final config = store.rows('app_config').firstOrNull;
    final updateUrl = config?['telegram_update_url'] as String?;
    final hasUpdate =
        _version != null &&
        updateUrl != null &&
        isNewer(config!['latest_apk_version'] as String, _version!);
    final department =
        store.rows('departments').where((d) => d['id'] == claims.departmentId).firstOrNull?['name']
            as String?;

    final alerts = [
      for (final e in pinned) e['title'] as String,
      if (exam != null) 'امتحان ${subjectName(exam)} قريباً',
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            HomeHeader(
              name: widget.user.userMetadata?['full_name'] as String? ?? '',
              department: department,
              now: now,
              lecture: lecture,
              subjectName: lecture == null ? null : subjectName(lecture.entry),
              hasAlerts: alerts.isNotEmpty,
              onAccount: _showAccount,
              onBell: () => _showAlerts(alerts, claims.canApprove),
              onLecture: lecture == null ? null : () => openSubject(lecture.entry),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.syncFailed)
                    Text(
                      'تعذرت المزامنة، تُعرض البيانات المحفوظة',
                      style: TextStyle(color: colors.warning),
                    ),
                  if (hasUpdate)
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.system_update, color: colors.info),
                        title: const Text('يتوفر إصدار جديد'),
                        onTap: () =>
                            launchUrl(Uri.parse(updateUrl), mode: LaunchMode.externalApplication),
                      ),
                    ),
                  for (final event in pinned)
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.push_pin, color: colors.info),
                        title: Text(event['title'] as String),
                      ),
                    ),
                  if (exam != null)
                    Card(
                      child: ListTile(
                        leading: Icon(Icons.assignment, color: colors.warning),
                        title: Text('امتحان ${subjectName(exam)}'),
                        subtitle: Text(
                          _countdown(DateTime.parse(exam['exam_datetime'] as String), now),
                        ),
                        onTap: () => openSubject(exam),
                      ),
                    ),
                  for (final entry in unmarked)
                    Card(
                      child: ListTile(
                        title: Text('حضور مخبر ${subjectName(entry)}'),
                        trailing: Wrap(
                          children: [
                            TextButton(
                              onPressed: () => _mark(log, entry, Attendance.present),
                              child: const Text('حضرت'),
                            ),
                            TextButton(
                              onPressed: () => _mark(log, entry, Attendance.absent),
                              child: Text('غبت', style: TextStyle(color: colors.danger)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'الجدول الدراسي اليومي',
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      TextButton(onPressed: widget.onShowSchedule, child: const Text('عرض الكل')),
                    ],
                  ),
                  Text(formatDay(now), style: theme.textTheme.bodySmall),
                  const SizedBox(height: 8),
                  if (today.isEmpty) const Card(child: ListTile(title: Text('لا دوام اليوم'))),
                  for (final e in today)
                    LectureCard(
                      entry: e,
                      subjectName: subjectName(e),
                      code: study.subjects[e['subject_id']]!['code'] as String?,
                      highlight:
                          lecture != null &&
                              lecture.entry['id'] == e['id'] &&
                              lecture.start.day == now.day
                          ? (lecture.ongoing ? 'جارية الآن' : 'المحاضرة القادمة')
                          : null,
                      onTap: () => openSubject(e),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _mark(AttendanceLog log, Item entry, Attendance status) async {
    final revision = ref.read(revisionProvider.notifier);
    await log.set(entry['subject_id'] as String, dateKey(DateTime.now()), status);
    revision.bump();
  }

  static String _countdown(DateTime at, DateTime now) {
    final left = at.difference(now);
    return left.inDays > 0
        ? 'بعد ${left.inDays} يوم و${left.inHours % 24} ساعة'
        : 'بعد ${left.inHours} ساعة و${left.inMinutes % 60} دقيقة';
  }
}
