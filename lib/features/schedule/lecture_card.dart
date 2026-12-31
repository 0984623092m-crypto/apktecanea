import 'package:flutter/material.dart';

import '../../core/theme.dart';

const dayNames = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];

const _months = [
  'كانون الثاني',
  'شباط',
  'آذار',
  'نيسان',
  'أيار',
  'حزيران',
  'تموز',
  'آب',
  'أيلول',
  'تشرين الأول',
  'تشرين الثاني',
  'كانون الأول',
];

String formatDay(DateTime d) => '${dayNames[d.weekday % 7]}، ${d.day} ${_months[d.month - 1]}';

/// "13:00:00" تصبح "1:00 م"
String formatTime(String time) {
  final parts = time.split(':');
  final hour = int.parse(parts[0]);
  final twelve = hour % 12 == 0 ? 12 : hour % 12;
  return '$twelve:${parts[1]} ${hour < 12 ? 'ص' : 'م'}';
}

class LectureCard extends StatelessWidget {
  const LectureCard({
    super.key,
    required this.entry,
    required this.subjectName,
    this.code,
    this.highlight,
    this.onTap,
  });

  final Map<String, dynamic> entry;
  final String subjectName;
  final String? code;
  final String? highlight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? Colors.white : navy;

    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: gold),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );

    Widget chip(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: TextStyle(color: theme.colorScheme.primary, fontSize: 12)),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF141D2E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlight != null ? gold : theme.colorScheme.outlineVariant,
          width: highlight != null ? 1.4 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.07),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      subjectName,
                      style: TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (code != null) chip(code!),
                  ],
                ),
                if (entry['professor_name'] != null) Text('المحاضر: ${entry['professor_name']}'),
                line(
                  Icons.access_time,
                  '${formatTime(entry['start_time'] as String)} – '
                  '${formatTime(entry['end_time'] as String)}',
                ),
                line(
                  Icons.location_on_outlined,
                  '${entry['room_id'] ?? 'غير محدد'} • '
                  '${entry['session_type'] == 'practical' ? 'عملي' : 'نظري'}',
                ),
                if (highlight != null) ...[const SizedBox(height: 12), chip(highlight!)],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
