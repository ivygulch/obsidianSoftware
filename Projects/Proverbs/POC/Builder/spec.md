# Get Wisdom Builder — keyword round web app

Spec for the initial version, and the current build contract for the builder: where an older note (the Design note's native builder, the Builder Ideal State template) disagrees, this document wins until those are reconciled. Revised 2026-12-13 after the Codex review in `codex-POC01-spec-review.md`. Written to be handed to a coding agent as a single prompt together with the SQL files in `../Data/supabase/`. Build intent lives in the project's Ideal State note; this document is the build order for one tool.

## 1. Purpose

A small web app that lets two or more taggers attach keywords to the 611 tagged passages of Proverbs (Berean Standard Bible text), in several passes, until the group agrees on the keyword set. It reads and writes a Supabase project whose schema already exists and is not part of this build. There is no server code: the browser talks to Supabase directly and row-level security does the authorization.

Round 1 is keywords only. No clustering, grouping, axes, weights, or links. Those come later and are out of scope here.

## 2. Users and roles

Closed group of people working together. Accounts are created by hand in the Supabase dashboard (Authentication → Users → Add user, auto-confirm on). The app has a sign-in screen and no sign-up.

Roles live in `app_user.role`:

- **tagger** adds and removes their own keyword refs and comments; sees everyone's work.
- **editor** does everything a tagger does, plus renames, merges, and deletes keywords, and removes or edits anyone's refs and comments.
- **admin** does everything an editor does, plus changes user roles and runs the development reset.

Role is read once at sign-in from `app_user` and used to show or hide controls. All users are cooperating; roles exist to prevent mistakes (a tagger merging keywords by accident), not to defend against anyone. Row-level security already backs this up in the database, so a denied write only needs to surface as an error toast, never as app-side logic.

## 3. Stack

- Vite, React 19, TypeScript, strict mode.
- `@supabase/supabase-js` v2. No ORM, no generated types needed; hand-written types in section 5.
- Tailwind CSS for layout. No component library.
- No router. One page with a top-level view switch held in React state. This keeps deployment to static files with no rewrite rules.
- No global state library. One React context carrying the Supabase client, the session, and the current `app_user` row. Data for each view is fetched by that view with plain `useEffect` and refreshed after every write.
- No tests required for the initial version. Lint and type-check must pass.

Environment, in `.env.local` (git-ignored), with a committed `.env.example` holding the names only:

```
VITE_SUPABASE_URL=
VITE_SUPABASE_PUBLISHABLE_KEY=
```

Both values come from the Supabase dashboard, Project Settings → API Keys. The publishable key is safe in a browser bundle; the secret key is never used.

## 4. Database (already built)

Project: GetWisdom, ref `fbsxmiylqcoseyhulhsc`, URL `https://fbsxmiylqcoseyhulhsc.supabase.co`. The schema is in `../Data/supabase/0001_schema.sql` and `0005_review_followup.sql` (which replaces `merge_keyword` and `reset_builder` and adds the review, snapshot, lock, and restore pieces); read both before writing any query. Summary:

| Table | Purpose | Who writes |
|---|---|---|
| `passage` | 617 rows, the frozen text. 611 have `tagged = true`; the rest are superscriptions and front matter. Sort on `(chapter, start_verse, start_part)`, never on `id`. | Nobody from the app |
| `app_user` | One row per auth user, created by trigger on sign-up. `display_name`, `role`. | Admin changes role; user may change own `display_name` |
| `keyword` | `keyword` text, `created_by`. Unique on `lower(btrim(keyword))`. | Any signed-in user inserts; editor and admin update or delete |
| `passage_keyword_ref` | One tagger attaching one keyword to one passage. `relation` is `'passage'` (the text's own word) or `'sense'` (what it is about). `pass` is the tagging pass number. Unique on `(passage_id, keyword_id, user_id)`. | Owner; editor and admin for anyone's |
| `comment` | `target_type` in `passage`, `keyword`, `ref`; `target_id`; `body`; `resolved_at`. | Owner inserts; owner, editor, admin update; owner and admin delete |
| `keyword_change_log`, `passage_keyword_ref_change_log` | Written by triggers. Read-only for the app, shown in the keyword detail. | Triggers |
| `passage_review` | "I have considered this passage in this pass." Key `(passage_id, user_id, pass)`. Separate from having attached anything. | Owner inserts and deletes |
| `ref_snapshot`, `ref_snapshot_row` | A preserved copy of every ref at a moment, with the keyword text copied in. No foreign keys to keyword or ref, so it survives merges and removals. | `snapshot_refs()` only; admin may delete a snapshot |
| `builder_state` | One row. `reset_locked` is false during development and true once real tagging begins. | `lock_reset()` only; unlocking is done by hand in the SQL editor |

View `passage_keyword_agreement` exists but the app does not use it; the Agreement view computes from refs so it can filter by pass (section 6.4).

RPC functions, called with `supabase.rpc(...)`:

- `merge_keyword_preview(from_id, into_id)`: any signed-in user, read-only. Returns JSON: `refs_total`, `refs_moving`, `duplicates`, `keyword_comments`, `ref_comments`, and `relation_conflicts`, a list of `{reference, tagger, from_relation, into_relation}` for each tagger who attached both words to the same passage with different relations.
- `merge_keyword(from_id, into_id)`: editor or admin. Re-points refs and drops duplicates. Comments on the old keyword move to the surviving keyword; comments on a dropped duplicate ref move to the ref that survives. Where a dropped duplicate had a different relation, the survivor keeps its own and a note goes in the ref log. Deletes the old keyword and logs both sides.
- `snapshot_refs(snapshot_label)`: editor or admin. Copies every current ref into a new snapshot and returns its id.
- `lock_reset()`: admin. Sets `builder_state.reset_locked`. One way from the app.
- `reset_builder()`: admin. Empties keywords, refs, comments, reviews, snapshots, and both logs. Keeps passages and users. Refuses when the reset is locked.
- `restore_builder(payload)`: admin. Loads an export file (section 6.5) into an empty builder, preserving ids, and returns the row counts it now holds. Refuses a wrong `format_version`, a wrong corpus id, a non-empty builder, or refs pointing at unknown passages.

Row-level security is on for every table. Every read requires a signed-in user. The "blind first pass" (section 7) is a presentation rule in the app, not enforced by the database.

### Reading every row

Supabase returns at most 1,000 rows per request by default and gives no error when it cuts a result short. The minimum real workload is already 611 passages × two relations × two taggers, about 2,400 refs. So every read that can exceed a few hundred rows goes through one helper, `fetchAll(table, select, filters)`, which asks for `count: 'exact'`, pages with `.range()` in a stable order until it has that many rows, and throws if the final row count differs from the count. The order is every column of the table's primary key: `id` for most tables, `(passage_id, user_id, pass)` for `passage_review`, `(snapshot_id, ref_id)` for `ref_snapshot_row`. This applies to: keywords (typeahead and the Keywords view), refs outside a single chapter, comments, reviews, logs, snapshot rows, and everything in the export. Per-chapter reads in the Tag view may use a plain query, since one chapter cannot approach the limit.

### Creating a keyword that may already exist

Normalize by trimming. Look up `keyword` with `ilike` on the trimmed value (exact match, escape `%` and `_`). If found, use its id. If not, insert with `created_by` set to the current user id; if the insert fails on the unique index (another tagger coined it between lookup and insert), look it up again and use that id. Preserve the user's casing in the stored `keyword` text.

## 5. Types

```ts
type Role = 'admin' | 'editor' | 'tagger';
type Relation = 'passage' | 'sense';

interface AppUser { id: string; display_name: string; role: Role; created_at: string }

interface Passage {
  id: string; reference: string; chapter: number;
  start_verse: number; start_part: '' | 'a' | 'b';
  end_verse: number; end_part: '' | 'a' | 'b';
  verse_count: number; kind: 'snippet' | 'superscription' | 'front matter';
  boundary: string; confidence: 'firm' | 'judgment'; tagged: boolean;
  boundary_note: string; text: string;
}

interface Keyword { id: string; keyword: string; created_by: string | null; created_at: string }

interface Ref {
  id: string; passage_id: string; keyword_id: string; user_id: string;
  relation: Relation; pass: number; created_at: string;
}

interface Comment {
  id: string; target_type: 'passage' | 'keyword' | 'ref'; target_id: string;
  user_id: string; body: string; created_at: string; resolved_at: string | null;
}

interface KeywordLog { id: string; keyword_id: string; user_id: string | null; at: string; note: string }
interface RefLog { id: string; ref_id: string; passage_id: string; keyword_id: string; user_id: string | null; at: string; note: string }

interface Review { passage_id: string; user_id: string; pass: number; reviewed_at: string }

interface Snapshot { id: string; label: string; taken_by: string | null; taken_at: string }
interface SnapshotRow {
  snapshot_id: string; ref_id: string; passage_id: string; keyword_id: string; keyword: string;
  user_id: string; relation: Relation; pass: number;
}

interface MergePreview {
  refs_total: number; refs_moving: number; duplicates: number;
  keyword_comments: number; ref_comments: number;
  relation_conflicts: { reference: string; tagger: string; from_relation: Relation; into_relation: Relation }[];
}

interface ExportFile {
  format_version: 1;
  corpus: { id: 'BSB:Proverbs:617'; translation: 'BSB'; book: 'Proverbs'; passage_rows: 617 };
  exported_at: string; exported_by: string;
  counts: Record<'users' | 'keywords' | 'refs' | 'comments' | 'reviews' | 'snapshots' | 'snapshot_rows' | 'keyword_log' | 'ref_log', number>;
  users: Pick<AppUser, 'id' | 'display_name' | 'role'>[];
  keywords: Keyword[]; refs: Ref[]; comments: Comment[]; reviews: Review[];
  snapshots: Snapshot[]; snapshot_rows: SnapshotRow[];
  keyword_log: KeywordLog[]; ref_log: RefLog[];
}
```

## 6. Views

Header on every view after sign-in: app name, view switch (Tag, Keywords, Agreement for everyone; Admin for admins only), the current pass selector (section 7), the user's display name and role, sign out.

### 6.1 Sign in

Email and password. On success load the `app_user` row; if it is missing (should not happen; the trigger creates it) show an error and sign out. Remember the session with the Supabase client's default persistence.

### 6.2 Tag

The working view. Left: chapter list 1 to 31, each with two figures for the current user in the current pass: **reviewed / total** (passages marked reviewed over the chapter's tagged passage count) and, smaller, **started** (passages carrying at least one of the user's refs). Reviewed is the progress measure; started only shows where work has begun. Click selects the chapter. Remember the last chapter in `localStorage`.

Right: the selected chapter's passages in order, every row including untagged superscriptions and front matter. Untagged rows render as plain grey context text with no controls.

Each tagged passage is a card:

- Reference in bold. If `confidence` is `'judgment'`, a small marker that reveals `boundary_note` on hover or tap.
- The text.
- Two keyword rows, labeled **Passage words** and **Sense words**. Each row shows the current user's refs of that relation as chips, then an input.
- The input offers typeahead over all existing keywords, case-insensitive substring match, ranked exact-prefix first, at most eight suggestions. Enter or clicking a suggestion adds a ref with the row's relation and the current pass. Enter on text that matches no existing keyword creates the keyword, then the ref. Escape clears. The input stays focused after adding so several words can be entered in a row.
- A chip has an × that deletes the ref. Deleting a ref never deletes the keyword.
- Adding a keyword the user already attached to this passage with the other relation fails on the unique constraint; show "already attached as a passage word" (or sense word) rather than the raw error.
- Other taggers' refs for the passage appear below the user's rows, grouped by tagger display name, as read-only chips with the relation shown by style, **only when the current pass is 2 or higher** (section 7). An editor or admin sees an × on these chips as well.
- A **Reviewed** checkbox for the current user and current pass. Checking it inserts a `passage_review` row; unchecking deletes it. It is independent of the keyword rows: a tagger may review a passage and attach nothing in a later pass. From pass 2, small markers show which other taggers have reviewed the passage in the current pass.
- A comments control showing the count of unresolved comments on the passage. Expands to a thread: author, time, body, a resolve button on each (own, or any for editor and admin), and a box to add one. Comments on a ref open from the chip's context menu and use `target_type = 'ref'`.

Keyboard: Enter adds; Tab moves from the passage-word input to the sense-word input to the next card's passage-word input. No other shortcuts in this version.

Writes are optimistic only for chip removal; everything else refetches the chapter's refs after the write. Fetch refs for one chapter at a time by joining through passage ids, not the whole table.

### 6.3 Keywords

A table of every keyword: text, ref count, distinct passage count, who coined it, created date. Search box filters by substring. Sort by text or by ref count. Click a row to open its detail panel:

- The passages it is attached to, as reference links that switch to the Tag view at that chapter.
- Its change log entries, newest first.
- Its comments thread, same control as on passages.
- Editor and admin controls: **Rename** (inline edit; the unique index may reject it, show the message), **Merge into…** (typeahead to pick the target keyword; then call `rpc('merge_keyword_preview')` and show a confirm dialog naming both words, how many refs move, how many are duplicates that collapse, how many comments move, and every relation conflict as "Proverbs 10:19, Doug: sense word here, passage word there; the surviving ref stays a passage word"; on confirm call `rpc('merge_keyword')`), **Delete** (only enabled when the ref count is zero; the foreign key blocks it otherwise).

### 6.4 Agreement

Per chapter. Computed in the browser from refs, not from the database view, so that the source and the pass can be chosen:

- **Source**: "Current" (live refs for the chapter) or one of the saved snapshots, picked by label. Beside the picker, editors and admins see a **Take snapshot** control: a label field and a button that calls `rpc('snapshot_refs')`, then selects the new snapshot. Taggers see the picker only. This is where a pass is closed, so it sits with the numbers that the snapshot preserves.
- **Passes**: "Pass 1 only" or "All passes". Applies to either source.

Two sections, each grouped by passage: **Shared** (a keyword two or more taggers attached to the passage) and **Single** (attached by one tagger, with the name).

Above them, one number per pair of taggers who both have refs in the chapter under the current filters: keywords both attached ÷ keywords either attached, over all passages in the chapter, as a percentage with the two names. The heading for this number is **Keyword overlap**, with the source and pass filter named beside it, for example "Keyword overlap, snapshot 'end of pass 1', pass 1 only". It is never called agreement on its own: exact-keyword overlap understates agreement in meaning ("restraint" and "self-control" on the same passage count as a miss), and the shared typeahead means even pass 1 is not fully independent. The number is a prompt for the shared passes and for merging, not a pass or fail test.

The figure that stands as the first-pass record is the one read from a snapshot taken when pass 1 closes. Live refs change with every later edit and merge.

Below the two sections, a **Review status** line for the chapter and the selected pass: for each tagger, reviewed / total, and "all taggers have reviewed every passage" when that is true.

### 6.5 Admin (admin only)

- **Users**: table of `app_user` with a role dropdown per row. Changing it updates the row.
- **Snapshots**: list of snapshots with label, who, when, and row count, each with Delete behind a confirm. Taking a snapshot happens in the Agreement view (section 6.4), where editors can reach it; deleting one is admin only and lives here.
- **Export**: downloads one JSON file in the `ExportFile` shape of section 5: users, keywords, refs, comments, reviews, snapshots, snapshot rows, and both logs. Every collection is read with `fetchAll`. Before offering the download, compare each collection's length with a fresh exact count from the database and fail loudly on any mismatch; the `counts` object in the file records the verified numbers. File name `getwisdom-builder-YYYY-MM-DD-HHMM.json`.
- **Restore**: choose an export file; show its `exported_at`, `corpus.id`, and `counts`; on confirm call `rpc('restore_builder', { payload })` and show the counts it returns beside the file's counts, flagging any difference. The database refuses unless the builder is empty, so during development the order is Export, Reset, Restore.
- **Reset**: a button that opens a dialog requiring the word `reset` to be typed, then calls `rpc('reset_builder')`. Visually set apart as destructive. Hidden when `builder_state.reset_locked` is true, replaced by the text "Reset is locked: real tagging has begun."
- **Lock reset**: a button, shown while unlocked, with a confirm explaining that it cannot be undone from the app. Calls `rpc('lock_reset')`. Press it when development on disposable data ends and the whole-book tagging starts.

## 7. Passes

The pass is a per-user, per-device setting in the header, an integer starting at 1, stored in `localStorage`. New refs carry the current pass. Pass 1 is the blind pass: the Tag view hides other taggers' refs. From pass 2 the Tag view shows them. The Keywords and Agreement views always show everything. Nothing stops a user from switching the selector; the convention is enforced by the group, not the app.

A ref records the pass in which it was created and is unique per passage, keyword, and tagger, so a keyword re-affirmed in a later pass is not recorded twice. What a tagger did in each pass is therefore carried by two things: the reviewed marker, which is per pass, and the snapshot taken when a pass closes. Closing a pass is a group decision: every tagger's reviewed count for the pass is complete, then an editor takes a snapshot labeled for it ("end of pass 1"), then everyone moves the selector up.

The round as a whole is finished by decision, not by the absence of open comments: every tagger has reviewed every passage in the final pass, no comment is unresolved, and the group says so. Take a snapshot labeled as final and export.

## 8. Errors and empty states

- Every failed Supabase call shows a toast with the message text. A permission denial from RLS reads as a permission denial, not as a blank screen.
- A chapter with no refs by anyone shows the cards with empty rows and no "other taggers" section.
- Loss of session (expired or signed out elsewhere) returns to sign-in without losing the typed-but-unsent text in the focused input if practical; otherwise just return to sign-in.

## 9. Out of scope

Sign-up, password reset UI (use the dashboard), realtime subscriptions, mobile layout beyond "usable on an iPad in landscape", grouping or hierarchy of keywords, anything about the iOS app, any server component, i18n, dark mode.

## 10. Project layout

```
builder/
  .env.example
  index.html
  package.json
  src/
    main.tsx
    App.tsx              view switch, header
    supabase.ts          client from env
    types.ts             section 5
    auth/SessionProvider.tsx
    views/SignIn.tsx
    views/Tag.tsx        + components/PassageCard.tsx, KeywordInput.tsx, Comments.tsx
    views/Keywords.tsx
    views/Agreement.tsx
    views/Admin.tsx
    lib/keywords.ts      find-or-create, typeahead query
    lib/fetchAll.ts      paged, count-verified reads (section 4)
    lib/exportFile.ts    build, verify, and parse the export
    lib/toast.tsx
```

## 11. Running and deploying

Local: `npm install`, copy `.env.example` to `.env.local` and fill it, `npm run dev`. Vite's dev server on localhost is a permitted redirect for Supabase Auth only if added under Authentication → URL Configuration; email/password sign-in without redirects does not need it.

Production build: `npm run build` writes static files to `dist/`. Because there is no router, the site is a single `index.html` plus assets and needs no server rewrite rules. Deploy by copying `dist/` to the DreamHost site `getwisdom.ivygulch.com`, created 2026-12-13 on the shared server under the existing `ivygulch` user (key-based SSH works from Doug's Mac). Provide this as an npm script named `deploy` that builds first:

```
rsync -av --delete --exclude .dh-diag dist/ ivygulch@ivygulch.com:getwisdom.ivygulch.com/
```

The exclude keeps a DreamHost diagnostic symlink that lives in the site directory. Set `https://getwisdom.ivygulch.com` as the Site URL under Supabase Authentication → URL Configuration.

## 12. First-run setup (done by hand, once)

1. In the Supabase dashboard create the taggers' accounts with passwords, auto-confirmed.
2. Sign in once with Doug's account so the trigger creates the `app_user` row, then in the SQL editor:
   ```sql
   update public.app_user set role = 'admin'
   where id = (select id from auth.users where email = '<doug's email>');
   ```
3. Set display names in the Admin view or by SQL.

## 13. Development loop

On disposable data only, while the reset is unlocked:

1. Change the app.
2. In the Admin view press Reset, or in the SQL editor run `select public.reset_builder();`.
3. With two accounts, tag chapter 10 in pass 1 and mark passages reviewed; take a snapshot; switch to pass 2, comment, merge in the Keywords view, read the overlap in Agreement.
4. Export, Reset, Restore, and confirm the counts match.
5. Evaluate; repeat.

When this loop has done its job, press Lock reset once. From then on the data is real, exports are the backup, and the reset refuses to run.

## 14. Acceptance

The core check is two collaborators carrying one chapter from first tag to restored export.

- Sign in and out works; a wrong password shows a message.
- Chapter list shows 31 chapters; chapter 10 shows 1 grey superscription row and 31 tagged cards, with 10:4–5 as one card.
- Typing `honey` on a sense row in 24:13–14 and pressing Enter creates the keyword and a ref; typing `Honey` on another passage attaches the same keyword, not a second one.
- Removing a chip deletes only the ref; the keyword remains in the Keywords view with its count reduced.
- Marking a passage reviewed moves the chapter's reviewed figure and not its started figure; attaching a keyword does the reverse.
- In pass 1 a second tagger's refs are not visible on the Tag view; in pass 2 they are.
- Two taggers attach `restraint` and `self-control` to the same passage, one of them with different relations, and comment on the keyword and on a ref. The merge dialog shows the counts and names the relation conflict. After the merge the refs have moved, duplicates have collapsed, both comments are visible on the surviving keyword and ref, and the old keyword's log shows the merge.
- An editor who is not an admin can take a snapshot from the Agreement view; a tagger cannot. A snapshot taken before that merge still shows both keywords in the Agreement view when chosen as the source.
- The overlap figure is labeled Keyword overlap with its source and pass filter, and changes when the filter changes.
- A tagger sees no Rename, Merge, Delete, Admin, Reset, or Restore controls.
- With more than 1,000 refs in the database (generate them with a script against a disposable reset), the Keywords view's counts are correct and the export's `counts.refs` equals `select count(*) from passage_keyword_ref`.
- Export, then Reset, then Restore the file: every count returned matches the file, and the Tag, Keywords, and Agreement views show what they showed before.
- Reset empties keywords, refs, comments, reviews, snapshots, and logs; passages and users remain. After Lock reset the Reset control is gone and a direct call is refused.
- `npm run build` succeeds with no type errors and the built site works when served from a plain static directory.
