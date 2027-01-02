import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/schedule_logic.dart';
import 'lecture_card.dart';

/// بطاقة محاضرة في تبويب الجدول
class ScheduleCard extends StatelessWidget {
  const ScheduleCard({
    super.key,
    required this.entry,
    required this.subjectName,
    required this.status,
    this.code,
    this.onTap,
  });

  final Item entry;
  final String subjectName;
  final String? code;
  final LectureStatus status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final (label, icon, tint) = switch (status) {
      LectureStatus.done => (
        'منتهية',
        Icons.check_circle,
        dark ? const Color(0xFF86EFAC) : const Color(0xFF2E7D32),
      ),
      LectureStatus.ongoing => ('جارية الآن', Icons.play_circle, theme.colorScheme.primary),
      LectureStatus.upcoming => ('قادمة', Icons.schedule, theme.extension<StatusColors>()!.info),
    };

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 19, color: gold),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );

    final professor = entry['professor_name'];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shadowColor: navy.withValues(alpha: 0.25),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                code == null ? subjectName : '$subjectName - $code',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              line(
                Icons.access_time,
                '${formatTime(entry['start_time'] as String)} - '
                '${formatTime(entry['end_time'] as String)}',
              ),
              line(
                Icons.location_on_outlined,
                '${entry['room_id'] ?? 'غير محدد'} • '
                '${entry['session_type'] == 'practical' ? 'عملي' : 'نظري'}',
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(professor == null ? '' : 'المحاضر: $professor')),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: tint.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 16, color: tint),
                        const SizedBox(width: 5),
                        Text(label, style: TextStyle(color: tint, fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
