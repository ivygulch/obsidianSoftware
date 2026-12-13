---
type: note
project: Proverbs
status: draft
created: 2026-12-13
updated: 2026-12-13
text: BSB
---

# POC Step 02 — Passage boundaries

The 915 verses of Proverbs broken into snippets, where a snippet is one proverb or one unit of counsel a user would read whole. The default is one verse, one snippet. This note lists every exception to that default, read against the BSB text (bereanbible.com `bsb.txt`, downloaded 2026-12-12). Boundaries follow the sense of the text; where a unit could reasonably be cut differently, the row is marked **judgment** and the alternative is given. Nothing here is final: merge or split while tagging and record the change.

## Rules applied

- A snippet is the smallest span that stands as counsel on its own. A reason clause ("for…", "lest…", "then…") stays with the admonition it supports.
- Two sayings on one theme stay separate and are joined by an editorial link, not merged (11:10–11, 16:10–15, 10:20–21, 18:6–7, 26:13–16). Three pairs are merged by decision on 2026-12-13 because each reads as one counsel: 10:4–5, 25:2–3, 26:4–5. 30:11–14 is one saying, the four "generation" lines together.
- Superscriptions are rows in the sheet, so the text is complete, but are never tagged and never surface as counsel. Where a superscription shares a verse with a saying, the verse splits (10:1, 24:23, 30:1).
- The BSB verse division itself creates one split inside a saying: 25:7 ends one proverb and begins the next.
- Numerical sayings (6:16–19, 30:15–31) are one snippet each, title line included.
- Long speeches in chapters 1–9 are cut at their turns of thought, not at a fixed length. Three units stay long because no part of them is counsel alone (1:20–33, 7:6–23, 31:10–31).

## Counts

| | |
|---|---|
| Verses | 915 |
| One-verse snippets | 505 (504 whole verses plus 10:1b) |
| Multi-verse snippets | 106 |
| Snippets starting mid-verse | 3 (25:7b–8, 30:1b–4, and 10:1b counted above) |
| Superscription rows, untagged | 5 (10:1a, 24:23a, 25:1, 30:1a, 31:1); the book's title 1:1 sits inside the 1:1–6 front-matter unit |
| Tagged snippets | 611 |
| Rows in the sheet | 617 |
| Exceptions listed | 112, of which 15 marked judgment |

Chapters 10:1–22:16 and 25–29 are almost entirely one-to-one: 15 exceptions in 513 verses, and five of those are the chapter 25 superscription and the 25:2–10 cluster. Chapters 1–9 are almost entirely multi-verse: 256 verses in 60 units (the 1:7, 3:33–35, 4:23–24, and 9:12 singles are the only one-verse snippets).

## Data files

The same breakdown lives as `Projects/Proverbs/POC/Data/passages.csv` (flat, opens in Numbers or imports to SQLite) and `passages.json` (same rows under a `passages` key with source metadata). Columns: `passage_id` (a UUID string; v5 in a fixed namespace of `BSB:` plus the structural span such as `BSB:25.07b-08`, so it is stable across regeneration while the boundary is unchanged, and changes when the boundary does), `reference`, `chapter`, `start_verse`, `start_part`, `end_verse`, `end_part`, `verse_count`, `kind` (snippet, superscription, front matter), `boundary` (one verse, multi-verse, part of verse, multi-verse partial), `confidence`, `tagged`, `boundary_note`, `text`. Every verse appears in exactly one row and the rows concatenate back to the full BSB text of the book; a script checks both.

The same 617 rows are loaded into the `passage` table of the Supabase project GetWisdom (ref `fbsxmiylqcoseyhulhsc`) by [`supabase/migrations/0002_passages_seed.sql`](https://github.com/ivygulch/getwisdom-builder/blob/main/supabase/migrations/0002_passages_seed.sql) in the getwisdom-builder repo, an idempotent insert generated from `passages.csv`. The app never edits passages; a boundary change means regenerating the data files and the seed, and the UUID of any passage whose span changed.

## Exceptions


### Chapters 1–9: the lectures

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 1:1–6 | front matter | firm | Title (1:1) and purpose statement (1:2–6). One unit, not counsel; probably untagged, or 1:1 as superscription plus 1:2–6 as the book's own statement of intent. |
| 1:8–9 | multi-verse | firm | Listen to father's instruction; 1:9 is the reason. |
| 1:10–19 | multi-verse | firm | The gang's invitation and its end. The sentence runs from 1:14 into 1:15, so a split at 1:14/15 is not available. |
| 1:20–33 | multi-verse | judgment | Wisdom's first public speech. Could split 1:20–23 (call) and 1:24–33 (refusal and consequence). |
| 2:1–5 | multi-verse | firm | If you accept my words… then you will discern the fear of the LORD. |
| 2:6–8 | multi-verse | firm | The LORD gives wisdom and shields the upright. |
| 2:9–15 | multi-verse | judgment | Discernment delivers from the way of evil men. Could split 2:9–11 and 2:12–15. |
| 2:16–19 | multi-verse | firm | Rescue from the forbidden woman. |
| 2:20–22 | multi-verse | firm | Conclusion of the lecture: the upright inhabit the land. |
| 3:1–2 | multi-verse | firm | Keep my commandments; length of days. |
| 3:3–4 | multi-verse | firm | Loving devotion and faithfulness; favor with God and man. |
| 3:5–6 | multi-verse | firm | Trust in the LORD; He makes paths straight. |
| 3:7–8 | multi-verse | firm | Not wise in your own eyes; healing. |
| 3:9–10 | multi-verse | firm | Honor the LORD with wealth; barns filled. |
| 3:11–12 | multi-verse | firm | Do not reject the LORD's discipline; a father's love. |
| 3:13–18 | multi-verse | firm | Blessed is the man who finds wisdom; her worth, tree of life. |
| 3:19–20 | multi-verse | firm | The LORD founded the earth by wisdom. |
| 3:21–26 | multi-verse | firm | Preserve sound judgment; safety, sweet sleep, no fear. |
| 3:27–28 | multi-verse | judgment | Do not withhold good; do not say come back tomorrow. Two admonitions on one theme (owing and able). Could stand as two singles. |
| 3:29–30 | multi-verse | judgment | Do not devise evil against the neighbor; do not accuse without cause. Same pattern as 3:27–28. |
| 3:31–32 | multi-verse | firm | Do not envy a violent man; 3:32 is the reason. |
| 4:1–4 | multi-verse | judgment | Listen to a father's instruction; what my father taught me. The quotation opened in 4:4 runs to 4:9, so the split at 4:4/5 cuts inside a quote. |
| 4:5–9 | multi-verse | firm | Get wisdom; prize her and she will honor you. |
| 4:10–13 | multi-verse | firm | Receive my words; straight paths; hold instruction. |
| 4:14–17 | multi-verse | firm | Do not set foot on the path of the wicked; what they are like. |
| 4:18–19 | multi-verse | firm | Path of the righteous like dawn; way of the wicked like gloom. |
| 4:20–22 | multi-verse | firm | Pay attention to my words; life and health. |
| 4:25–27 | multi-verse | firm | Eyes forward, level path, do not swerve. 4:23 and 4:24 stand alone. |
| 5:1–2 | multi-verse | firm | Pay attention to my wisdom; preserve discretion. |
| 5:3–6 | multi-verse | firm | The forbidden woman: honey lips, bitter end, steps to Sheol. |
| 5:7–14 | multi-verse | firm | Keep far from her; the regret at the end of life. |
| 5:15–20 | multi-verse | firm | Your own cistern; rejoice in the wife of your youth; why an adulteress. |
| 5:21–23 | multi-verse | firm | The LORD sees; the wicked man dies for lack of discipline. |
| 6:1–5 | multi-verse | firm | If you have put up security; free yourself. |
| 6:6–8 | multi-verse | firm | The ant. |
| 6:9–11 | multi-verse | firm | How long will you lie there; poverty like a robber. Repeated at 24:33–34. |
| 6:12–15 | multi-verse | firm | The worthless person; sudden calamity. |
| 6:16–19 | multi-verse | firm | Six things the LORD hates, seven detestable. Numerical saying. |
| 6:20–23 | multi-verse | firm | Keep your father's commandment; lamp and light. |
| 6:24–26 | multi-verse | firm | To keep you from the adulteress; do not lust; her levy. |
| 6:27–29 | multi-verse | firm | Fire and coals; so is he who sleeps with another man's wife. |
| 6:30–35 | multi-verse | judgment | Thief versus adulterer. Could split 6:30–31 (thief) and 6:32–35 (adulterer), but the thief is only there as the comparison. |
| 7:1–5 | multi-verse | firm | Keep my words; say to wisdom you are my sister; kept from the adulteress. |
| 7:6–23 | multi-verse | judgment | The narrative of the young man and the woman. Eighteen verses; no sub-unit stands as counsel on its own. Could split 7:6–9, 7:10–20, 7:21–23 for display only. |
| 7:24–27 | multi-verse | firm | Do not stray into her paths; her house is the road to Sheol. |
| 8:1–11 | multi-verse | firm | Wisdom's call at the gates; her words are better than silver. |
| 8:12–21 | multi-verse | judgment | Wisdom's self-description: prudence, kings reign by me, riches and honor. Could split 8:12–16 and 8:17–21. |
| 8:22–31 | multi-verse | firm | Wisdom at creation. |
| 8:32–36 | multi-verse | firm | Listen to me; whoever finds me finds life. |
| 9:1–6 | multi-verse | firm | Wisdom's banquet invitation. |
| 9:7–9 | multi-verse | judgment | Correcting a mocker versus instructing the wise. 9:7–8 could stand without 9:9. |
| 9:10–11 | multi-verse | judgment | Fear of the LORD is the beginning of wisdom; 9:11 gives the result. 9:10 is widely quoted alone. |
| 9:13–18 | multi-verse | firm | The woman Folly's invitation. |

### Chapters 10:1–22:16: Solomon's sayings

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 10:1a | superscription | firm | “The proverbs of Solomon:” Superscription; 10:1b is the first saying. |
| 10:4–5 | multi-verse | firm | Idle hands make one poor; he who gathers in summer is a wise son. Merged by decision 2026-12-13. |
| 21:25–26 | multi-verse | judgment | The slacker's craving; 21:26a (“All day long he covets more”) continues the slacker before the contrast with the righteous. Many readers take 21:26 alone. |

### Chapters 22:17–24:34: the thirty sayings and their appendix

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 22:17–21 | multi-verse | firm | Introduction to the thirty sayings. Front matter for the section rather than counsel. |
| 22:22–23 | multi-verse | firm | Do not rob a poor man; the LORD takes up their case. |
| 22:24–25 | multi-verse | firm | Do not make friends with an angry man; you may learn his ways. |
| 22:26–27 | multi-verse | firm | Do not put up security for debts; why should your bed be taken. |
| 23:1–3 | multi-verse | firm | Dining with a ruler; do not crave his delicacies. |
| 23:4–5 | multi-verse | firm | Do not wear yourself out to get rich; wealth flies away. |
| 23:6–8 | multi-verse | firm | Do not eat the bread of a stingy man. |
| 23:10–11 | multi-verse | firm | Do not move an ancient boundary stone; their Redeemer is strong. |
| 23:13–14 | multi-verse | firm | Do not withhold discipline from a child. |
| 23:15–16 | multi-verse | firm | If your heart is wise, my heart will rejoice. |
| 23:17–18 | multi-verse | firm | Do not envy sinners; there is a future. |
| 23:19–21 | multi-verse | firm | Listen; do not join heavy drinkers; the drunkard and glutton come to poverty. |
| 23:24–25 | multi-verse | firm | The father of a righteous man rejoices; may your parents be glad. 23:22 and 23:23 stand alone. |
| 23:26–28 | multi-verse | firm | Give me your heart; the prostitute is a deep pit. |
| 23:29–35 | multi-verse | firm | Who has woe; the drunkard's portrait. |
| 24:1–2 | multi-verse | firm | Do not envy wicked men; their hearts devise violence. |
| 24:3–4 | multi-verse | firm | By wisdom a house is built. |
| 24:5–6 | multi-verse | firm | A wise man is strong; wage war with sound guidance. |
| 24:8–9 | multi-verse | judgment | The schemer; a foolish scheme is sin. Could stand as two singles. |
| 24:11–12 | multi-verse | firm | Rescue those led away to death; He who weighs hearts knows. |
| 24:13–14 | multi-verse | firm | Eat honey; wisdom is sweet to your soul. |
| 24:15–16 | multi-verse | firm | Do not lie in wait near the righteous; he falls seven times and gets up. |
| 24:17–18 | multi-verse | firm | Do not gloat when your enemy falls. |
| 24:19–20 | multi-verse | firm | Do not fret over evildoers; the evil man has no future. |
| 24:21–22 | multi-verse | firm | Fear the LORD and the king; sudden destruction. |
| 24:23a | superscription | firm | “These also are sayings of the wise:” Superscription inside the verse. |
| 24:23b–25 | multi-verse | firm | Partiality in judgment; telling the guilty you are innocent; convicting the guilty. |
| 24:30–34 | multi-verse | firm | The slacker's field; a little sleep. 24:33–34 repeats 6:10–11. |

### Chapters 25–29: the Hezekiah collection

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 25:1 | superscription | firm | Hezekiah superscription; a whole verse. |
| 25:2–3 | multi-verse | firm | The glory of God to conceal, of kings to search out; the hearts of kings cannot be searched. Merged by decision 2026-12-13. |
| 25:4–5 | multi-verse | firm | Remove the dross; remove the wicked from the king's presence. One comparison. |
| 25:6–7a | multi-verse, starts mid-verse | firm | Do not exalt yourself before the king; better to be told come up here. BSB ends the saying mid-verse. |
| 25:7b–8 | split verse | firm | “Even what you have seen with your own eyes, do not bring hastily to court.” Begins mid-verse 7 and runs through 25:8. |
| 25:9–10 | multi-verse | firm | Argue your case without betraying a confidence; lest infamy never go away. |
| 25:21–22 | multi-verse | firm | If your enemy is hungry, feed him; burning coals; the LORD rewards. |
| 26:4–5 | multi-verse | firm | Do not answer a fool according to his folly; answer a fool according to his folly. The pair is the point. Merged by decision 2026-12-13. |
| 26:18–19 | multi-verse | firm | Like a madman shooting firebrands is the man who deceives and says I was only joking. |
| 26:24–26 | multi-verse | firm | The hateful man disguises himself; do not believe him; exposed in the assembly. |
| 27:15–16 | multi-verse | firm | A constant dripping and a contentious woman; restraining her. |
| 27:23–27 | multi-verse | firm | Know the state of your flocks; riches are not forever; the lambs provide. |

### Chapter 30: Agur

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 30:1a | superscription | firm | “These are the words of Agur son of Jakeh—the burden that this man declared to Ithiel:” Superscription inside the verse. |
| 30:1b–4 | multi-verse, starts mid-verse | firm | Agur's confession: I am weary, most ignorant, who has ascended to heaven. Begins mid-verse. |
| 30:5–6 | multi-verse | firm | Every word of God is flawless; do not add to His words. |
| 30:7–9 | multi-verse | firm | Two things I ask: keep falsehood far, neither poverty nor riches. |
| 30:11–14 | multi-verse | firm | Four generations. Numerical in form without the count. |
| 30:15–16 | multi-verse | judgment | The leech's two daughters; three things never satisfied, four. 30:15a could stand alone as a one-line saying. |
| 30:18–19 | multi-verse | firm | Three things too wonderful, four: eagle, snake, ship, a man with a maiden. |
| 30:21–23 | multi-verse | firm | Under three things the earth trembles, four. |
| 30:24–28 | multi-verse | firm | Four small wise things: ants, rock badgers, locusts, lizard. |
| 30:29–31 | multi-verse | firm | Three things stately in stride, four. |
| 30:32–33 | multi-verse | firm | If you have exalted yourself, hand over mouth; churning milk, stirring anger. |

### Chapter 31: Lemuel and the noble wife

| Snippet | Kind | Confidence | Note |
|---|---|---|---|
| 31:1 | superscription | firm | Lemuel superscription; a whole verse. |
| 31:2–3 | multi-verse | firm | What shall I say, my son; do not spend your strength on women. |
| 31:4–7 | multi-verse | judgment | Not for kings to drink wine; give strong drink to the perishing. Could split 31:4–5 and 31:6–7, which point opposite ways. |
| 31:8–9 | multi-verse | firm | Open your mouth for those with no voice; judge righteously. |
| 31:10–31 | multi-verse | judgment | The wife of noble character, an acrostic. Twenty-two verses; no card holds it. For display, sub-units 31:10–12, 31:13–19, 31:20–27, 31:28–31 are defensible, but they are not separate proverbs. |

## Kept separate, to link editorially

Pairs and runs that read as a set but are distinct sayings. They become `editorial_links`, not merges.

- 10:20–21 (tongue and lips of the righteous), 10:31–32 (mouth of the righteous)
- 11:10–11 (the city and the righteous), 11:24–26 (giving and withholding)
- 15:16–17 (two better-than sayings), 15:31–33 (reproof and discipline)
- 16:1–9 (the LORD and man's plans), 16:10–15 (the king)
- 18:6–7 (the fool's lips and mouth), 18:20–21 (fruit of the mouth)
- 19:5 and 19:9 (false witness, near-duplicate)
- 20:10 and 20:23 (unequal weights), 20:16 and 27:13 (garment of the one who posts security, duplicate)
- 21:9 and 25:24 (corner of the roof, duplicate), 21:19
- 22:3 and 27:12 (the prudent see danger, duplicate)
- 25:11–14 (four "like" sayings on words and messengers), 25:16 and 25:27 (too much honey)
- 26:1–3 (the fool), 26:6–12 (fool sayings), 26:13–16 (the slacker), 26:20–22 (gossip and strife)
- 6:10–11 and 24:33–34 (a little sleep, duplicate)
- 14:12 and 16:25 (a way that seems right, duplicate)

## Related

- [[POC Step 02 - Hand tag passage]] — the step 2 working note; this list fixes the rows before any tagging round
- `POC/Data/passages.csv` and `POC/Data/passages.json` — the breakdown as data: one row per snippet or superscription (617 rows) with passage_id (UUID), reference, verse span and parts, kind, boundary, confidence, tagged flag, boundary note, and the BSB text. Generated 2026-12-13 from this note; regenerate both when a boundary changes
- [[_POC MOC|POC plan]] — step 2 definition and the `passage_id` convention


## SQLite database (superseded)

A local `getwisdom.sqlite` with passage, keyword, and passage_keyword tables was built on 2026-12-13 and dropped the same day. Superseded by ISA Decision 2026-12-13: the keyword tables live in Supabase behind the builder web app, schema in [`supabase/migrations/`](https://github.com/ivygulch/getwisdom-builder/tree/main/supabase/migrations) in the getwisdom-builder repo and summarized in step 2 of [[_POC MOC|the POC plan]]. The passage data stays in `passages.csv` and `passages.json`; a local SQLite file returns in step 3 as an export from the builder, not as a source.

## Sort order

Sort on `chapter`, `start_verse`, then `start_part` (empty before `a` before `b`). Those three never tie, because a start verse is shared only by the `a` and `b` halves of a split verse. `passage_id` carries no order.
