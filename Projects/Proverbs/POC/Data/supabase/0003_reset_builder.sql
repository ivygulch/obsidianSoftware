-- Reset for the development loop (2026-12-13): empty every table the app writes, keep passage and app_user.
-- Run from the SQL editor (session_user = postgres) or from the app as an admin: select public.reset_builder();
-- truncate fires no row triggers, so the logs are not refilled with "removed" notes; they are emptied too.
create or replace function public.reset_builder() returns void
language plpgsql security definer set search_path = public as $$
begin
  if session_user <> 'postgres' and coalesce(public.app_role(), '') <> 'admin' then
    raise exception 'reset_builder requires admin';
  end if;
  truncate table
    public.passage_keyword_ref,
    public.passage_keyword_ref_change_log,
    public.keyword,
    public.keyword_change_log,
    public.comment;
end $$;

revoke execute on function public.reset_builder() from public, anon;
grant execute on function public.reset_builder() to authenticated;

-- Fix: app_role() is null for a caller with no app_user row, and "null not in (...)" does not raise.
create or replace function public.merge_keyword(from_id uuid, into_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare from_word text; into_word text;
begin
  if coalesce(public.app_role(), '') not in ('editor', 'admin') then
    raise exception 'merge_keyword requires editor or admin';
  end if;
  if from_id = into_id then raise exception 'cannot merge a keyword into itself'; end if;
  select keyword into from_word from keyword where id = from_id;
  select keyword into into_word from keyword where id = into_id;
  if from_word is null or into_word is null then raise exception 'keyword not found'; end if;

  delete from passage_keyword_ref r
   where r.keyword_id = from_id
     and exists (select 1 from passage_keyword_ref s
                  where s.keyword_id = into_id and s.passage_id = r.passage_id and s.user_id = r.user_id);
  update passage_keyword_ref set keyword_id = into_id where keyword_id = from_id;

  insert into keyword_change_log (keyword_id, user_id, note) values (into_id, auth.uid(), format('merged "%s" into this', from_word));
  insert into keyword_change_log (keyword_id, user_id, note) values (from_id, auth.uid(), format('merged into "%s"', into_word));
  delete from keyword where id = from_id;
end $$;

revoke execute on function public.merge_keyword(uuid, uuid) from public, anon;
grant execute on function public.merge_keyword(uuid, uuid) to authenticated;
