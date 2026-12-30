-- تطبيق الكلية الجامعي: المرحلة 1 (قاعدة البيانات والأمان)
-- يُنفَّذ مرة واحدة على مشروع Supabase جديد من SQL Editor.
begin;

create schema if not exists private;

-- ============ الجداول ============

create table public.app_config (
  id smallint primary key default 1 check (id = 1),
  latest_apk_version text not null default '1.0.0',
  telegram_update_url text check (telegram_update_url like 'https://t.me/%'),
  annual_upgrade_open boolean not null default false,
  annual_upgrade_opened_at timestamptz,
  updated_at timestamptz not null default now()
);

create table public.departments (
  id smallint primary key,
  name text not null unique
);

create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  university_id text not null unique,
  full_name text not null default '',
  phone text check (length(phone) <= 20),
  role text not null default 'student' check (role in
    ('owner','admin','initiatives_admin','activities_admin','supervisor','student')),
  department_id smallint references public.departments(id),
  year_number smallint check (year_number between 1 and 5),
  specialization_id smallint,
  is_locked boolean not null default true,
  is_approved boolean not null default false, -- معلّق حتى يوافق عليه المشرف
  attendance_backup_json jsonb check (pg_column_size(attendance_backup_json) <= 65536),
  last_promoted_at timestamptz,
  updated_at timestamptz not null default now(),
  check (specialization_id is null or year_number >= 4),
  check (role = 'student' or is_approved),
  check (role <> 'admin' or department_id is not null),
  check (role <> 'supervisor' or (department_id is not null and year_number is not null))
);

-- حدود الأدوار: مالك واحد، إداري لكل قسم، إداري مبادرات، إداري أنشطة، مشرف لكل (قسم، سنة)
create unique index one_owner on public.profiles (role) where role = 'owner';
create unique index one_admin_per_dept on public.profiles (department_id) where role = 'admin';
create unique index one_initiatives_admin on public.profiles (role) where role = 'initiatives_admin';
create unique index one_activities_admin on public.profiles (role) where role = 'activities_admin';
create unique index one_supervisor_per_year on public.profiles (department_id, year_number)
  where role = 'supervisor';

create table public.subjects (
  id uuid primary key default gen_random_uuid(),
  department_id smallint not null references public.departments(id),
  year_number smallint not null check (year_number between 1 and 5),
  semester smallint not null check (semester in (1, 2)),
  name text not null,
  max_practical_absences smallint not null default 3 check (max_practical_absences > 0),
  updated_at timestamptz not null default now()
);

create table public.subject_groups (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  name text not null,
  updated_at timestamptz not null default now(),
  unique (subject_id, name),
  unique (id, subject_id)
);

create table public.student_subject_groups (
  user_id uuid not null references public.profiles(user_id) on delete cascade,
  subject_id uuid not null references public.subjects(id) on delete cascade,
  group_id uuid not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, subject_id),
  -- يمنع اختيار فئة تابعة لمادة أخرى
  foreign key (group_id, subject_id)
    references public.subject_groups(id, subject_id) on delete cascade
);

create table public.files (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  section text not null check (section in ('theory','practical','exams')),
  title text not null,
  file_url text not null check (file_url like 'https://github.com/%'),
  size_mb numeric(8,2) not null check (size_mb >= 0),
  target_group_ids uuid[] check (cardinality(target_group_ids) > 0),
  uploaded_by uuid references public.profiles(user_id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.schedule_entries (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  day_of_week smallint not null check (day_of_week between 0 and 4),
  start_time time not null,
  end_time time not null,
  session_type text not null check (session_type in ('theory','practical')),
  target_group_ids uuid[] check (cardinality(target_group_ids) > 0),
  professor_name text,
  room_id text,
  updated_at timestamptz not null default now(),
  check (end_time > start_time)
);

create table public.exams (
  id uuid primary key default gen_random_uuid(),
  subject_id uuid not null references public.subjects(id) on delete cascade,
  exam_type text not null check (exam_type in ('practical','midterm','final')),
  exam_datetime timestamptz not null,
  duration_minutes smallint check (duration_minutes > 0),
  room_id text,
  location_text text,
  target_group_ids uuid[] check (cardinality(target_group_ids) > 0),
  notes text,
  updated_at timestamptz not null default now()
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text,
  category text not null check (category in ('lecture','workshop','initiative','activity')),
  organizer_name text,
  poster_url text check (poster_url like 'https://github.com/%'),
  event_datetime timestamptz not null,
  location_text text,
  room_id text,
  action_url text check (action_url like 'https://%'),
  department_id smallint references public.departments(id),
  year_number smallint check (year_number between 1 and 5),
  is_pinned boolean not null default false,
  created_by uuid references public.profiles(user_id) on delete set null,
  updated_at timestamptz not null default now()
);

-- سجل المحذوفات: بدونه لا يعرف Delta Sync أن صفاً حُذف
create table public.sync_deletions (
  id bigint generated always as identity primary key,
  table_name text not null,
  record_id text not null,
  user_id uuid, -- يُملأ للصفوف الخاصة بطالب فقط
  deleted_at timestamptz not null default now()
);

-- ============ الفهارس ============

create index on public.profiles (department_id, year_number);
create index on public.profiles (updated_at);
create index on public.subjects (department_id, year_number);
create index on public.subjects (updated_at);
create index on public.subject_groups (subject_id);
create index on public.subject_groups (updated_at);
create index on public.student_subject_groups (subject_id);
create index on public.student_subject_groups (updated_at);
create index on public.files (subject_id);
create index on public.files (updated_at);
create index on public.schedule_entries (subject_id);
create index on public.schedule_entries (updated_at);
create index on public.exams (subject_id);
create index on public.exams (updated_at);
create index on public.events (department_id, year_number);
create index on public.events (updated_at);
create index on public.sync_deletions (deleted_at);

-- ============ دوال قراءة الـ JWT ============

create function private.claim(key text) returns text
language sql stable set search_path = '' as
$$ select auth.jwt() -> 'app_metadata' ->> key $$;

create function private.my_role() returns text
language sql stable set search_path = '' as
$$ select coalesce(private.claim('role'), '') $$;

create function private.my_dept() returns smallint
language sql stable set search_path = '' as
$$ select private.claim('department_id')::smallint $$;

create function private.my_year() returns smallint
language sql stable set search_path = '' as
$$ select private.claim('year_number')::smallint $$;

-- المواد التي يحق للمستخدم إدارة محتواها
create function private.managed_subject_ids() returns setof uuid
language sql stable security definer set search_path = '' as
$$
  select id from public.subjects
  where private.my_role() = 'owner'
     or (private.my_role() = 'admin' and department_id = private.my_dept())
     or (private.my_role() = 'supervisor' and department_id = private.my_dept()
         and year_number = private.my_year())
$$;

-- ============ الـ Triggers ============

create function private.touch_updated_at() returns trigger
language plpgsql set search_path = '' as
$$ begin new.updated_at := now(); return new; end $$;

create function private.log_deletion() returns trigger
language plpgsql security definer set search_path = '' as
$$
declare
  r jsonb := to_jsonb(old);
begin
  insert into public.sync_deletions (table_name, record_id, user_id)
  values (
    tg_table_name,
    coalesce(r ->> 'id', r ->> 'subject_id'),
    case when tg_table_name = 'student_subject_groups' then (r ->> 'user_id')::uuid end
  );
  return old;
end $$;

do $$
declare t text;
begin
  foreach t in array array['app_config','profiles','subjects','subject_groups',
    'student_subject_groups','files','schedule_entries','exams','events'] loop
    execute format('create trigger touch before update on public.%I
      for each row execute function private.touch_updated_at()', t);
  end loop;
  foreach t in array array['subjects','subject_groups','student_subject_groups',
    'files','schedule_entries','exams','events'] loop
    execute format('create trigger log_delete after delete on public.%I
      for each row execute function private.log_deletion()', t);
  end loop;
end $$;

-- إنشاء الملف الشخصي عند التسجيل. الدور دائماً student، والرقم الجامعي من البريد لا من العميل
create function private.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as
$$
begin
  if new.email is null or new.email not like '%@uni.local' then
    raise exception 'التسجيل بالرقم الجامعي فقط';
  end if;
  insert into public.profiles (user_id, university_id, full_name, phone, department_id, year_number)
  values (
    new.id,
    split_part(new.email, '@', 1),
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    new.raw_user_meta_data ->> 'phone',
    (new.raw_user_meta_data ->> 'department_id')::smallint,
    (new.raw_user_meta_data ->> 'year_number')::smallint
  );
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function private.handle_new_user();

-- الـ Claims تُؤخذ دائماً من profiles، حتى لو أعادت خدمة Auth كتابة app_metadata
create function private.apply_claims() returns trigger
language plpgsql security definer set search_path = '' as
$$
declare p public.profiles;
begin
  select * into p from public.profiles where user_id = new.id;
  if found then
    new.raw_app_meta_data := coalesce(new.raw_app_meta_data, '{}'::jsonb) || jsonb_build_object(
      'role', case when p.is_approved then p.role else 'pending' end,
      'department_id', case when p.is_approved then p.department_id end,
      'year_number', case when p.is_approved then p.year_number end);
  end if;
  return new;
end $$;

create trigger apply_claims before update of raw_app_meta_data on auth.users
  for each row execute function private.apply_claims();

create function private.sync_claims() returns trigger
language plpgsql security definer set search_path = '' as
$$
begin
  update auth.users set raw_app_meta_data = raw_app_meta_data where id = new.user_id;
  return new;
end $$;

create trigger sync_claims after insert or update of role, department_id, year_number, is_approved
  on public.profiles for each row execute function private.sync_claims();

-- حماية الحقول الحساسة. SECURITY INVOKER عمداً: current_user يميّز طلب العميل
-- عن SQL Editor ودوال SECURITY DEFINER
create function private.guard_profile() returns trigger
language plpgsql set search_path = '' as
$$
declare
  free text[] := array['phone','attendance_backup_json','updated_at'];
begin
  if current_user not in ('authenticated','anon') then return new; end if;

  if new.user_id <> old.user_id or new.university_id <> old.university_id then
    raise exception 'لا يمكن تغيير هوية الحساب';
  end if;

  if private.my_role() = 'owner' then return new; end if;

  if old.user_id = auth.uid() then
    if not old.is_locked then
      free := free || array['department_id','year_number','specialization_id','is_locked'];
      new.is_locked := true;
    end if;
    if (to_jsonb(new) - free) <> (to_jsonb(old) - free) then
      raise exception 'هذه الحقول مقفلة';
    end if;
    return new;
  end if;

  if private.my_role() = 'admin'
     and old.department_id = private.my_dept()
     and old.role in ('student','supervisor')
     and new.role in ('student','supervisor')
     and (to_jsonb(new) - array['role','updated_at']) = (to_jsonb(old) - array['role','updated_at'])
  then return new; end if;

  raise exception 'لا تملك صلاحية هذا التعديل';
end $$;

create trigger guard before update on public.profiles
  for each row execute function private.guard_profile();

-- من يُمنح دوراً إدارياً يصبح معتمداً (اسمه يضمن تنفيذه بعد guard)
create function private.auto_approve() returns trigger
language plpgsql set search_path = '' as
$$ begin if new.role <> 'student' then new.is_approved := true; end if; return new; end $$;

create trigger zz_auto_approve before update on public.profiles
  for each row execute function private.auto_approve();

-- هل يحق للمستخدم قبول هذا الحساب المعلّق أو رفضه؟
create function private.can_review(dept smallint, yr smallint) returns boolean
language sql stable set search_path = '' as
$$
  select private.my_role() = 'owner'
    or (private.my_role() = 'admin' and dept = private.my_dept())
    or (private.my_role() = 'supervisor' and dept = private.my_dept() and yr = private.my_year())
$$;

create function public.approve_student(target uuid) returns void
language plpgsql security definer set search_path = '' as
$$
begin
  update public.profiles set is_approved = true
   where user_id = target and not is_approved
     and private.can_review(department_id, year_number);
  if not found then raise exception 'لا يمكن قبول هذا الحساب'; end if;
end $$;

-- الرفض يحذف الحساب كي يتمكن صاحب الرقم الحقيقي من التسجيل
create function public.reject_student(target uuid) returns void
language plpgsql security definer set search_path = '' as
$$
begin
  delete from auth.users u using public.profiles p
   where u.id = target and p.user_id = u.id and not p.is_approved
     and private.can_review(p.department_id, p.year_number);
  if not found then raise exception 'لا يمكن رفض هذا الحساب'; end if;
end $$;

-- فئات الملفات والجدول والامتحانات يجب أن تتبع المادة نفسها
create function private.check_target_groups() returns trigger
language plpgsql set search_path = '' as
$$
begin
  if exists (
    select 1 from unnest(new.target_group_ids) g
    where not exists (select 1 from public.subject_groups sg
                      where sg.id = g and sg.subject_id = new.subject_id)
  ) then
    raise exception 'إحدى الفئات لا تتبع هذه المادة';
  end if;
  return new;
end $$;

-- لا تُحذف فئة ما زالت مستهدفة (الفحص مؤجل كي يعمل حذف المادة بالتتابع)
create function private.check_group_unused() returns trigger
language plpgsql security definer set search_path = '' as
$$
begin
  if exists (select 1 from public.files where old.id = any(target_group_ids))
     or exists (select 1 from public.schedule_entries where old.id = any(target_group_ids))
     or exists (select 1 from public.exams where old.id = any(target_group_ids)) then
    raise exception 'الفئة مستخدمة في ملفات أو مواعيد، عدّلها أولاً';
  end if;
  return null;
end $$;

create constraint trigger group_unused after delete on public.subject_groups
  deferrable initially deferred for each row execute function private.check_group_unused();

do $$
declare t text;
begin
  foreach t in array array['files','schedule_entries','exams'] loop
    execute format('create trigger check_groups before insert or update on public.%I
      for each row execute function private.check_target_groups()', t);
  end loop;
end $$;

-- صاحب السجل يحدده السيرفر
create function private.set_author() returns trigger
language plpgsql set search_path = '' as
$$
declare col text := tg_argv[0];
begin
  if current_user <> 'authenticated' then return new; end if;
  return jsonb_populate_record(new, jsonb_build_object(col,
    case when tg_op = 'INSERT' then to_jsonb(auth.uid()) else to_jsonb(old) -> col end));
end $$;

create trigger author before insert or update on public.files
  for each row execute function private.set_author('uploaded_by');
create trigger author before insert or update on public.events
  for each row execute function private.set_author('created_by');

-- تثبيت الفعاليات للمالك فقط
create function private.guard_pin() returns trigger
language plpgsql set search_path = '' as
$$
begin
  if current_user = 'authenticated' and private.my_role() <> 'owner'
     and new.is_pinned is distinct from (case when tg_op = 'UPDATE' then old.is_pinned else false end)
  then raise exception 'تثبيت الفعاليات للمالك فقط';
  end if;
  return new;
end $$;

create trigger guard_pin before insert or update on public.events
  for each row execute function private.guard_pin();

-- وقت فتح نافذة الترفيع
create function private.stamp_upgrade() returns trigger
language plpgsql set search_path = '' as
$$
begin
  if new.annual_upgrade_open and not old.annual_upgrade_open then
    new.annual_upgrade_opened_at := now();
  end if;
  return new;
end $$;

create trigger stamp_upgrade before update on public.app_config
  for each row execute function private.stamp_upgrade();

-- ترفيع الطالب لنفسه: سنة واحدة لكل نافذة
create function public.promote_me(new_specialization smallint default null) returns smallint
language plpgsql security definer set search_path = '' as
$$
declare
  opened timestamptz;
  new_year smallint;
begin
  select annual_upgrade_opened_at into opened from public.app_config where annual_upgrade_open;
  if opened is null then raise exception 'نافذة الترفيع مغلقة'; end if;

  update public.profiles
     set year_number = year_number + 1,
         specialization_id = case when year_number + 1 >= 4
           then coalesce(new_specialization, specialization_id) end,
         last_promoted_at = now()
   where user_id = auth.uid() and role = 'student' and is_approved and year_number < 5
     and (last_promoted_at is null or last_promoted_at < opened)
  returning year_number into new_year;

  if new_year is null then raise exception 'لا يمكن ترفيع هذا الحساب'; end if;
  return new_year;
end $$;

-- ============ الصلاحيات (Grants) ============

revoke all on all tables in schema public from anon, authenticated;
revoke all on all sequences in schema public from anon, authenticated;
revoke all on all functions in schema private from public, anon, authenticated;
revoke all on function public.promote_me(smallint), public.approve_student(uuid),
  public.reject_student(uuid) from public, anon;

grant usage on schema private to authenticated;
grant execute on function private.claim(text), private.my_role(), private.my_dept(),
  private.my_year(), private.managed_subject_ids() to authenticated;
grant execute on function private.can_review(smallint, smallint) to authenticated;
grant execute on function public.promote_me(smallint), public.approve_student(uuid),
  public.reject_student(uuid) to authenticated;

grant select on public.app_config, public.departments to anon;
grant select on all tables in schema public to authenticated;
grant insert, update, delete on public.departments, public.subjects, public.subject_groups,
  public.student_subject_groups, public.files, public.schedule_entries, public.exams,
  public.events to authenticated;
grant update on public.app_config, public.profiles to authenticated;

-- ============ سياسات RLS ============

do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
  end loop;
end $$;

-- app_config و departments
create policy read on public.app_config for select using (true);
create policy owner_update on public.app_config for update to authenticated
  using ((select private.my_role()) = 'owner') with check ((select private.my_role()) = 'owner');

create policy read on public.departments for select using (true);
create policy owner_write on public.departments for all to authenticated
  using ((select private.my_role()) = 'owner') with check ((select private.my_role()) = 'owner');

-- profiles (الإدراج عبر trigger فقط، والحقول يحميها guard_profile)
create policy read on public.profiles for select to authenticated using (
  user_id = (select auth.uid())
  or (select private.my_role()) = 'owner'
  or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept()))
);
create policy edit on public.profiles for update to authenticated using (
  user_id = (select auth.uid())
  or (select private.my_role()) = 'owner'
  or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept()))
);

create policy read_pending on public.profiles for select to authenticated
  using (not is_approved and private.can_review(department_id, year_number));

-- المعلّق لا يرى أي محتوى (سياسة مقيِّدة تُضاف فوق كل السياسات)
do $$
declare t text;
begin
  foreach t in array array['subjects','subject_groups','student_subject_groups','files',
    'schedule_entries','exams','events','sync_deletions'] loop
    execute format('create policy approved_only on public.%I as restrictive to authenticated
      using ((select private.my_role()) <> ''pending'')', t);
  end loop;
end $$;

-- subjects
create policy read on public.subjects for select to authenticated using (
  (select private.my_role()) = 'owner'
  or (department_id = (select private.my_dept())
      and ((select private.my_role()) = 'admin' or year_number = (select private.my_year())))
);
create policy manage on public.subjects for all to authenticated
  using ((select private.my_role()) = 'owner'
         or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept())))
  with check ((select private.my_role()) = 'owner'
         or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept())));

-- محتوى المواد: يقرأه من يرى المادة، ويديره من يدير المادة
do $$
declare t text;
begin
  foreach t in array array['subject_groups','files','schedule_entries','exams'] loop
    execute format('create policy read on public.%I for select to authenticated
      using (subject_id in (select id from public.subjects))', t);
    execute format('create policy manage on public.%I for all to authenticated
      using (subject_id in (select private.managed_subject_ids()))
      with check (subject_id in (select private.managed_subject_ids()))', t);
  end loop;
end $$;

-- اختيار الفئة: كل مستخدم لنفسه
create policy own on public.student_subject_groups for all to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()) and subject_id in (select id from public.subjects));

-- events
create policy read on public.events for select to authenticated using (
  (select private.my_role()) = 'owner'
  or ((department_id is null or department_id = (select private.my_dept()))
      and (year_number is null or year_number = (select private.my_year())
           or (select private.my_role()) = 'admin'))
  or ((select private.my_role()) = 'initiatives_admin' and category = 'initiative')
  or ((select private.my_role()) = 'activities_admin' and category = 'activity')
);
create policy manage on public.events for all to authenticated
  using (
    (select private.my_role()) = 'owner'
    or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept()))
    or ((select private.my_role()) = 'initiatives_admin' and category = 'initiative')
    or ((select private.my_role()) = 'activities_admin' and category = 'activity')
  )
  with check (
    (select private.my_role()) = 'owner'
    or ((select private.my_role()) = 'admin' and department_id = (select private.my_dept()))
    or ((select private.my_role()) = 'initiatives_admin' and category = 'initiative')
    or ((select private.my_role()) = 'activities_admin' and category = 'activity')
  );

create policy read on public.sync_deletions for select to authenticated
  using (user_id is null or user_id = (select auth.uid()));

-- ============ بيانات أولية ============

insert into public.app_config (id) values (1);
insert into public.departments (id, name) values (1, 'الحيوية'), (2, 'البيئة'), (3, 'الأغذية');

commit;
