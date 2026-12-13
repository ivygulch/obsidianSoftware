---
type: plan
project: Proverbs
status: proposed
created: 2026-11-03
updated: 2026-12-13
---

# Get Wisdom — Plan to a POC

Proposed 2026-11-03 in answer to "should the first step be a POC with all the screens and minimal behavior, for target users?" The answer is no: the product is the curated index, and nothing in the vault yet shows that the index returns satisfying passages for real scenarios. A nine-screen POC tests the shell before the thing inside it exists. The steps below put the data first and reach the full-screen POC as step 6. **Revised 2026-12-13** (ISA Decision 2026-12-13): the builder comes first, round 1 covers the whole book with keywords rather than a slice with axes, and every test runs as a query against the builder's data rather than on paper. Steps 1 to 3 are the Exploration Plan's Phase 2 scheme test, which was never run, reshaped around the primary use case decided 2026-11-02 (a scenario is several tags across axes, ISC-44). Intent stays in [[Ideal State]]; this note is sequencing only.

## The steps

| # | Step | Needs code | Produces | Gate |
|---|---|---|---|---|
| 1 | Write 20 real scenarios | No | The test set for every later step | — |
| 2 | Keyword round over the whole book, in the builder | Builder web app on Supabase (schema live, app specified) | 611 snippets with real BSB text, each carrying agreed keywords and sense words from two or more taggers | Taggers agree the set is complete; first-pass agreement measured |
| 3 | Run the retrieval test as queries | Export from the builder | Scores for 20 scenarios under ISC-44 banding | Fewer than 12 of 20 satisfying is a stop |
| 4 | Pick one register and one composition pattern | No | A decision in the Design note | — |
| 5 | Thin prototype of the primary path | Throwaway SwiftUI | Composer, results, passage, one link hop, on the fixture; three to five target users | Do they compose multi-tag scenarios, does the top band satisfy, do they follow a link |
| 6 | Full-screen POC with minimal behavior | Throwaway or scaffold | Trail tree, sessions list, context groups, settings, onboarding | Hide versus dim; tree as surface versus panel; cloud density at full tag count |
| 7 | Curated schema and app scaffold | Production | Curated SQLite schema, cloud JSON format, export from the builder, app scaffold | Vocabulary has stopped moving |

### 1. Write 20 real scenarios

Doug's own, since the first user the curated layer has to satisfy is Doug. Each is one sentence the way a user would say it, plus the tags Doug would expect it to need, across axes. Ten should be answerable from the chapters tagged in step 2 and ten should not, to catch false hits (from the Exploration Plan). Cost: about an hour.

Suggested starting set: [[POC Step 01 - Sample scenarios]]. Template, one row per scenario:

| # | Scenario, as a user would say it | Expected tags (axis: value) | Answerable from the slice? | Passages I already know should appear |
|---|---|---|---|---|
| 1 | | | yes / no | |

### 2. Keyword round over the whole book, in the builder

Revised 2026-12-13. All 611 tagged snippets, not a slice; boundaries are frozen in [[POC Step 02 - Passage boundaries]] and carried as data in `POC/Data/passages.csv` and `passages.json`. The work happens in a simple web app over Supabase, the builder store decided 2026-10-27, so that two or more taggers can work the same text.

Round 1 attaches keywords only: passage words (the text's own vocabulary: honey, sluggard, gate) and sense words (what the passage is about: moderation, procrastination). No axes, no weights, no Form, no clustering. Each ref records which tagger attached it, which pass, and whether it is a passage word or a sense word. Keywords are unique case-insensitively, entered with typeahead against the existing list so synonyms are seen before they are coined.

Passes: the first pass is independent, each tagger blind to the others, so agreement can be measured. Later passes are shared: add, remove, merge, and comment on each other's refs until the group agrees the set. Merges rewrite refs and are an editor action (the admin, editor, tagger roles decided 2026-10-27). Change logs on keywords and refs are a development record, written by triggers, not an app feature.

Schema agreed and applied 2026-12-13 to the Supabase project GetWisdom (ref `fbsxmiylqcoseyhulhsc`, org Ivy Gulch LLC). The SQL lives in the app's repo, [ivygulch/getwisdom-builder](https://github.com/ivygulch/getwisdom-builder), under `supabase/migrations/` (moved out of the vault 2026-12-13; the repo is the source): `0001_schema.sql` (tables, triggers, `merge_keyword`, the `passage_keyword_agreement` view, RLS), `0002_passages_seed.sql` (617 passage rows, loaded), `0003_reset_builder.sql` (`reset_builder()` empties everything but passages and users, for the development loop), `0004_function_grants.sql` (advisor follow-up), `0005_review_followup.sql` (after the Codex review of the spec: per-pass reviewed markers, ref snapshots, a merge that keeps comments and reports relation conflicts, a lock on the reset, and restore from an export). All five are applied to the live project as of 2026-12-13; `0005` was exercised end to end in a rolled-back transaction. Tables: `passage` as in the data files; `keyword` (id, keyword, who coined it); `keyword_change_log` (no foreign key so the note outlives a merged keyword); `passage_keyword_ref` (passage, keyword, user, relation, pass; unique on passage, keyword, user); `passage_keyword_ref_change_log`; `comment` (target type, target id, user, body). Grouping, when it comes, is its own table and does not change round 1. The web app is specified in [`spec.md`](https://github.com/ivygulch/getwisdom-builder/blob/main/spec.md) in the same repo, written for a one-shot build ([[Projects/Proverbs/POC/Builder/spec|pointer note]]); development loop: change the app, reset, tag chapter 10 in two passes, evaluate.

The suggested tag list in [[POC Step 02 - Hand tag passage]] is held back as a check for round 2, not used as a seed.

Record as you go: time per chapter per tagger; keywords coined per chapter; first-pass agreement per chapter (keywords both attached over keywords either attached); passages where the taggers' sense words disagree in kind, not just wording.

Done when: every tagged snippet carries at least one passage word and one sense word from each tagger, the shared passes have no open comments, and the first-pass agreement number is written down.

### 3. Run the retrieval test as queries

Export the builder's data to the local SQLite layout in `POC/Data`. For each of the 20 scenarios, choose the keywords a user would reach for and query: passages carrying every keyword first, then the ones carrying some, the banding ISC-44 fixes. Score each scenario: a satisfying passage in the top five, a weak one, or nothing. The blind re-tag of the original plan is replaced by the independent first pass in step 2, which gives the agreement number directly.

Stop criteria, from the Exploration Plan: fewer than 12 of 20 scenarios satisfying; first-pass agreement under about 70 percent. Either means the differentiator does not hold and the idea reduces to a topical reader, which already exists at small scale. The axis-count criterion waits for the grouping round, since round 1 has no axes.

Also record: how many scenarios were mostly full matches and how many were mostly partials. This decides step 4.

### 4. Pick one register and one composition pattern

From [[Design Explorations v1 — Rationale]], whose own closing note asks for this choice: one of the A, B, C registers (or named pieces from each) and one of the D1 to D3 composition patterns. Step 3 informs it: if results are mostly full matches, the results screen carries the weight and D4's "why it matched" view matters most; if mostly partials, the composer and its suggestions (ISC-45) carry the weight. Record the choice as a dated entry in [[Projects/Proverbs/Design Explorations/Design]].

### 5. Thin prototype of the primary path

Composer, results, passage, one link hop. Nothing else: no sessions, no groups, no settings, no onboarding. A throwaway SwiftUI app reading the builder's export. One register. Real BSB text. Claude writes it under Doug's direction, per the working mode in [[Projects/Proverbs/Design Explorations/Design]].

Put it in front of three to five target users who know the book. Watch for, without prompting: do they compose a scenario from more than one tag; does the top band satisfy them; do they follow a link from a passage. Each session produces a filled copy of the step 1 table with the user's own scenarios, which grows the test set.

This is the first user test worth running. It does not answer ordering within bands or link weighting; those wait for the real index.

### 6. Full-screen POC with minimal behavior

The nine surfaces the ISA implies: cloud, composer, results, passage, trail tree, sessions list, context groups, settings (override filter, suggestions on or off, reminders, reset onboarding), onboarding. Minimal behavior on each, built on what step 5 showed. Either extend the throwaway or build on the real scaffold; the choice depends on whether the vocabulary from step 2 has stopped moving.

The questions this POC exists to settle, from the v1 rationale's unsettled list: hide versus dim in the cloud (ISC-10 as written forbids hiding); tree as surface versus panel; whether the cloud survives the full tag count. The last needs the full vocabulary, which may mean tagging more chapters first or synthesizing a plausible full tag list from the slice.

### 7. Curated schema and app scaffold

Turn the builder's agreed data into the curated SQLite schema and the cloud JSON export format already decided in [[Projects/Proverbs/Design Explorations/Design]], with the export as a repeatable step from Supabase. The builder's authoring surface for keywords exists from step 2; what remains here is the grouping round's surface, links, and groups, against a vocabulary that has stopped moving. The Builder ISA is still at the drafting stage. Scaffold the production app (TCA26, SQLiteData, iOS 27, two packages, three targets) once the schema exists. The data-level ISC tests (1 to 8, 41 to 44) run against the produced file.

## What this plan does not decide

- Which version ships in the first release (BSB is the development text).
- Link weighting and ordering within result bands; both wait for the real index.
- Whether "save as context group" belongs on the results screen (raised by the v1 rationale; not in the ISA).
- Anything marked later in the ISA: situation-to-tags, curated updates, commentary layer.

## Related

- [[Ideal State]] — source of truth; ISC-44 to 46 are the criteria this plan tests first
- [[Get Wisdom Design Document]] — snapshot of decisions and open questions
- [[Design Explorations v1 — Rationale]] — the register and composition alternatives step 4 chooses between
- [[Exploration Plan]] — Phase 2 and 3, which steps 1 to 3 and 7 descend from
- [[Categorization Scheme]] — the axes the fixture columns follow
- [[Projects/Proverbs/Design Explorations/Design]] — working mode, scaffold, and data decisions
