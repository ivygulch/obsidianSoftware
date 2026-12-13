-- Get Wisdom builder store. Schema agreed 2026-12-13 (ISA Decision 2026-12-13), applied to Supabase project fbsxmiylqcoseyhulhsc.
-- Ids are UUIDs. Passages sort on (chapter, start_verse, start_part), never on id.
-- Logs are a development record written by triggers; they have no foreign keys so a note outlives a merged keyword.

-- Who is tagging. One row per auth user, created by trigger on sign-up; role managed by an admin.
create table public.app_user (
  id           uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role         text not null default 'tagger' check (role in ('admin','editor','tagger')),
  created_at   timestamptz not null default now()
);

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.app_user (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)))
  on conflict (id) do nothing;
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();

create or replace function public.app_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.app_user where id = auth.uid()
$$;

-- The text, frozen 2026-12-13. Loaded from passages.csv; not edited through the app.
create table public.passage (
  id            uuid primary key,
  reference     text not null,
  chapter       int  not null,
  start_verse   int  not null,
  start_part    text not null default '' check (start_part in ('', 'a', 'b')),
  end_verse     int  not null,
  end_part      text not null default '' check (end_part in ('', 'a', 'b')),
  verse_count   int  not null,
  kind          text not null check (kind in ('snippet', 'superscription', 'front matter')),
  boundary      text not null,
  confidence    text not null check (confidence in ('firm', 'judgment')),
  tagged        boolean not null,
  boundary_note text not null default '',
  text          text not null,
  unique (chapter, start_verse, start_part)
);
create index passage_order on public.passage (chapter, start_verse, start_part);

-- A word or phrase. Unique case-insensitively after trimming.
create table public.keyword (
  id         uuid primary key default gen_random_uuid(),
  keyword    text not null check (btrim(keyword) <> ''),
  created_by uuid references public.app_user(id),
  created_at timestamptz not null default now()
);
create unique index keyword_unique_nocase on public.keyword (lower(btrim(keyword)));

create table public.keyword_change_log (
  id         uuid primary key default gen_random_uuid(),
  keyword_id uuid not null,
  user_id    uuid,
  at         timestamptz not null default now(),
  note       text not null default ''
);
create index keyword_change_log_keyword on public.keyword_change_log (keyword_id);

-- One tagger attaching one keyword to one passage.
-- relation: 'passage' = the text's own word; 'sense' = what the passage is about.
-- pass: which tagging pass created it (1 = independent first pass).
create table public.passage_keyword_ref (
  id         uuid primary key default gen_random_uuid(),
  passage_id uuid not null references public.passage(id),
  keyword_id uuid not null references public.keyword(id) on delete restrict,
  user_id    uuid not null references public.app_user(id),
  relation   text not null check (relation in ('passage', 'sense')),
  pass       smallint not null default 1,
  created_at timestamptz not null default now(),
  unique (passage_id, keyword_id, user_id)
);
create index passage_keyword_ref_keyword on public.passage_keyword_ref (keyword_id);
create index passage_keyword_ref_user on public.passage_keyword_ref (user_id);

create table public.passage_keyword_ref_change_log (
  id         uuid primary key default gen_random_uuid(),
  ref_id     uuid not null,
  passage_id uuid not null,
  keyword_id uuid not null,
  user_id    uuid,
  at         timestamptz not null default now(),
  note       text not null default ''
);
create index passage_keyword_ref_change_log_passage on public.passage_keyword_ref_change_log (passage_id);

-- Comments on a passage, a keyword, or a ref.
create table public.comment (
  id          uuid primary key default gen_random_uuid(),
  target_type text not null check (target_type in ('passage', 'keyword', 'ref')),
  target_id   uuid not null,
  user_id     uuid not null references public.app_user(id),
  body        text not null check (btrim(body) <> ''),
  created_at  timestamptz not null default now(),
  resolved_at timestamptz
);
create index comment_target on public.comment (target_type, target_id);

-- Log triggers. security definer so the inserts bypass RLS; auth.uid() is null when run from the SQL editor.
create or replace function public.log_keyword_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into keyword_change_log (keyword_id, user_id, note) values (new.id, auth.uid(), format('created "%s"', new.keyword));
    return new;
  elsif tg_op = 'UPDATE' then
    if new.keyword <> old.keyword then
      insert into keyword_change_log (keyword_id, user_id, note) values (new.id, auth.uid(), format('reworded "%s" to "%s"', old.keyword, new.keyword));
    end if;
    return new;
  else
    insert into keyword_change_log (keyword_id, user_id, note) values (old.id, auth.uid(), format('deleted "%s"', old.keyword));
    return old;
  end if;
end $$;

create trigger keyword_log after insert or update or delete on public.keyword
for each row execute function public.log_keyword_change();

create or replace function public.log_ref_change() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    insert into passage_keyword_ref_change_log (ref_id, passage_id, keyword_id, user_id, note)
    values (new.id, new.passage_id, new.keyword_id, auth.uid(), format('added (%s, pass %s)', new.relation, new.pass));
    return new;
  elsif tg_op = 'UPDATE' then
    insert into passage_keyword_ref_change_log (ref_id, passage_id, keyword_id, user_id, note)
    values (new.id, new.passage_id, new.keyword_id, auth.uid(),
            case when new.keyword_id <> old.keyword_id then 'moved from keyword ' || old.keyword_id
                 when new.relation <> old.relation then format('relation %s to %s', old.relation, new.relation)
                 else 'updated' end);
    return new;
  else
    insert into passage_keyword_ref_change_log (ref_id, passage_id, keyword_id, user_id, note)
    values (old.id, old.passage_id, old.keyword_id, auth.uid(), 'removed');
    return old;
  end if;
end $$;

create trigger passage_keyword_ref_log after insert or update or delete on public.passage_keyword_ref
for each row execute function public.log_ref_change();

-- Merge: re-point every ref from one keyword to another, drop refs that would duplicate, delete the old keyword.
-- Editors and admins only. Logs a note on both keywords.
create or replace function public.merge_keyword(from_id uuid, into_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare from_word text; into_word text;
begin
  if public.app_role() not in ('editor', 'admin') then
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

-- Agreement view: for each passage and keyword, how many taggers attached it and who.
create view public.passage_keyword_agreement with (security_invoker = on) as
select r.passage_id, p.reference, r.keyword_id, k.keyword,
       count(distinct r.user_id) as tagger_count,
       array_agg(distinct r.user_id) as user_ids,
       array_agg(distinct r.relation) as relations
from public.passage_keyword_ref r
join public.passage p on p.id = r.passage_id
join public.keyword k on k.id = r.keyword_id
group by r.passage_id, p.reference, p.chapter, p.start_verse, p.start_part, r.keyword_id, k.keyword
order by p.chapter, p.start_verse, p.start_part, k.keyword;

-- Row-level security. Readers must be signed in. Taggers own their refs and comments; editors and admins manage keywords.
alter table public.app_user enable row level security;
alter table public.passage enable row level security;
alter table public.keyword enable row level security;
alter table public.keyword_change_log enable row level security;
alter table public.passage_keyword_ref enable row level security;
alter table public.passage_keyword_ref_change_log enable row level security;
alter table public.comment enable row level security;

create policy app_user_select on public.app_user for select to authenticated using (true);
create policy app_user_update_self on public.app_user for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid() and role = (select role from public.app_user where id = auth.uid()));
create policy app_user_admin on public.app_user for all to authenticated
  using (public.app_role() = 'admin') with check (public.app_role() = 'admin');

create policy passage_select on public.passage for select to authenticated using (true);

create policy keyword_select on public.keyword for select to authenticated using (true);
create policy keyword_insert on public.keyword for insert to authenticated with check (created_by = auth.uid());
create policy keyword_editor on public.keyword for update to authenticated
  using (public.app_role() in ('editor', 'admin')) with check (public.app_role() in ('editor', 'admin'));
create policy keyword_delete on public.keyword for delete to authenticated using (public.app_role() in ('editor', 'admin'));

create policy keyword_log_select on public.keyword_change_log for select to authenticated using (true);
create policy ref_log_select on public.passage_keyword_ref_change_log for select to authenticated using (true);

create policy ref_select on public.passage_keyword_ref for select to authenticated using (true);
create policy ref_insert on public.passage_keyword_ref for insert to authenticated with check (user_id = auth.uid());
create policy ref_update on public.passage_keyword_ref for update to authenticated
  using (user_id = auth.uid() or public.app_role() in ('editor', 'admin'))
  with check (user_id = auth.uid() or public.app_role() in ('editor', 'admin'));
create policy ref_delete on public.passage_keyword_ref for delete to authenticated
  using (user_id = auth.uid() or public.app_role() in ('editor', 'admin'));

create policy comment_select on public.comment for select to authenticated using (true);
create policy comment_insert on public.comment for insert to authenticated with check (user_id = auth.uid());
create policy comment_update on public.comment for update to authenticated
  using (user_id = auth.uid() or public.app_role() in ('editor', 'admin'))
  with check (user_id = auth.uid() or public.app_role() in ('editor', 'admin'));
create policy comment_delete on public.comment for delete to authenticated
  using (user_id = auth.uid() or public.app_role() = 'admin');
