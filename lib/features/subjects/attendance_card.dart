import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/attendance.dart';
import '../../data/providers.dart';
import '../../data/schedule_logic.dart';

const _labels = {
  Attendance.present: 'حاضر',
  Attendance.absent: 'غائب',
  Attendance.excused: 'غائب بعذر',
  Attendance.compensated: 'تم التعويض',
};

class AttendanceCard extends ConsumerWidget {
  const AttendanceCard({super.key, required this.userId, required this.subject});

  final String userId;
  final Map<String, dynamic> subject;

  Future<void> _add(BuildContext context, WidgetRef ref, AttendanceLog log) async {
    final revision = ref.read(revisionProvider.notifier);
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (date == null || !context.mounted) return;
    final status = await showModalBottomSheet<Attendance>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final s in Attendance.values)
              ListTile(title: Text(_labels[s]!), onTap: () => Navigator.pop(context, s)),
          ],
        ),
      ),
    );
    if (status == null) return;
    await log.set(subject['id'] as String, dateKey(date), status);
    revision.bump();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(revisionProvider);
    final log = AttendanceLog(userId);
    final id = subject['id'] as String;
    final records = log.read(id).entries.toList()..sort((a, b) => b.key.compareTo(a.key));
    final absences = log.absences(id);
    final max = subject['max_practical_absences'] as int;
    final colors = Theme.of(context).extension<StatusColors>()!;
    final (color, message) = switch (absenceLevel(absences, max)) {
      AbsenceLevel.safe => (Theme.of(context).colorScheme.primary, 'وضعك سليم'),
      AbsenceLevel.notice => (colors.info, 'بقي ${max - absences} قبل الحرمان'),
      AbsenceLevel.critical => (colors.warning, 'تحذير: الغياب القادم يوصلك للحرمان'),
      AbsenceLevel.banned => (colors.danger, 'خطر حرمان: راجع مشرف المخبر أو الشؤون فوراً'),
    };

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        title: Text('الغيابات: $absences من $max'),
        subtitle: Text(message, style: TextStyle(color: color)),
        children: [
          for (final r in records)
            ListTile(
              dense: true,
              title: Text('${r.key} • ${_labels[r.value]}'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'حذف',
                onPressed: () async {
                  final revision = ref.read(revisionProvider.notifier);
                  await log.set(id, r.key, null);
                  revision.bump();
                },
              ),
            ),
          TextButton.icon(
            onPressed: () => _add(context, ref, log),
            icon: const Icon(Icons.add),
            label: const Text('تسجيل جلسة'),
          ),
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'هذا السجل للمتابعة الشخصية فقط ولا يغني عن سجل التفقد الرسمي في الكلية.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
