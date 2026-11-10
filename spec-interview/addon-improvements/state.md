Status: active

Scope restatement: The owner wants a cycle of improvements to GiuiceHunterPets focused on finding wild pets (map, pins, pin tooltip, a searchable list of pets not owned), plus polish of the gaps found by the code audit (localisation, unit tooltip, stable-window search, clean-up, wrong-map data).

Stage: Specify. Research done (`research-rarescanner.md`, `research-other-addons.md`). Round 1 (`round-1.html`) withdrawn unanswered on 2026-11-09: it asked about things the addon already does. Capability audit done (`current-capabilities.md`). Round 2 (`round-2.html`, 18 questions) answered on 2026-11-09 (the pasted JSON says `"round": 1`, a template leftover; the question IDs are round 2's). Round 3 (follow-ups opened by the answers) asked in chat on 2026-11-09; awaiting answers.

## Inputs from the user (verbatim intent, 2026-11-09)

- "I want to implement improvements, I don't know which yet, I need you to help me with that."
- Look at addons like RareScanner: see how it works ("it detects rares and is always up to date").
- Could also inspect other addons to maybe improve what we have.
- After round 1: inspect the code first; many CurseForge comments are old and already solved; the stable window already shows models, family info and diet.

## Round 2 answers by domain

### Goals
- q1 = A: improve FINDING wild pets (map, pins, pin tooltip). Note: "also fix the problems you found before" (which problems exactly: asked in round 3).

### CurseForge comments (q2 = B, pasted by the owner)
- "errors when entering any dungeon" (3 months ago): addressed in code by the 1.1 secret-value guards; not yet verified in game.
- "Chromehound pins in the wrong zone, should be Blackrock Mountain" (4 months ago): fixed, `Data.lua:5133-5134` now Blackrock Mountain / zoneID 33.
- No other comment is in scope.

### Requirements: map and pins (q3 = B, C, E)
- In: click a pin sets a native waypoint; one pin per pet instead of one per spawn point; "Rare" and "Elite" filters include "Rare Elite".
- Not selected: family filter on the map (D), separate minimap filter (F), richer minimap pin tooltip (G).
- Pins for the viewed map (A): not wanted as a general feature; "only useful if the player could search for a pet and then the map showed that pet". Owner asked about cost and feasibility: asked in round 3 together with the pet finder.

### Requirements: wild-pet pin tooltip (q4 = A, B)
- In: family diet and abilities; 3D model for more pets. Owner gives these low importance, cares about rares and elites ("normals are not precise"), notes Wowhead was already scraped for days, and suggests looking at how the installed RareScanner shows models.
- Owner believes taming requirements (C) already work: true only for the unit tooltip of a live beast, not for pins (`current-capabilities.md` 1.4). Not selected, so out.
- Lead for planning (unverified): RareScanner is installed at `E:\Games\World of Warcraft\_retail_\Interface\AddOns\RareScanner`; a model frame can be fed an NPC ID (`SetCreature`) instead of a display ID, which would avoid filling `displayId`. Needs an in-game check.

### Requirements: collection (q5 = B; q6, q7 not applicable)
- In (pending cost answer): search in the main window for pets NOT owned (name, family, zone). "Fabulous feature, but what does it cost?"
- Out: "already tamed" marking (q5 A not selected).

### Requirements: stable window (q8 = A, B, C, D)
- In: real family filter (pick from a list), remember the search mode, active pets in the list and search. Level in the list only if cheap.

### Requirements: unit tooltip (q9 = A, C, D)
- In: readable classification, exotic detection that works in any locale, option to turn the tooltip lines off.
- Not selected: changing "Tamable: No" for unknown beasts (B).

### Requirements: language (q10 = A)
- Translate the UI to ptBR, English as base, structure ready for other locales.

### Requirements: settings and access (q11 = A)
- In: addon compartment entry. Not selected: hide minimap button, remove login chat line, reset position.

### Requirements: data (q12 = A)
- In: fix the 341 wrong-map records in the pipeline. Out: learning sightings, export, nearby alerts.

### Requirements: clean-up (q13 = A, B, C, D)
- Remove `/petlist` battle-pet window; remove dead family-popup code; delete `SavedVars.lua`; update the CurseForge description and readme to match the code.

### Out of scope (q14 = A, B, C, D)
- Stable actions (swap, rename, organise, teams); Classic; sharing data between players; requiring other addons.

### Constraints (q15 = A)
- Data: current Wowhead pipeline + Blizzard tables (wago.tools) + game APIs; other addons and community sources may be used as reference (owner's correction, 2026-11-10). Libraries: only those already in `Libs/`.

### Acceptance and tests (q16 = A, B, C, D; q17 = A)
- Owner can test on a new low-level hunter, a high-level hunter with a full stable, a Beast Mastery hunter and in a dungeon (does not know what a Follower Dungeon is: explained in chat).
- In-game test script run by the owner + automated tests of pure logic, installing a Lua 5.1 interpreter on this machine.

### Delivery (q18 = B)
- 1.1 is committed but not yet published; publish 1.1 first, then improvements in small versions.

## Round 3 answers (chat, 2026-11-09)

- Pet finder is in this cycle. Clicking a result opens that pet's zone map with only that pet's pins, even when the player is elsewhere, and allows a waypoint. This is the only case of pins on a map the player is not in.
- The finder lists all wild-pet records, with a classification filter that defaults to Rare and Elite.
- Wild-pet names stay in English as in the data, in the finder and on pins; only UI labels are translated this cycle.
- q1 note "fix the problems you found before": nothing beyond the options selected in round 2 ("Tamable: No" for unknown beasts, separate minimap filter and the login chat line stay out).

## Current understanding

| Area | Status | Notes |
|---|---|---|
| Goals | Clear | q1 = A plus the selected polish items |
| Users | Partial | Assumed retail hunters of any level; in the confirmation |
| Requirements | Clear | Round 2 by domain + round 3 |
| Constraints | Clear | q15 |
| Edge cases | Partial | Proposed set in the confirmation |
| Business rules | Partial | Spawn-point behaviour of one-pin-per-pet and "finder does not know what is owned" in the confirmation |
| Acceptance criteria | Clear | q16, q17; per-item criteria written in SPEC |
| Test strategy (code only) | Clear | q17 = A |

## Confirmation round (chat, 2026-11-09)

The full understanding was presented in chat (in scope, six proposed points, out of scope). Proposed points: (1) users = retail hunters of any level; (2) the finder lists every wild pet whether owned or not; (3) with one pin per pet, hovering the pin shows that pet's other spawn points; (4) pet level shown in the stable list; (5) 3D model in the pin tooltip tried through the NPC ID first, no new scraping, falling back to today's behaviour if the game does not allow it; (6) the owner publishes 1.1 first, improvements follow in small versions, map and tooltips first, finder last.

Owner's reply, verbatim: "Ok aprovado!" Recorded as user approval of the current understanding, with no additions or corrections. In between, the owner asked for a 1.1 changelog because they are publishing 1.1 now.

All areas in the table above are now Clear (Users, Edge cases and Business rules through the approved points 1-6 and the round 2/3 answers).

## Remaining unknowns

- None blocking. Non-blocking: whether the client renders a model from an NPC ID in the pin tooltip (in-game check during execution, approved fallback in point 5).

## SPEC readiness check

- Goals are specific and measurable: Pass (round 2 q1 = A; approved in-scope list)
- Users and stakeholders are identified: Pass (approved point 1; q16 test characters)
- In-scope and out-of-scope boundaries are explicit: Pass (round 2 q3-q5, q8-q14; round 3; approved "Fica fora" list)
- Functional requirements are testable: Pass (each selected option names an observable behaviour; round 2 q3, q4, q5, q8, q9, q10, q11, q12, q13; round 3)
- Business rules are explicit: Pass (round 3 answers 1-3; approved points 2, 3, 5, 6; q14)
- Constraints are explicit: Pass (q15 = A)
- Edge cases and failure modes are covered: Pass (approved point 5 fallback; round 3 answer 1 for maps the player is not in; q16 D instance testing; q13 removals)
- Acceptance criteria are observable: Pass (q16, q17 = A: in-game script per item + automated tests of pure logic)
- Every Must-priority functional requirement has at least one acceptance criterion: Pass (SPEC section 14 maps AC to every FR)
- Every mandatory business rule, hard constraint, and must-not-happen condition is validated by at least one acceptance criterion: Pass (SPEC section 14, AC-023 to AC-028)
- Test strategy is defined (code projects only): Pass (q17 = A)
- Open questions are non-blocking or intentionally deferred: Pass (only the model-by-NPC-ID check, with approved fallback)
- The user confirmed the current understanding after the additions/corrections question: Pass ("Ok aprovado!", 2026-11-09)

Verdict: Ready
