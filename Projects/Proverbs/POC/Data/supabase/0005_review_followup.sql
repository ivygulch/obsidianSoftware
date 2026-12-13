-- Follow-up to the Codex spec review of 2026-12-13 (Builder/codex-POC01-spec-review.md).
-- 1. passage_review: "I have considered this passage in this pass", separate from "I attached something".
-- 2. ref_snapshot: a preserved copy of the refs at a moment (end of pass 1), so independent agreement survives later edits and merges.
-- 3. merge_keyword keeps the discussion and records relation conflicts; merge_keyword_preview shows them first.
-- 4. builder_state.reset_locked: once real tagging begins the reset refuses to run.
-- 5. restore_builder: load an export back into an empty builder, so an export is a proven backup.

-- 1. Reviewed marker ---------------------------------------------------------
create table public.passage_review (
  passage_id  uuid not null references public.passage(id),
  user_id     uuid not null references public.app_user(id),
  pass        smallint not null,
  reviewed_at timestamptz not null default now(),
  primary key (passage_id, user_id, pass)
);
alter table public.passage_review enable row level security;
create policy review_select on public.passage_review for select to authenticated using (true);
create policy review_insert on public.passage_review for insert to authenticated with check (user_id = auth.uid());
create policy review_delete on public.passage_review for delete to authenticated using (user_id = auth.uid());

-- 2. Snapshots ---------------------------------------------------------------
create table public.ref_snapshot (
  id       uuid primary key default gen_random_uuid(),
  label    text not null check (btrim(label) <> ''),
  taken_by uuid references public.app_user(id),
  taken_at timestamptz not null default now()
);
-- No foreign keys to keyword or ref: a snapshot outlives merges and removals. The keyword text is copied for that reason.
create table public.ref_snapshot_row (
  snapshot_id uuid not null references public.ref_snapshot(id) on delete cascade,
  ref_id      uuid not null,
  passage_id  uuid not null references public.passage(id),
  keyword_id  uuid not null,
  keyword     text not null,
  user_id     uuid not null,
  relation    text not null,
  pass        smallint not null,
  primary key (snapshot_id, ref_id)
);
alter table public.ref_snapshot enable row level security;
alter table public.ref_snapshot_row enable row level security;
create policy snapshot_select on public.ref_snapshot for select to authenticated using (true);
create policy snapshot_row_select on public.ref_snapshot_row for select to authenticated using (true);
create policy snapshot_delete on public.ref_snapshot for delete to authenticated using (public.app_role() = 'admin');

create or replace function public.snapshot_refs(snapshot_label text) returns uuid
language plpgsql security definer set search_path = public as $$
declare new_id uuid;
begin
  if coalesce(public.app_role(), '') not in ('editor', 'admin') then
    raise exception 'snapshot_refs requires editor or admin';
  end if;
  insert into ref_snapshot (label, taken_by) values (snapshot_label, auth.uid()) returning id into new_id;
  insert into ref_snapshot_row (snapshot_id, ref_id, passage_id, keyword_id, keyword, user_id, relation, pass)
  select new_id, r.id, r.passage_id, r.keyword_id, k.keyword, r.user_id, r.relation, r.pass
  from passage_keyword_ref r join keyword k on k.id = r.keyword_id;
  return new_id;
end $$;

-- 3. Merge -------------------------------------------------------------------
-- What a merge would do, for the confirm dialog. Runs as the caller; reads only.
create or replace function public.merge_keyword_preview(from_id uuid, into_id uuid) returns jsonb
language sql stable set search_path = public as $$
  with dup as (
    select r.id as from_ref, s.id as into_ref, r.relation as from_relation, s.relation as into_relation,
           p.reference, u.display_name
    from passage_keyword_ref r
    join passage_keyword_ref s on s.keyword_id = into_id and s.passage_id = r.passage_id and s.user_id = r.user_id
    join passage p on p.id = r.passage_id
    join app_user u on u.id = r.user_id
    where r.keyword_id = from_id
  )
  select jsonb_build_object(
    'refs_total',        (select count(*) from passage_keyword_ref where keyword_id = from_id),
    'refs_moving',       (select count(*) from passage_keyword_ref where keyword_id = from_id) - (select count(*) from dup),
    'duplicates',        (select count(*) from dup),
    'keyword_comments',  (select count(*) from comment where target_type = 'keyword' and target_id = from_id),
    'ref_comments',      (select count(*) from comment c join passage_keyword_ref r on r.id = c.target_id
                           where c.target_type = 'ref' and r.keyword_id = from_id),
    'relation_conflicts', coalesce((select jsonb_agg(jsonb_build_object(
                             'reference', reference, 'tagger', display_name,
                             'from_relation', from_relation, 'into_relation', into_relation) order by reference)
                           from dup where from_relation <> into_relation), '[]'::jsonb)
  )
$$;

-- Merge: comments follow their targets, relation conflicts are logged on the surviving ref (which keeps its relation).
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

  -- Comments on a ref that is about to be dropped as a duplicate move to the ref that survives.
  update comment c set target_id = s.id
    from passage_keyword_ref r
    join passage_keyword_ref s on s.keyword_id = into_id and s.passage_id = r.passage_id and s.user_id = r.user_id
   where r.keyword_id = from_id and c.target_type = 'ref' and c.target_id = r.id;

  -- Where the dropped duplicate disagreed on passage word versus sense word, say so on the survivor.
  insert into passage_keyword_ref_change_log (ref_id, passage_id, keyword_id, user_id, note)
  select s.id, s.passage_id, into_id, auth.uid(),
         format('merge of "%s": the dropped duplicate was a %s word; this ref stays a %s word', from_word, r.relation, s.relation)
    from passage_keyword_ref r
    join passage_keyword_ref s on s.keyword_id = into_id and s.passage_id = r.passage_id and s.user_id = r.user_id
   where r.keyword_id = from_id and r.relation <> s.relation;

  delete from passage_keyword_ref r
   where r.keyword_id = from_id
     and exists (select 1 from passage_keyword_ref s
                  where s.keyword_id = into_id and s.passage_id = r.passage_id and s.user_id = r.user_id);
  update passage_keyword_ref set keyword_id = into_id where keyword_id = from_id;

  -- Comments on the old keyword move to the surviving keyword.
  update comment set target_id = into_id where target_type = 'keyword' and target_id = from_id;

  insert into keyword_change_log (keyword_id, user_id, note) values (into_id, auth.uid(), format('merged "%s" into this', from_word));
  insert into keyword_change_log (keyword_id, user_id, note) values (from_id, auth.uid(), format('merged into "%s"', into_word));
  delete from keyword where id = from_id;
end $$;

-- 4. Reset lock --------------------------------------------------------------
create table public.builder_state (
  id           boolean primary key default true check (id),
  reset_locked boolean not null default false,
  locked_at    timestamptz,
  locked_by    uuid
);
insert into public.builder_state (id) values (true);
alter table public.builder_state enable row level security;
create policy builder_state_select on public.builder_state for select to authenticated using (true);

-- One way from the app. Unlocking is a deliberate act in the SQL editor:
--   update public.builder_state set reset_locked = false;
create or replace function public.lock_reset() returns void
language plpgsql security definer set search_path = public as $$
begin
  if session_user <> 'postgres' and coalesce(public.app_role(), '') <> 'admin' then
    raise exception 'lock_reset requires admin';
  end if;
  update builder_state set reset_locked = true, locked_at = now(), locked_by = auth.uid() where id;
end $$;

create or replace function public.reset_builder() returns void
language plpgsql security definer set search_path = public as $$
begin
  if session_user <> 'postgres' and coalesce(public.app_role(), '') <> 'admin' then
    raise exception 'reset_builder requires admin';
  end if;
  if (select reset_locked from builder_state where id) then
    raise exception 'reset is locked: real tagging has begun. Unlock in the SQL editor if you mean it.';
  end if;
  truncate table
    public.passage_keyword_ref,
    public.passage_keyword_ref_change_log,
    public.keyword,
    public.keyword_change_log,
    public.comment,
    public.passage_review,
    public.ref_snapshot_row,
    public.ref_snapshot;
end $$;

-- 5. Restore -----------------------------------------------------------------
-- Loads an export (format_version 1) into an empty builder. Ids are preserved. Every user id in the file must exist in app_user.
create or replace function public.restore_builder(payload jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare missing int;
begin
  if session_user <> 'postgres' and coalesce(public.app_role(), '') <> 'admin' then
    raise exception 'restore_builder requires admin';
  end if;
  if (payload->>'format_version')::int is distinct from 1 then
    raise exception 'unsupported export format_version %', payload->>'format_version';
  end if;
  if payload->'corpus'->>'id' is distinct from 'BSB:Proverbs:617' then
    raise exception 'export is for corpus %, this builder holds BSB:Proverbs:617', payload->'corpus'->>'id';
  end if;
  if exists (select 1 from keyword) or exists (select 1 from passage_keyword_ref) or exists (select 1 from comment)
     or exists (select 1 from passage_review) or exists (select 1 from ref_snapshot) then
    raise exception 'restore_builder needs an empty builder; reset first';
  end if;
  select count(*) into missing
    from jsonb_to_recordset(coalesce(payload->'refs', '[]')) as x(passage_id uuid)
   where not exists (select 1 from passage p where p.id = x.passage_id);
  if missing > 0 then raise exception '% refs point at passages this builder does not have', missing; end if;

  insert into keyword             select * from jsonb_populate_recordset(null::keyword,             coalesce(payload->'keywords', '[]'));
  insert into passage_keyword_ref select * from jsonb_populate_recordset(null::passage_keyword_ref, coalesce(payload->'refs', '[]'));
  insert into comment             select * from jsonb_populate_recordset(null::comment,             coalesce(payload->'comments', '[]'));
  insert into passage_review      select * from jsonb_populate_recordset(null::passage_review,      coalesce(payload->'reviews', '[]'));
  insert into ref_snapshot        select * from jsonb_populate_recordset(null::ref_snapshot,        coalesce(payload->'snapshots', '[]'));
  insert into ref_snapshot_row    select * from jsonb_populate_recordset(null::ref_snapshot_row,    coalesce(payload->'snapshot_rows', '[]'));

  -- The inserts above fired the log triggers; replace what they wrote with the exported history.
  truncate table keyword_change_log, passage_keyword_ref_change_log;
  insert into keyword_change_log             select * from jsonb_populate_recordset(null::keyword_change_log,             coalesce(payload->'keyword_log', '[]'));
  insert into passage_keyword_ref_change_log select * from jsonb_populate_recordset(null::passage_keyword_ref_change_log, coalesce(payload->'ref_log', '[]'));

  return jsonb_build_object(
    'keywords', (select count(*) from keyword), 'refs', (select count(*) from passage_keyword_ref),
    'comments', (select count(*) from comment), 'reviews', (select count(*) from passage_review),
    'snapshots', (select count(*) from ref_snapshot), 'snapshot_rows', (select count(*) from ref_snapshot_row),
    'keyword_log', (select count(*) from keyword_change_log), 'ref_log', (select count(*) from passage_keyword_ref_change_log));
end $$;

-- Grants: signed-in users only.
revoke execute on function public.snapshot_refs(text) from public, anon;
revoke execute on function public.merge_keyword_preview(uuid, uuid) from public, anon;
revoke execute on function public.merge_keyword(uuid, uuid) from public, anon;
revoke execute on function public.lock_reset() from public, anon;
revoke execute on function public.reset_builder() from public, anon;
revoke execute on function public.restore_builder(jsonb) from public, anon;
grant execute on function public.snapshot_refs(text), public.merge_keyword_preview(uuid, uuid), public.merge_keyword(uuid, uuid),
  public.lock_reset(), public.reset_builder(), public.restore_builder(jsonb) to authenticated;
