import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/file_store.dart';
import '../schedule/lecture_card.dart';

const _labels = {
  'lecture': 'محاضرة',
  'workshop': 'ورشة',
  'initiative': 'مبادرة',
  'activity': 'نشاط',
};

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.onRegister});

  final Map<String, dynamic> event;
  final VoidCallback? onRegister;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final at = DateTime.parse(event['event_datetime'] as String).toLocal();
    final poster = event['poster_url'] as String?;
    final place = event['location_text'] ?? event['room_id'];

    Widget line(IconData icon, String text, [Color color = gold]) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onRegister,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      event['title'] as String,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: gold.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _labels[event['category']] ?? '',
                      style: TextStyle(color: theme.colorScheme.primary, fontSize: 12),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        line(
                          Icons.calendar_month,
                          '${formatDay(at)} • ${formatTime('${at.hour}:${at.minute.toString().padLeft(2, '0')}')}',
                        ),
                        if (place != null) line(Icons.location_on_outlined, place as String),
                        onRegister == null
                            ? line(Icons.check_circle, 'لا يتطلب تسجيلاً', const Color(0xFF16A34A))
                            : line(
                                Icons.check_circle,
                                'التسجيل متاح، اضغط هنا',
                                const Color(0xFF16A34A),
                              ),
                      ],
                    ),
                  ),
                  if (poster != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        downloadUrl(poster),
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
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
