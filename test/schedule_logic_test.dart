import 'package:college_app/data/schedule_logic.dart';
import 'package:flutter_test/flutter_test.dart';

Item entry(int day, String start, String end) => {
  'day_of_week': day,
  'start_time': start,
  'end_time': end,
};

void main() {
  // الخميس 31 كانون الأول 2026
  final thursday = DateTime(2026, 12, 31, 9);
  final entries = [entry(4, '10:00:00', '12:00:00'), entry(0, '08:00:00', '10:00:00')];

  test('next lecture today, then ongoing, then next week', () {
    expect(currentOrNext(entries, thursday)!.ongoing, false);
    expect(currentOrNext(entries, DateTime(2026, 12, 31, 11))!.ongoing, true);
    expect(currentOrNext(entries, DateTime(2026, 12, 31, 13))!.start, DateTime(2027, 1, 3, 8));
    expect(currentOrNext(<Item>[], thursday), null);
  });

  test('study week and lecture status', () {
    expect(studyWeek(thursday).first, DateTime(2026, 12, 27));
    expect(studyWeek(thursday).last, DateTime(2027, 1, 1));
    expect(studyWeek(DateTime(2027, 1, 2)).first, DateTime(2027, 1, 3));
    final e = entries.first;
    expect(lectureStatus(e, thursday, thursday), LectureStatus.upcoming);
    expect(lectureStatus(e, thursday, DateTime(2026, 12, 31, 11)), LectureStatus.ongoing);
    expect(lectureStatus(e, thursday, DateTime(2026, 12, 31, 12)), LectureStatus.done);
  });

  test('group filtering', () {
    final row = <String, dynamic>{
      'subject_id': 's',
      'target_group_ids': ['g1'],
    };
    expect(visibleFor(row, {'s': 'g1'}), true);
    expect(visibleFor(row, {'s': 'g2'}), false);
    expect(visibleFor(row, {}), true);
  });

  test('absence levels', () {
    expect(absenceLevel(0, 3), AbsenceLevel.safe);
    expect(absenceLevel(1, 3), AbsenceLevel.notice);
    expect(absenceLevel(2, 3), AbsenceLevel.critical);
    expect(absenceLevel(3, 3), AbsenceLevel.banned);
  });
}
