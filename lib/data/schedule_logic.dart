// منطق الجدول والحضور، بلا اعتماد على Flutter كي يُختبر وحده

typedef Item = Map<String, dynamic>;

/// العام للجميع، والموجَّه لفئة يظهر لأصحابها. من لم يختر فئته يرى الكل
bool visibleFor(Item row, Map<String, String> myGroups) {
  final targets = row['target_group_ids'] as List?;
  final mine = myGroups[row['subject_id']];
  return targets == null || mine == null || targets.contains(mine);
}

/// الأحد 0 ... الخميس 4
int dayIndex(DateTime date) => date.weekday % 7;

DateTime timeOn(DateTime date, String time) {
  final parts = time.split(':');
  return DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
}

List<Item> entriesOn(List<Item> entries, DateTime date) =>
    entries.where((e) => e['day_of_week'] == dayIndex(date)).toList()
      ..sort((a, b) => (a['start_time'] as String).compareTo(b['start_time'] as String));

/// أيام الأحد حتى الجمعة من الأسبوع الحالي، ويوم السبت يُعرض الأسبوع القادم
List<DateTime> studyWeek(DateTime now) {
  final toSunday = dayIndex(now) == 6 ? 1 : -dayIndex(now);
  return [for (var i = 0; i < 6; i++) DateTime(now.year, now.month, now.day + toSunday + i)];
}

enum LectureStatus { done, ongoing, upcoming }

LectureStatus lectureStatus(Item entry, DateTime date, DateTime now) {
  if (!timeOn(date, entry['end_time'] as String).isAfter(now)) return LectureStatus.done;
  return timeOn(date, entry['start_time'] as String).isAfter(now)
      ? LectureStatus.upcoming
      : LectureStatus.ongoing;
}

class Lecture {
  const Lecture(this.entry, this.start, this.end, this.ongoing);

  final Item entry;
  final DateTime start;
  final DateTime end;
  final bool ongoing;
}

/// المحاضرة الجارية، وإلا أقرب قادمة خلال أسبوع
Lecture? currentOrNext(List<Item> entries, DateTime now) {
  for (var offset = 0; offset <= 7; offset++) {
    final date = DateTime(now.year, now.month, now.day + offset);
    for (final entry in entriesOn(entries, date)) {
      final end = timeOn(date, entry['end_time'] as String);
      if (!end.isAfter(now)) continue;
      final start = timeOn(date, entry['start_time'] as String);
      return Lecture(entry, start, end, !start.isAfter(now));
    }
  }
  return null;
}

Item? nextExam(List<Item> exams, DateTime now) {
  DateTime at(Item e) => DateTime.parse(e['exam_datetime'] as String);
  final upcoming = exams.where((e) => at(e).isAfter(now)).toList()
    ..sort((a, b) => at(a).compareTo(at(b)));
  return upcoming.firstOrNull;
}

enum Attendance { present, absent, excused, compensated }

enum AbsenceLevel { safe, notice, critical, banned }

/// الافتراضي 3: صفر سليم، 1 تنبيه، 2 حرج، 3 فأكثر حرمان
AbsenceLevel absenceLevel(int absences, int max) {
  if (absences >= max) return AbsenceLevel.banned;
  if (absences == 0) return AbsenceLevel.safe;
  return absences == max - 1 ? AbsenceLevel.critical : AbsenceLevel.notice;
}

String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
