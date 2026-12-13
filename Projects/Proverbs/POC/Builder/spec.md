# Get Wisdom Builder — keyword round web app

Spec for the initial version. Written 2026-12-13 to be handed to a coding agent as a single prompt together with the SQL files in `../Data/supabase/`. Build intent lives in the project's Ideal State note; this document is the build order for one tool.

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

Project: GetWisdom, ref `fbsxmiylqcoseyhulhsc`, URL `https://fbsxmiylqcoseyhulhsc.supabase.co`. The schema is in `../Data/supabase/0001_schema.sql`; read it before writing any query. Summary:

| Table | Purpose | Who writes |
|---|---|---|
| `passage` | 617 rows, the frozen text. 611 have `tagged = true`; the rest are superscriptions and front matter. Sort on `(chapter, start_verse, start_part)`, never on `id`. | Nobody from the app |
| `app_user` | One row per auth user, created by trigger on sign-up. `display_name`, `role`. | Admin changes role; user may change own `display_name` |
| `keyword` | `keyword` text, `created_by`. Unique on `lower(btrim(keyword))`. | Any signed-in user inserts; editor and admin update or delete |
| `passage_keyword_ref` | One tagger attaching one keyword to one passage. `relation` is `'passage'` (the text's own word) or `'sense'` (what it is about). `pass` is the tagging pass number. Unique on `(passage_id, keyword_id, user_id)`. | Owner; editor and admin for anyone's |
| `comment` | `target_type` in `passage`, `keyword`, `ref`; `target_id`; `body`; `resolved_at`. | Owner inserts; owner, editor, admin update; owner and admin delete |
| `keyword_change_log`, `passage_keyword_ref_change_log` | Written by triggers. Read-only for the app, shown in the keyword detail. | Triggers |

View `passage_keyword_agreement`: per passage and keyword, `tagger_count`, `user_ids`, `relations`. Already ordered by passage then keyword.

RPC functions, called with `supabase.rpc(...)`:

- `merge_keyword(from_id uuid, into_id uuid)`: editor or admin. Re-points refs, drops duplicates, deletes the old keyword, logs both sides.
- `reset_builder()`: admin. Empties keyword, refs, comments, and both logs. Keeps passages and users. Development use only.

Row-level security is on for every table. Every read requires a signed-in user. The "blind first pass" (section 7) is a presentation rule in the app, not enforced by the database.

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
```

## 6. Views

Header on every view after sign-in: app name, view switch (Tag, Keywords, Agreement, Admin when admin), the current pass selector (section 7), the user's display name and role, sign out.

### 6.1 Sign in

Email and password. On success load the `app_user` row; if it is missing (should not happen; the trigger creates it) show an error and sign out. Remember the session with the Supabase client's default persistence.

### 6.2 Tag

The working view. Left: chapter list 1 to 31, each with "mine / total" where mine is the number of tagged passages in that chapter carrying at least one of the current user's refs and total is the chapter's tagged passage count. Click selects the chapter. Remember the last chapter in `localStorage`.

Right: the selected chapter's passages in order, every row including untagged superscriptions and front matter. Untagged rows render as plain grey context text with no controls.

Each tagged passage is a card:

- Reference in bold. If `confidence` is `'judgment'`, a small marker that reveals `boundary_note` on hover or tap.
- The text.
- Two keyword rows, labeled **Passage words** and **Sense words**. Each row shows the current user's refs of that relation as chips, then an input.
- The input offers typeahead over all existing keywords, case-insensitive substring match, ranked exact-prefix first, at most eight suggestions. Enter or clicking a suggestion adds a ref with the row's relation and the current pass. Enter on text that matches no existing keyword creates the keyword, then the ref. Escape clears. The input stays focused after adding so several words can be entered in a row.
- A chip has an × that deletes the ref. Deleting a ref never deletes the keyword.
- Adding a keyword the user already attached to this passage with the other relation fails on the unique constraint; show "already attached as a passage word" (or sense word) rather than the raw error.
- Other taggers' refs for the passage appear below the user's rows, grouped by tagger display name, as read-only chips with the relation shown by style, **only when the current pass is 2 or higher** (section 7). An editor or admin sees an × on these chips as well.
- A comments control showing the count of unresolved comments on the passage. Expands to a thread: author, time, body, a resolve button on each (own, or any for editor and admin), and a box to add one. Comments on a ref open from the chip's context menu and use `target_type = 'ref'`.

Keyboard: Enter adds; Tab moves from the passage-word input to the sense-word input to the next card's passage-word input. No other shortcuts in this version.

Writes are optimistic only for chip removal; everything else refetches the chapter's refs after the write. Fetch refs for one chapter at a time by joining through passage ids, not the whole table.

### 6.3 Keywords

A table of every keyword: text, ref count, distinct passage count, who coined it, created date. Search box filters by substring. Sort by text or by ref count. Click a row to open its detail panel:

- The passages it is attached to, as reference links that switch to the Tag view at that chapter.
- Its change log entries, newest first.
- Its comments thread, same control as on passages.
- Editor and admin controls: **Rename** (inline edit; the unique index may reject it, show the message), **Merge into…** (typeahead to pick the target keyword, confirm dialog naming both words and the ref count that moves, then `rpc('merge_keyword')`), **Delete** (only enabled when the ref count is zero; the foreign key blocks it otherwise).

### 6.4 Agreement

Per chapter, read from `passage_keyword_agreement` filtered to that chapter's passage ids. Two sections:

- **Shared**: rows with `tagger_count ≥ 2`, grouped by passage.
- **Single**: rows with `tagger_count = 1`, grouped by passage, with the tagger's name.

Above them, one number per pair of taggers who both have refs in the chapter: keywords both attached ÷ keywords either attached, computed over all passages in the chapter from the agreement rows. Show as a percentage with the two names. This is the first-pass agreement figure the plan asks for; it is read, not stored.

### 6.5 Admin (admin only)

- Users: table of `app_user` with a role dropdown per row. Changing it updates the row.
- Export: a button that downloads one JSON file containing all keywords, all refs, all comments, and the user list (ids and display names), fetched fresh. File name `getwisdom-builder-YYYY-MM-DD.json`.
- Reset: a button that opens a dialog requiring the word `reset` to be typed, then calls `rpc('reset_builder')`. Visually set apart as destructive. Development use only.

## 7. Passes

The pass is a per-user, per-device setting in the header, an integer starting at 1, stored in `localStorage`. New refs carry the current pass. Pass 1 is the blind pass: the Tag view hides other taggers' refs. From pass 2 the Tag view shows them. The Keywords and Agreement views always show everything. Nothing stops a user from switching the selector; the convention is enforced by the group, not the app.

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

1. Change the app.
2. In the Admin view press Reset, or in the SQL editor run `select public.reset_builder();`.
3. Open chapter 10 and tag it in pass 1, switch to pass 2 and tag again, use the Keywords view to merge, use Agreement to read the numbers.
4. Evaluate; repeat.

## 14. Acceptance

- Sign in and out works; a wrong password shows a message.
- Chapter list shows 31 chapters; chapter 10 shows 1 grey superscription row and 31 tagged cards, with 10:4–5 as one card.
- Typing `honey` on a sense row in 24:13–14 and pressing Enter creates the keyword and a ref; typing `Honey` on another passage attaches the same keyword, not a second one.
- Removing a chip deletes only the ref; the keyword remains in the Keywords view with its count reduced.
- In pass 1 a second tagger's refs are not visible on the Tag view; in pass 2 they are.
- An editor can merge two keywords; refs move, duplicates collapse, the old keyword is gone, and its log shows the merge.
- A tagger sees no Rename, Merge, Delete, Admin, or Reset controls.
- Agreement shows a percentage for the pair once both have tagged chapter 10.
- Export downloads a JSON file with the four collections.
- Reset empties keywords, refs, comments, and logs; passages and users remain.
- `npm run build` succeeds with no type errors and the built site works when served from a plain static directory.
