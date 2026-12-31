-- بيانات تجريبية لقسم وسنة المالك. احذفها لاحقاً بحذف المواد التي اسمها ينتهي بـ (تجريبي)
do $$
declare
  d smallint; y smallint;
  s1 uuid := gen_random_uuid(); s2 uuid := gen_random_uuid(); s3 uuid := gen_random_uuid();
  g1 uuid := gen_random_uuid(); g2 uuid := gen_random_uuid();
  day smallint;
  pdf text := 'https://github.com/mozilla/pdf.js/raw/master/web/compressed.tracemonkey-pldi-09.pdf';
begin
  select coalesce(department_id, 1), coalesce(year_number, 1) into d, y
    from public.profiles where role = 'owner';
  if exists (select 1 from public.subjects where name like '%(تجريبي)') then
    raise exception 'البيانات التجريبية موجودة مسبقاً';
  end if;

  insert into public.subjects (id, department_id, year_number, semester, name) values
    (s1, d, y, 1, 'كيمياء عامة (تجريبي)'),
    (s2, d, y, 1, 'رياضيات (تجريبي)'),
    (s3, d, y, 1, 'أحياء دقيقة (تجريبي)');
  insert into public.subject_groups (id, subject_id, name) values (g1, s1, 'الفئة 1'), (g2, s1, 'الفئة 2');

  for day in 0..4 loop
    insert into public.schedule_entries
      (subject_id, day_of_week, start_time, end_time, session_type, professor_name, room_id, target_group_ids)
    values
      (s2, day, '08:00', '10:00', 'theory', 'د. أحمد', 'A1', null),
      (s1, day, '10:00', '12:00', 'practical', 'د. سارة', 'مخبر 2', array[g1]),
      (s1, day, '12:00', '14:00', 'practical', 'د. سارة', 'مخبر 2', array[g2]),
      (s3, day, '14:00', '16:00', 'theory', 'د. خالد', 'B3', null);
  end loop;

  insert into public.exams (subject_id, exam_type, exam_datetime, duration_minutes, room_id)
  values (s2, 'midterm', now() + interval '6 days', 90, 'A1');

  insert into public.files (subject_id, section, title, file_url, size_mb, target_group_ids) values
    (s1, 'theory', 'المحاضرة الأولى', pdf, 0.97, null),
    (s1, 'practical', 'دليل المخبر للفئة 1', pdf, 0.97, array[g1]),
    (s1, 'practical', 'دليل المخبر للفئة 2', pdf, 0.97, array[g2]),
    (s1, 'exams', 'دورة سابقة', pdf, 0.97, null);
end $$;
