---
type: review
project: Proverbs
status: proposed
reviewer: Grok Bot
created: 2026-12-13
---

# Get Wisdom — POC 01 spec review (Grok Bot)

**Recommendation: proceed to the one-shot build once the two remaining checks below are done.** The architecture in [[Projects/Proverbs/POC/Builder/spec|Builder/spec.md]] is solid for a one-shot: Vite, React 19, strict TypeScript, Tailwind, and `@supabase/supabase-js` v2, with no router and no server, built to static `dist/` files and copied with rsync to the DreamHost site `getwisdom.ivygulch.com` (spec sections 3 and 11).

This review was first done against `spec.md` as saved at 12:07 ET. That version predated `0005_review_followup.sql` (saved 12:10 ET), and the gap was blocking: the spec described none of the review, snapshot, merge-preview, restore, or reset-lock pieces. `spec.md` was then revised at 12:12 ET, after [[Projects/Proverbs/POC/Builder/codex-POC01-spec-review|the Codex review]], and the revised spec covers `0005`. The checklist below records each earlier item and its state in the revised spec. The live Supabase database and the running app were not evaluated.

## Summary and verdict

- **Architecture:** confirmed. The static single-page app fits DreamHost shared hosting with no rewrite rules, and the browser talks to Supabase directly with row-level security doing the authorization.
- **Earlier blocking gap, spec versus 0005:** resolved in the 12:12 ET revision. Section 4 now names `0005_review_followup.sql` beside `0001_schema.sql`, and sections 4 to 7, 10, 13, and 14 cover its tables and functions.
- **Remaining before the one-shot:** confirm `0005` is live on Supabase and commit the changed files (item 1), and settle where an editor takes a snapshot (item 2e).

## Pre-one-shot checklist

### 1. Confirm 0005 is applied and committed

- [ ] Confirm `0005_review_followup.sql` is applied to the Supabase project GetWisdom (ref `fbsxmiylqcoseyhulhsc`). The POC plan now lists `0005` among the SQL files, but it does not say separately that `0005` was applied. Check in the SQL editor, for example:
  ```sql
  select to_regclass('public.passage_review'), to_regclass('public.ref_snapshot'),
         to_regclass('public.ref_snapshot_row'), to_regclass('public.builder_state');
  select proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public'
     and proname in ('snapshot_refs', 'merge_keyword_preview', 'lock_reset', 'restore_builder', 'merge_keyword', 'reset_builder');
  ```
  All four tables and all six functions should exist.
- [ ] Commit the vault changes. At the time of this review, git shows `POC/Builder/spec.md` and `POC/_POC MOC.md` as modified and `POC/Data/supabase/0005_review_followup.sql` as untracked.

### 2. Reconcile spec.md with 0005_review_followup.sql

State in the revised spec:

- **a. Reviewed marker (`passage_review`, key `(passage_id, user_id, pass)`):** covered. Section 6.2 adds a **Reviewed** checkbox per passage for the current user and current pass (checking inserts, unchecking deletes), and the chapter list shows **reviewed / total** as the progress measure, with **started** smaller. Section 6.4 adds a Review status line. Section 14 checks that reviewed and started move independently.
- **b. Snapshots (`ref_snapshot`, `ref_snapshot_row`, `snapshot_refs(snapshot_label)`):** mostly covered. Section 6.5 lists snapshots and adds "Take snapshot"; section 6.4 lets Agreement use "Current" or a saved snapshot as its source, with a pass filter; section 7 says the first-pass record is the snapshot taken when pass 1 closes.
- **c. Merge preview (`merge_keyword_preview(from_id, into_id)`):** covered. Section 6.3 calls it before the confirm dialog and shows `refs_moving`, `duplicates`, the comments that move (`keyword_comments`, `ref_comments`), and each `relation_conflicts` entry. The revised `merge_keyword` keeps comments on the surviving keyword and ref.
- **d. Restore and reset lock (`restore_builder(payload)`, `builder_state.reset_locked`, `lock_reset()`):** covered. Section 5 defines `ExportFile` with `format_version: 1` and `corpus.id: 'BSB:Proverbs:617'`. Section 6.5 adds Restore, hides Reset when `reset_locked` is true, and adds Lock reset.
- **e. One open inconsistency, who takes a snapshot:** section 7 says "an editor takes a snapshot labeled for it", and `snapshot_refs()` allows editor or admin. But section 6 places snapshots only in the Admin view, which is admin only, and section 6.5 labels the Snapshots list admin only. Decide one of: show the Snapshots section to editors as well (for example an editor-visible Admin or Tools view), or change section 7 so only an admin takes snapshots. Update the spec so the build has one answer.

### 3. Paginated reads and export verification

Covered. Section 4, "Reading every row", requires a `fetchAll(table, select, filters)` helper that asks for `count: 'exact'`, pages with `.range()` in primary-key order, and throws if the rows returned differ from the count. It applies it to keywords, refs outside one chapter, comments, reviews, logs, snapshot rows, and the export, because Supabase returns at most 1,000 rows by default and the minimum workload is about 2,400 refs. Section 6.5 compares every export collection with a fresh exact count and fails loudly on a mismatch. Section 14 includes a check with more than 1,000 refs. Section 10 adds `lib/fetchAll.ts` and `lib/exportFile.ts`.

Small implementation note: `passage_review` has a composite primary key `(passage_id, user_id, pass)`, so `fetchAll` should order by all three columns for that table to keep paging stable.

### 4. Agreement label and build contract

Covered. Section 6.4 now heads the number **Keyword overlap**, names the source and pass filter beside it, and says it is never called agreement on its own. It states that the first-pass record is read from the snapshot taken when pass 1 closes. The opening paragraph of `spec.md` now says it is the current build contract and wins where the Design note's native builder or the Builder Ideal State template disagrees.

## Recommended one-shot workflow

1. **Finish the checklist.** Do item 1 and settle item 2e, then commit.
2. **Separate code repo.** Create the app repo outside the Obsidian vault, for example `~/code/getwisdom-builder`. Copy in the revised `spec.md` and `0001_schema.sql`, `0003_reset_builder.sql`, `0004_function_grants.sql`, and `0005_review_followup.sql` as read-only reference. `0002_passages_seed.sql` is not needed by the app, since the passages are already loaded.
3. **Claude Code runs the one-shot.** Hand it the revised `spec.md` plus the SQL files. Scope and guardrails:
   - Build exactly to the project layout in section 10.
   - Read sections 4 and 5 and the SQL before writing queries. Use the `0005` versions of `merge_keyword` and `reset_builder`.
   - Run lint, type-check, and `npm run build`, and fix every error before stopping.
   - Check each section 14 acceptance item locally where possible, and report which items could not be verified and why.
   - Do not change the database schema, do not run `reset_builder()`, `restore_builder()`, or `lock_reset()` against real data, and do not deploy.
   - Never put the Supabase secret key in the app. Only `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` belong in `.env.local`.
4. **Codex audits the result.** Review without rewriting: row-level security and role handling (a tagger must see no editor or admin controls, and denials must show as errors), `fetchAll` paging and the export count checks, the merge preview and merge comment handling, snapshot reads in Agreement, restore and reset-lock behavior, and the reviewed marker per pass. Compare against section 14.
5. **Deploy and QA, with Doug's approval.** Doug fills in `.env.local`, runs `npm run deploy` (build, then rsync to `getwisdom.ivygulch.com`), sets `https://getwisdom.ivygulch.com` as the Site URL under Supabase Authentication → URL Configuration, and does the section 12 first-run setup (create tagger accounts, make Doug's account admin, set display names). Then run the section 13 development loop on disposable data: tag chapter 10 in two passes with two accounts, take a snapshot, merge, export, reset, restore, and compare counts. Press Lock reset only when real tagging begins.
