import 'package:hive_ce/hive.dart';

import 'local_store.dart';
import 'schedule_logic.dart';

/// سجل محلي بالكامل: تاريخ الجلسة ثم الحالة
class AttendanceLog {
  AttendanceLog(this.userId);

  final String userId;

  Box get _box => Hive.box(HiveStore.attendanceBox);
  String _key(String subjectId) => '$userId:$subjectId';

  Map<String, Attendance> read(String subjectId) {
    final raw = _box.get(_key(subjectId)) as Map? ?? const {};
    return {
      for (final e in raw.entries) e.key as String: Attendance.values.byName(e.value as String),
    };
  }

  int absences(String subjectId) =>
      read(subjectId).values.where((s) => s == Attendance.absent).length;

  Future<void> set(String subjectId, String session, Attendance? status) {
    final records = {for (final e in read(subjectId).entries) e.key: e.value.name};
    if (status == null) {
      records.remove(session);
    } else {
      records[session] = status.name;
    }
    return _box.put(_key(subjectId), records);
  }
}
