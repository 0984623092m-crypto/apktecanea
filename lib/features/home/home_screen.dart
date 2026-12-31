import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme.dart';
import '../../core/theme_mode.dart';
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
  });

  final User user;
  final bool syncFailed;
  final Future<void> Function() onRefresh;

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

  static String _hm(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  static const _days = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final claims = Claims.of(widget.user);
    final colors = Theme.of(context).extension<StatusColors>()!;
    final now = DateTime.now();

    // مواد قسم وسنة المستخدم فقط (المالك والإداري يرون أكثر من ذلك)
    final subjects = {
      for (final s in store.rows('subjects'))
        if (s['department_id'] == claims.departmentId && s['year_number'] == claims.yearNumber)
          s['id'] as String: s,
    };
    final groups = myGroups(store);
    List<Item> mine(String table) => store
        .rows(table)
        .where((r) => subjects.containsKey(r['subject_id']) && visibleFor(r, groups))
        .toList();

    final entries = mine('schedule_entries');
    final lecture = currentOrNext(entries, now);
    final exam = nextExam(mine('exams'), now);
    final today = entriesOn(entries, now);
    final log = AttendanceLog(widget.user.id);
    final unmarked = today.where(
      (e) =>
          e['session_type'] == 'practical' &&
          timeOn(now, e['end_time'] as String).isBefore(now) &&
          !log.read(e['subject_id'] as String).containsKey(dateKey(now)),
    );
    final pinned = store.rows('events').where((e) => e['is_pinned'] == true);

    String subjectName(Item row) => subjects[row['subject_id']]!['name'] as String;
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
    final name = widget.user.userMetadata?['full_name'] as String? ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('الرئيسية'),
        actions: [
          IconButton(
            onPressed: () => signOut(ref),
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Text('أهلاً $name', style: Theme.of(context).textTheme.titleLarge),
            if (widget.syncFailed)
              Text(
                'تعذرت المزامنة، تُعرض البيانات المحفوظة',
                style: TextStyle(color: colors.warning),
              ),
            const SizedBox(height: 12),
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
            Card(
              child: lecture == null
                  ? const ListTile(title: Text('لا توجد محاضرات في جدولك'))
                  : ListTile(
                      leading: Icon(
                        Icons.schedule,
                        color: lecture.ongoing ? Theme.of(context).colorScheme.primary : null,
                      ),
                      title: Text(subjectName(lecture.entry)),
                      subtitle: Text(
                        '${lecture.ongoing ? 'جارية الآن' : 'القادمة: ${_days[lecture.start.weekday % 7]}'}'
                        ' • ${_hm(lecture.start)} - ${_hm(lecture.end)}\n'
                        '${lecture.entry['professor_name'] ?? ''} • ${lecture.entry['room_id'] ?? ''}',
                      ),
                      isThreeLine: true,
                      onTap: () => openSubject(lecture.entry),
                    ),
            ),
            if (exam != null)
              Card(
                child: ListTile(
                  leading: Icon(Icons.assignment, color: colors.warning),
                  title: Text('امتحان ${subjectName(exam)}'),
                  subtitle: Text(_countdown(DateTime.parse(exam['exam_datetime'] as String), now)),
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
            if (today.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('دوام اليوم', style: Theme.of(context).textTheme.titleMedium),
              for (final e in today)
                ListTile(
                  dense: true,
                  leading: Text((e['start_time'] as String).substring(0, 5)),
                  title: Text(subjectName(e)),
                  subtitle: Text(e['room_id'] as String? ?? ''),
                  onTap: () => openSubject(e),
                ),
            ],
            if (claims.canApprove)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.how_to_reg),
                  title: const Text('طلبات التسجيل'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ApprovalsScreen()),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            const Center(child: ThemeSwitcher()),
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
