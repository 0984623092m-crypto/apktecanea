import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import '../../core/widgets/header_actions.dart';
import '../../core/widgets/navy_header.dart';
import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import '../subjects/subject_screen.dart';
import 'lecture_card.dart';
import 'schedule_card.dart';

class ScheduleScreen extends ConsumerStatefulWidget {
  const ScheduleScreen({super.key, required this.user, required this.onRefresh});

  final User user;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends ConsumerState<ScheduleScreen> {
  late final Timer _clock;

  /// رقم اليوم الذي ضغطه الطالب، وإلا يُعرض اليوم الحالي
  int? _picked;

  @override
  void initState() {
    super.initState();
    // كي تتحول المحاضرة إلى «جارية» ثم «منتهية» دون إعادة فتح الصفحة
    _clock = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(revisionProvider);
    final study = myStudy(ref.watch(storeProvider), Claims.of(widget.user));
    final now = DateTime.now();
    final week = studyWeek(now);
    final todayIndex = dayIndex(now);
    final selected = _picked ?? (todayIndex < week.length ? todayIndex : 0);
    final date = week[selected];
    final isToday = DateUtils.isSameDay(date, now);
    final entries = entriesOn(study.rows('schedule_entries'), date);
    final allDone =
        isToday &&
        entries.isNotEmpty &&
        entries.every((e) => lectureStatus(e, date, now) == LectureStatus.done);
    final theme = Theme.of(context);
    final shortDate = formatDay(date).replaceFirst('،', '');

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: widget.onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            NavyHeader(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'الجدول الدراسي',
                              style: TextStyle(
                                color: gold,
                                fontSize: 27,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${formatDay(date)} ${date.year}',
                              style: const TextStyle(color: Colors.white, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      HeaderActions(user: widget.user),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Divider(height: 1, color: Colors.white.withValues(alpha: 0.18)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (var i = 0; i < week.length; i++)
                        Expanded(child: _day(week[i], i == selected, () => _picked = i)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: isToday ? 'محاضرات اليوم' : 'المحاضرات',
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                        ),
                        TextSpan(text: ' - $shortDate'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (entries.isEmpty)
                    const Card(child: ListTile(title: Text('لا دوام في هذا اليوم'))),
                  for (final e in entries)
                    ScheduleCard(
                      entry: e,
                      subjectName: study.subjects[e['subject_id']]!['name'] as String,
                      code: study.subjects[e['subject_id']]!['code'] as String?,
                      status: lectureStatus(e, date, now),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SubjectScreen(
                            user: widget.user,
                            subjectId: e['subject_id'] as String,
                          ),
                        ),
                      ),
                    ),
                  if (allDone)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'انتهت جميع محاضرات اليوم • وقت راحة ☕',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: theme.colorScheme.primary),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _day(DateTime date, bool selected, VoidCallback pick) {
    final color = selected ? navyDeep : Colors.white;
    // "الاثنين" تظهر "اثنين" كما في التصميم
    final name = dayNames[date.weekday % 7].replaceFirst('ال', '');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(pick),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? gold : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(name, style: TextStyle(color: color, fontSize: 14)),
            ),
            Text(
              '${date.day}',
              style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
