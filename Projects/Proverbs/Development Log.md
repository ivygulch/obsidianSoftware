---
created: 2026-12-13
updated: 2026-12-13
---

# Proverbs — Development Log

Working title Get Wisdom. Planning ran 2026-10-26 to 2026-11-03 and is recorded in [[Ideal State]] and [[_POC MOC]]; no code existed before this log starts. Builder web app repo: [ivygulch/getwisdom-builder](https://github.com/ivygulch/getwisdom-builder), cloned at `~/ivygulch/software/getwisdom-builder`. Builder store: Supabase project GetWisdom (ref `fbsxmiylqcoseyhulhsc`). Honest status at the end of the first entry: database and spec ready, app not yet built.

## 2026-12-13

Resumed after a pause since 2026-11-03. Vault commits `ceb69cb`, `a702e1c`, `2a6a756`, `cb22a19`; repo commits `b74ae89`, `13264b4`, `d7fae47`.

- **Direction changed: builder first, bottom-up.** Instead of hand-tagging a slice against the draft axes, tag the whole book with keywords and free associations, then decide how to cluster later (and not assume parent-child). Paper versions of the tests dropped; the work happens in tools. Recorded as a dated Decision in [[Ideal State]]. A tag list pulled from the Step 01 scenarios ([[POC Step 02 - Hand tag passage]]) is superseded and held back as a check for the grouping round.
- **Passage boundaries frozen for all 915 verses.** 617 rows: 611 tagged snippets (505 one-verse, 106 multi-verse), 5 superscriptions, 1 front-matter unit; 4 split verses; 15 rows marked as judgment calls. 26:4–5, 25:2–3, and 10:4–5 merged by decision. Rules and every exception in [[POC Step 02 - Passage boundaries]]; data in `POC/Data/passages.csv` and `passages.json` with UUID v5 ids that stay stable while a boundary is unchanged. Script-verified: every verse in exactly one row, rows concatenate back to the BSB text.
- **Schema settled by iteration.** A local SQLite build was made and dropped the same day. Final shape: keyword, per-tagger refs with `relation` (passage word or sense word) and `pass`, comments, trigger-written change logs kept as a development record only. No status field, no clustering in round 1.
- **Multi-tagger process on Supabase.** Two or more cooperating taggers, a blind first pass, then shared passes with add, remove, merge, and comment. Project GetWisdom created under Ivy Gulch LLC; five migrations applied; 617 passages loaded and count-checked. `reset_builder()` supports the loop of change the app, reset, tag chapter 10 in two passes, evaluate.
- **Web app spec written for a one-shot build.** Vite, React, TypeScript, Tailwind, supabase-js, no router, no server. Views: Tag, Keywords, Agreement, Admin.
- **Two reviews, both acted on.** [[codex-POC01-spec-review|Codex]] found the export would truncate silently at Supabase's 1,000-row limit, that merges orphaned comments and hid relation conflicts, that "agreement" was mislabeled, and that started is not reviewed. Migration `0005` and a spec revision added count-verified paged reads, export and restore, a merge preview that keeps the discussion, per-pass reviewed markers, ref snapshots, and a one-way lock on the reset. `0005` was exercised end to end in a rolled-back transaction. [[grokbot-POC01-spec-review|Grok Bot]] then caught that editors could not reach the snapshot control; fixed in the spec.
- **Hosting.** `getwisdom.ivygulch.com` created on the existing DreamHost shared server under the `ivygulch` user; HTTPS live; key-based SSH confirmed; deploy is one rsync. DreamHost has no official MCP server yet.
- **Repo.** `ivygulch/getwisdom-builder` created and seeded with the spec, migrations, both reviews, a `CLAUDE.md` of build guardrails, and the one-shot prompt. The repo is now the source for the spec and SQL; the vault keeps a [[Projects/Proverbs/POC/Builder/spec|pointer note]]. Repo naming scheme chosen: `getwisdom-builder`, `-ios`, `-android`, `-web`, and `-data` for the curated export when one exists.
- **Ready to build.** Three test accounts (admin, editor, tagger) and `.env.local` are in place.

### Open after today

- Run the one-shot build and review its acceptance report. The case above 1,000 refs needs generated data loaded through the SQL editor.
- ~~Set the Site URL in Supabase Auth to the subdomain before first deploy.~~ Done 2026-12-13: Site URL is `https://getwisdom.ivygulch.com` (was `http://localhost:3000`). No redirect URLs are configured; email and password sign-in does not need them.
- Press Lock reset when disposable-data testing ends and real tagging begins.
- From the Codex review, not yet addressed in the plan or the ISA: the 70 percent agreement stop criterion in step 3 now disagrees with the spec; ordering within result bands is undefined; fresh scenarios from people who did not build the index; the Builder Ideal State is still a template, the Design note still describes a native builder, and ISC-5 conflicts with the six untagged records.
