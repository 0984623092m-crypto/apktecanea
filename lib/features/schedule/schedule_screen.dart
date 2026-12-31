import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/providers.dart';
import '../../data/schedule_logic.dart';
import '../subjects/subject_screen.dart';
import 'lecture_card.dart';

class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key, required this.user, required this.onRefresh});

  final User user;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revisionProvider);
    final study = myStudy(ref.watch(storeProvider), Claims.of(user));
    final entries = study.rows('schedule_entries');
    final today = dayIndex(DateTime.now());

    return DefaultTabController(
      length: 5,
      initialIndex: today < 5 ? today : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('الجدول الأسبوعي'),
          bottom: TabBar(
            isScrollable: true,
            tabs: [for (final day in dayNames.take(5)) Tab(text: day)],
          ),
        ),
        body: TabBarView(
          children: [
            for (var day = 0; day < 5; day++)
              RefreshIndicator(
                onRefresh: onRefresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!entries.any((e) => e['day_of_week'] == day))
                      const Padding(
                        padding: EdgeInsets.all(32),
                        child: Text('لا دوام', textAlign: TextAlign.center),
                      ),
                    for (final e
                        in entries.where((e) => e['day_of_week'] == day).toList()..sort(
                          (a, b) =>
                              (a['start_time'] as String).compareTo(b['start_time'] as String),
                        ))
                      LectureCard(
                        entry: e,
                        subjectName: study.subjects[e['subject_id']]!['name'] as String,
                        code: study.subjects[e['subject_id']]!['code'] as String?,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                SubjectScreen(user: user, subjectId: e['subject_id'] as String),
                          ),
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
}
