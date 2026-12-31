import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/schedule_logic.dart';
import '../schedule/lecture_card.dart';

/// جلسات المادة من النوع المطلوب، وإن لم توجد فكل جلساتها
List<Item> sessionsFor(
  List<Item> entries,
  String subjectId,
  String type,
  Map<String, String> groups,
) {
  final mine = entries.where((e) => e['subject_id'] == subjectId && visibleFor(e, groups)).toList();
  final ofType = mine.where((e) => e['session_type'] == type).toList();
  return ofType.isEmpty ? mine : ofType;
}

/// شريط التبويبات الذهبي
class SegmentBar extends StatelessWidget {
  const SegmentBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelected(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  decoration: BoxDecoration(
                    color: i == selected ? gold : Colors.transparent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: i == selected ? navyDeep : null,
                      fontWeight: i == selected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.sessions,
    required this.exam,
    required this.records,
    required this.onTap,
    this.menu,
  });

  final Item subject;
  final List<Item> sessions;
  final Item? exam;
  final Iterable<Enum> records;
  final VoidCallback onTap;
  final Widget? menu;

  String? _first(String column) => sessions.map((e) => e[column] as String?).nonNulls.firstOrNull;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final code = subject['code'] as String?;
    final professor = _first('professor_name');
    final room = _first('room_id');
    final hours = subject['credit_hours'] as int?;
    // نسبة الحضور من سجل الطالب الشخصي، ولا تُحسب الأعذار
    final counted = records.where((r) => r.name != 'excused').toList();
    final attended = counted.where((r) => r.name != 'absent').length;
    final examDate = exam == null
        ? null
        : formatDay(DateTime.parse(exam!['exam_datetime'] as String).toLocal());
    final details = [if (hours != null) '$hours ساعات معتمدة', ?room].join(' • ');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      code == null ? '${subject['name']}' : '${subject['name']} - $code',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (code != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        code,
                        style: TextStyle(color: theme.colorScheme.primary, fontSize: 12),
                      ),
                    ),
                  ?menu,
                ],
              ),
              if (professor != null) Text(professor),
              if (details.isNotEmpty) Text(details),
              if (examDate != null) Text('الاختبار القادم: $examDate'),
              if (counted.isNotEmpty)
                Text(
                  'نسبة الحضور: ${(attended * 100 / counted.length).round()}%',
                  style: TextStyle(color: theme.extension<StatusColors>()!.info),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
