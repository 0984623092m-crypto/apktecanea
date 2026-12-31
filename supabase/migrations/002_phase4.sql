-- يُنفَّذ مرة واحدة فوق schema.sql
begin;

-- إدارة المواد (إضافة وتعديل وحذف) للمالك وحده
drop policy manage on public.subjects;
create policy manage on public.subjects for all to authenticated
  using ((select private.my_role()) = 'owner')
  with check ((select private.my_role()) = 'owner');

alter table public.subjects
  add constraint subject_name_length check (length(btrim(name)) between 1 and 80);

-- لإشعار القبول: true قُبل، false معلّق، null غير موجود (رُفض).
-- لا تكشف شيئاً آخر، ومعرّف المستخدم عشوائي لا يمكن تخمينه
create function public.approval_status(target uuid) returns boolean
language sql stable security definer set search_path = '' as
$$ select is_approved from public.profiles where user_id = target $$;

revoke all on function public.approval_status(uuid) from public;
grant execute on function public.approval_status(uuid) to anon, authenticated;

commit;
