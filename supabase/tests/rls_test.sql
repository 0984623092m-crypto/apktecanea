\set ON_ERROR_STOP on
\set QUIET on

create schema t;
grant usage on schema t to anon, authenticated;

-- تسجيل الدخول كمستخدم: يأخذ الـ claims من auth.users كما يفعل Supabase
create function t.login(uni text) returns void language plpgsql security definer as
$$
begin
  perform set_config('request.jwt.claims',
    (select jsonb_build_object('sub', id, 'app_metadata', raw_app_meta_data)::text
       from auth.users where email = uni || '@uni.local'), false);
end $$;

-- ينجح الاختبار إذا رُفضت العملية أو لم تؤثر على أي صف
create function t.denied(label text, q text) returns void language plpgsql as
$$
declare n bigint;
begin
  begin
    execute q;
    get diagnostics n = row_count;
    set constraints all immediate;
  exception when others then
    raise notice 'PASS %', label; return;
  end;
  if n > 0 then raise exception 'FAIL %', label; end if;
  raise notice 'PASS %', label;
end $$;

create function t.allowed(label text, q text) returns void language plpgsql as
$$
declare n bigint;
begin
  execute q;
  get diagnostics n = row_count;
  if n = 0 then raise exception 'FAIL %', label; end if;
  raise notice 'PASS %', label;
end $$;

insert into auth.users (email, raw_user_meta_data)
select u || '@uni.local',
       jsonb_build_object('department_id', d, 'year_number', y, 'full_name', u, 'role', 'owner')
from (values ('owner',1,1), ('admin1',1,1), ('sup11',1,1), ('stu11',1,1),
             ('stu12',1,2), ('stu21',2,1), ('init',1,3), ('act',2,3)) v(u,d,y);

select t.denied('signup role from client is ignored',
  $q$ update public.profiles set full_name = full_name where role <> 'student' $q$);

update public.profiles set role = case university_id
  when 'owner' then 'owner' when 'admin1' then 'admin' when 'sup11' then 'supervisor'
  when 'init' then 'initiatives_admin' when 'act' then 'activities_admin' else 'student' end;

update public.profiles set is_approved = true where university_id in ('stu11','stu21');

-- إعادة كتابة app_metadata من خدمة Auth لا تمحو الدور
update auth.users set raw_app_meta_data = '{"provider":"email"}' where email = 'sup11@uni.local';
do $$ begin
  assert (select raw_app_meta_data ->> 'role' from auth.users where email = 'sup11@uni.local') = 'supervisor';
end $$;

insert into public.subjects (id, department_id, year_number, semester, name) values
  ('00000000-0000-0000-0000-000000000011', 1, 1, 1, 'S11'),
  ('00000000-0000-0000-0000-000000000012', 1, 2, 1, 'S12'),
  ('00000000-0000-0000-0000-000000000021', 2, 1, 1, 'S21');
insert into public.subject_groups (id, subject_id, name) values
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000011', 'G1'),
  ('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-000000000012', 'G1');

-- ===== anon =====
set role anon;
select t.allowed('anon reads departments', 'select * from public.departments');
select t.denied('anon cannot read profiles', 'select * from public.profiles');
select t.denied('anon cannot read subjects', 'select * from public.subjects');
select t.denied('anon cannot promote', 'select public.promote_me()');
reset role;

-- ===== student =====
select t.login('stu11'); set role authenticated;
do $$ begin
  assert (select count(*) from public.subjects) = 1;
  assert (select count(*) from public.profiles) = 1;
end $$;
select t.denied('student cannot self-promote role', $q$ update public.profiles set role = 'owner' $q$);
select t.denied('student cannot change year', $q$ update public.profiles set year_number = 5 $q$);
select t.denied('student cannot unlock', $q$ update public.profiles set is_locked = false $q$);
select t.allowed('student updates phone', $q$ update public.profiles set phone = '0999' $q$);
select t.denied('student cannot add file', $q$ insert into public.files (subject_id, section, title, file_url, size_mb)
  values ('00000000-0000-0000-0000-000000000011','theory','x','https://github.com/a',1) $q$);
select t.denied('student cannot edit config', 'update public.app_config set annual_upgrade_open = true');
select t.denied('student cannot forge tombstone',
  $q$ insert into public.sync_deletions (table_name, record_id) values ('files','x') $q$);
select t.allowed('student picks group', $q$ insert into public.student_subject_groups (user_id, subject_id, group_id)
  values (auth.uid(),'00000000-0000-0000-0000-000000000011','00000000-0000-0000-0000-0000000000a1') $q$);
select t.denied('group of another subject', $q$ update public.student_subject_groups
  set group_id = '00000000-0000-0000-0000-0000000000a2' $q$);
select t.denied('promotion closed', 'select public.promote_me()');
reset role;

-- ===== الحسابات المعلّقة =====
insert into public.events (title, category, event_datetime) values ('global','lecture',now());
insert into auth.users (email, raw_user_meta_data)
select u || '@uni.local', jsonb_build_object('department_id', 1, 'year_number', y)
from (values ('new1',1), ('fake',1), ('new3',3)) v(u,y);
create table t.ids as select university_id u, user_id id from public.profiles;
grant select on t.ids to authenticated;

select t.login('new1'); set role authenticated;
do $$ begin
  assert (select count(*) from public.profiles) = 1;
  assert (select count(*) from public.subjects) = 0;
  assert (select count(*) from public.events) = 0;
end $$;
select t.denied('pending cannot self-approve', 'update public.profiles set is_approved = true');
select t.denied('pending cannot call approve', $q$ select public.approve_student(auth.uid()) $q$);
reset role;

select t.login('stu11'); set role authenticated;
select t.denied('student cannot reject', $q$ select public.reject_student(id) from t.ids where u = 'fake' $q$);
reset role;

select t.login('sup11'); set role authenticated;
do $$ begin assert (select count(*) from public.profiles where not is_approved) = 2; end $$;
select t.denied('supervisor cannot approve other year', $q$ select public.approve_student(id) from t.ids where u = 'new3' $q$);
select t.denied('cannot reject approved account', $q$ select public.reject_student(id) from t.ids where u = 'stu11' $q$);
select t.allowed('supervisor approves', $q$ select public.approve_student(id) from t.ids where u = 'new1' $q$);
select t.allowed('supervisor rejects', $q$ select public.reject_student(id) from t.ids where u = 'fake' $q$);
reset role;
do $$ begin assert not exists (select 1 from auth.users where email = 'fake@uni.local'); end $$;

select t.login('new1'); set role authenticated;
do $$ begin assert (select count(*) from public.subjects) = 1; end $$;
reset role;
delete from public.events where title = 'global';
delete from public.sync_deletions;

-- ===== supervisor =====
select t.login('sup11'); set role authenticated;
select t.allowed('supervisor adds file in own year', $q$ insert into public.files (subject_id, section, title, file_url, size_mb, target_group_ids)
  values ('00000000-0000-0000-0000-000000000011','theory','f','https://github.com/a',1,'{00000000-0000-0000-0000-0000000000a1}') $q$);
select t.denied('supervisor blocked in other year', $q$ insert into public.files (subject_id, section, title, file_url, size_mb)
  values ('00000000-0000-0000-0000-000000000012','theory','f','https://github.com/a',1) $q$);
select t.denied('non-github url', $q$ update public.files set file_url = 'https://evil.example/a' $q$);
select t.denied('foreign target group', $q$ update public.files set target_group_ids = '{00000000-0000-0000-0000-0000000000a2}' $q$);
select t.denied('targeted group cannot be deleted', $q$ delete from public.subject_groups $q$);
select t.denied('supervisor cannot add subject', $q$ insert into public.subjects (department_id, year_number, semester, name) values (1,1,1,'n') $q$);
select t.denied('supervisor cannot publish event', $q$ insert into public.events (title, category, event_datetime, department_id) values ('e','lecture',now(),1) $q$);
reset role;

-- ===== admin =====
select t.login('admin1'); set role authenticated;
select t.denied('admin cannot add subject', $q$ insert into public.subjects (department_id, year_number, semester, name) values (1,4,1,'n') $q$);
select t.denied('admin blocked in other dept', $q$ insert into public.subjects (department_id, year_number, semester, name) values (2,4,1,'n') $q$);
select t.allowed('admin promotes supervisor in dept', $q$ update public.profiles set role = 'supervisor' where university_id = 'stu12' $q$);
select t.denied('admin cannot grant admin', $q$ update public.profiles set role = 'admin' where university_id = 'stu11' $q$);
select t.denied('admin cannot touch other dept', $q$ update public.profiles set role = 'supervisor' where university_id = 'stu21' $q$);
select t.denied('admin cannot demote owner', $q$ update public.profiles set role = 'student' where university_id = 'owner' $q$);
select t.denied('admin cannot pin', $q$ insert into public.events (title, category, event_datetime, department_id, is_pinned) values ('e','lecture',now(),1,true) $q$);
reset role;

-- ===== initiatives / activities =====
select t.login('init'); set role authenticated;
select t.allowed('initiatives admin publishes initiative', $q$ insert into public.events (title, category, event_datetime) values ('i','initiative',now()) $q$);
select t.denied('initiatives admin blocked on activity', $q$ insert into public.events (title, category, event_datetime) values ('a','activity',now()) $q$);
select t.denied('cannot change category', $q$ update public.events set category = 'lecture' $q$);
select t.denied('initiatives admin cannot edit files', $q$ update public.files set title = 'z' $q$);
reset role;
select t.login('act'); set role authenticated;
select t.denied('activities admin cannot delete initiative', 'delete from public.events');
select t.allowed('activities admin publishes activity', $q$ insert into public.events (title, category, event_datetime) values ('a','activity',now()) $q$);
reset role;

-- ===== owner + الترفيع + المحذوفات =====
select t.login('owner'); set role authenticated;
select t.allowed('owner pins', 'update public.events set is_pinned = true');
select t.allowed('owner opens upgrade', 'update public.app_config set annual_upgrade_open = true');
reset role;
select t.login('stu21'); set role authenticated;
do $$ begin assert public.promote_me() = 2; end $$;
select t.denied('one promotion per window', 'select public.promote_me()');
reset role;
do $$ begin
  assert (select raw_app_meta_data ->> 'year_number' from auth.users where email = 'stu21@uni.local') = '2';
end $$;

delete from public.subjects where name = 'S11';
set constraints all immediate;
do $$ begin
  assert (select count(*) from public.sync_deletions where table_name = 'files') = 1;
  assert (select count(*) from public.sync_deletions where table_name = 'subjects') = 1;
end $$;
set role anon;
do $$ begin assert public.approval_status('00000000-0000-0000-0000-000000000000') is null; end $$;
reset role;
select t.login('owner'); set role authenticated;
select t.allowed('owner adds subject', $q$ insert into public.subjects (department_id, year_number, semester, name) values (2,3,1,'x') $q$);
select t.allowed('owner renames subject', $q$ update public.subjects set name = 'y' where name = 'x' $q$);
select t.denied('blank subject name', $q$ update public.subjects set name = '  ' where name = 'y' $q$);
select t.allowed('owner deletes subject', $q$ delete from public.subjects where name = 'y' $q$);
reset role;
\i :demo
do $$ begin assert (select count(*) from public.schedule_entries e join public.subjects s on s.id = e.subject_id where s.name like '%(تجريبي)') = 20; end $$;
\echo ALL TESTS PASSED
