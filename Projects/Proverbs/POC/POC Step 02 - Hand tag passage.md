---
type: note
project: Proverbs
status: superseded
created: 2026-12-12
updated: 2026-12-13
---

# POC Step 02 — Hand tag passages

> Superseded in scope 2026-12-13 (ISA Decision 2026-12-13): round 1 is a whole-book keyword pass in the builder, with no axes, no slice, and no spreadsheet. The slice and the axis columns below are no longer the plan. The suggested tag list is kept as a held-out check for the grouping round, not as a seed for round 1.

Step 2 of [[_POC MOC|the POC plan]]: tag chapters 3 and 10 of Proverbs, plus every passage the twenty scenarios in [[POC Step 01 - Sample scenarios]] reach elsewhere in the book, in a spreadsheet using the BSB text. The suggested tag list below is pulled from the scenarios, so the fixture starts with the vocabulary the step 3 retrieval test will query. Values the tagger adds while reading are expected; the point of the list is a shared starting vocabulary, not a closed one.

## The slice

- **Chapter 10** — 32 two-line sayings, mostly antithetical pairs; each verse is likely its own passage.
- **Chapter 3** — discourse; passages span several verses (3:5–7, 3:9–10, 3:11–12, 3:27–28, 3:29–30, 3:31–32).
- **Scenario-reached passages outside the slice** (from scenarios 11–20; references are from memory and must be checked against the BSB): 4:1–4, 6:1–5, 9:7–8, 11:15, 12:25, 13:22, 14:10, 14:13, 14:29, 15:1, 15:17, 15:18, 15:22, 15:27, 16:14, 16:32, 17:1, 17:14, 17:18, 17:23, 18:16, 19:2, 19:11, 20:7, 20:18, 21:5, 21:14, 22:6, 22:11, 22:26–27, 23:9, 25:15, 25:20, 26:4–5, 26:28, 27:6, 28:23, 29:5, 29:9, 29:11.

Text comes from the BSB USFM download (see [[BSB Download Formats]]), copied verse by verse. Columns, link-weight placeholder rule, and done criteria are in [[_POC MOC#2. Hand-tag a slice of the book|the POC plan]] and are not repeated here.

## Suggested tag list

One table per user-facing axis. **Uses** is how many of the twenty scenarios expect the value, with the scenario numbers. Values marked `*` were needed by a scenario but are not in the draft [[Categorization Scheme]]. Values listed under **in the scheme, unused by any scenario** are available to the tagger but will not be exercised by the step 3 test.

### Situation

| Value | Uses | Scenarios |
|---|---|---|
| a decision under pressure | 3 | 2, 7, 19 |
| being wronged | 2 | 9, 10 |
| conflict with a neighbor | 1 | 5 |
| prosperity | 1 | 8 |
| lending money | 1 | 11 |
| facing a powerful person | 1 | 12 |
| being flattered | 1 | 13 |
| grief | 1 | 16 |
| paying what is owed `*` | 1 | 1 |
| a setback `*` | 1 | 3 |
| a conversation I regret `*` | 1 | 4 |
| work I avoided `*` | 1 | 6 |
| conflict with family `*` | 1 | 14 |
| constant arguing `*` | 1 | 15 |
| being provoked `*` | 1 | 17 |
| offered a bribe `*` | 1 | 18 |
| passing something on `*` | 1 | 20 |

In the scheme, unused by any scenario: correcting a child, poverty.

Merge candidates raised in step 1, to settle while tagging: being provoked into conflict with a neighbor; constant arguing into conflict with family; offered a bribe into a decision under pressure or into a keyword (bribe). Nine of seventeen Situation values are new, which is the strongest sign so far that the draft Situation list is too short or that Situation wants to be free keywords rather than a fixed axis.

### Attitude

| Value | Uses | Scenarios |
|---|---|---|
| anger | 5 | 5, 9, 12, 14, 17 |
| fear | 5 | 9, 11, 12, 16, 20 |
| impatience | 5 | 3, 4, 14, 15, 19 |
| pride | 4 | 3, 7, 13, 17 |
| greed | 3 | 1, 2, 18 |
| humility | 1 | 7 |
| gratitude | 1 | 8 |
| envy | 1 | 10 |
| contentment | 1 | 15 |

All nine draft values are used; no new values were needed. Scenario 6 carries no Attitude.

### Characteristic

| Value | Uses | Scenarios |
|---|---|---|
| speaks carefully | 4 | 4, 9, 12, 17 |
| honesty | 4 | 1, 2, 10, 18 |
| manages resources | 4 | 1, 8, 11, 18 |
| exercises self-control | 3 | 12, 14, 17 |
| walks in healthy relationships | 3 | 5, 15, 16 |
| trusts in God | 3 | 7, 8, 20 |
| seeks good counsel | 3 | 7, 13, 19 |
| keeps balance | 2 | 11, 15 |
| diligence | 2 | 6, 19 |
| laziness | 1 | 6 |
| teachability | 1 | 3 |

In the scheme, unused by any scenario: discretion. All seven Wisdom Deck traits are used. Opposites appear only once (laziness, against diligence); decide while tagging whether opposites are their own values or the same value with a polarity, since chapter 10's antithetical pairs will force the question on nearly every verse.

### Result

| Value | Uses | Scenarios |
|---|---|---|
| strife | 4 | 4, 5, 14, 15 |
| shame | 3 | 4, 6, 9 |
| security | 3 | 2, 8, 10 |
| ruin | 3 | 2, 10, 18 |
| peace | 2 | 5, 15 |
| poverty | 2 | 6, 19 |
| honor | 1 | 14 |
| long life | 1 | 20 |

In the scheme, unused by any scenario: favor. Twelve of twenty scenarios carry a Result; Result is more a property of the passage than of the user's scenario, so expect it to be tagged on most passages and queried on few.

### Domain

| Value | Uses | Scenarios |
|---|---|---|
| money and work | 8 | 1, 2, 6, 8, 10, 11, 18, 19 |
| speech | 6 | 4, 9, 12, 13, 14, 17 |
| family | 4 | 11, 14, 15, 20 |
| learning and instruction | 3 | 3, 7, 20 |
| justice | 3 | 5, 10, 18 |
| friendship | 2 | 13, 16 |
| the fear of the Lord | 1 | 8 |
| leadership and rulers | 1 | 12 |
| the body | 1 | 16 |

In the scheme, unused by any scenario: food and drink. Every scenario carries a Domain, and money and work plus speech cover fourteen of twenty. Watch for Domain and Situation wanting to collapse: lending money, paying what is owed, and offered a bribe are all money and work, and a conversation I regret and being provoked are both speech.

### Role

| Value | Uses | Scenarios |
|---|---|---|
| friend | 4 | 1, 11, 13, 16 |
| neighbor | 2 | 1, 5 |
| son | 2 | 3, 20 |
| the scoffer | 2 | 9, 17 |
| the sluggard | 1 | 6 |
| king | 1 | 12 |
| parent | 1 | 20 |

In the scheme, unused by any scenario: servant, wife, the poor, the rich. Eleven of twenty scenarios carry a Role. Role mixes who is addressed (son, parent) with who is described (the scoffer, the sluggard); record which sense each tagged value takes, since the two may need to be separate columns.

### Form (builder-only, not a tag)

antithetical pair, better-than saying, numerical saying, instruction, warning, observation. Fill for every passage; it never reaches the user (ISA Decision 2026-11-03).

## Expected hits to preserve

The step 3 test checks whether these passages come back for their scenario. Tag them with the scenario's values in mind, but tag the passage for what it says, not for what the scenario wants; a mismatch here is a finding, not an error to tag around.

| Scenario | Passages in the slice |
|---|---|
| 1 | 3:27–28 |
| 2 | 10:2, 10:9, 10:16 |
| 3 | 3:11–12, 10:17 |
| 4 | 10:19, 10:14, 10:20–21 |
| 5 | 3:29–30, 10:12 |
| 6 | 10:4–5, 10:26 |
| 7 | 3:5–7, 3:13–14 |
| 8 | 3:9–10, 10:22 |
| 9 | 10:18, 10:11, 10:31–32 |
| 10 | 3:31–32, 10:2–3, 10:28 |

## Record as you go

- Count of values per axis at the end, split into draft, scenario-added, and tagger-added.
- Passages carrying more than one axis; passages carrying none beyond Domain.
- Every place Domain and Situation wanted to be one axis.
- Tag names that needed a short form to fit a card.
- Time per passage, for the 915-verse estimate.
- Scenario-reached references that turned out wrong against the BSB text.

## Related

- [[_POC MOC|POC plan]] — step 2 columns, link-weight rule, done criteria; step 3 uses the fixture
- [[POC Step 01 - Sample scenarios]] — the twenty scenarios this tag list is drawn from
- [[Categorization Scheme]] — the draft axes and values
- [[BSB Download Formats]] — where the text comes from
