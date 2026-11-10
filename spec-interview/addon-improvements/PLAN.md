# PLAN: addon-improvements

Spec: ./SPEC.md
Goal: make GiuiceHunterPets good at finding wild tameable pets (a searchable pet finder, usable map pins, a useful pin tooltip) and fix the rough edges found by the 2026-11-09 code audit.
Plan version: 4
Highest task ID reserved: T23
Replanned because: T18 verified that AC-018 cannot hold for Whiptail in game, because the shipped data has no Whiptail record and the tooltip checks exotic status only for NPCs in the data; no task covered that.

Execution notes that hold for every task: implementation is delegated to Opus subagents and inspected by the orchestrator; every Lua change is followed by the luaparse syntax check and `scripts/stage-addon.ps1`; pure logic goes in modules testable without the WoW API (pattern of `StablePetList.lua`, `MapPetIndex.lua`); new user-facing strings go through the locale table from T2 on; nothing is committed unless the owner asks.

Verified facts for remaining tasks: Lua tests run with `powershell -ExecutionPolicy Bypass -File scripts\run-lua-tests.ps1` (LuaJIT 2.1, Lua 5.1 semantics; T1 done, see TRACK). The 2026-11-09 audit (`current-capabilities.md`) found none of FR-001 to FR-021 already true.

## T23 — Whiptail beasts covered by the exotic tooltip rule, or the owner's decision on AC-018 recorded
Reasoning: Reflection: TRACK records T9 as done for the family-ID rule and T18 as done with a verified discovery: the unit tooltip reaches the exotic check only for NPCs listed in `Data.lua`, and `Data.lua` has no Whiptail (family 315) record (count 0), so AC-018's Whiptail half cannot be observed in game although its automated test passes. The former plan had no task for this. Getting Whiptail NPCs into the data means a Wowhead data refresh, which answered with a bot challenge during this run; whether to do that now, or to read AC-018 as Clefthoof-only until the next data refresh, is the owner's call.
Task: The owner chooses between (a) a data refresh that adds the Whiptail NPCs to `Data.lua` so the tooltip rule applies to them, and (b) accepting AC-018 as met for Clefthoof with Whiptail deferred to the next data refresh; the choice is recorded, and for (a) the refreshed records are in the shipped data.
Done when: The owner's choice is recorded and, for (a), `Data.lua` contains family-315 records.
Verify by: user confirmation; for (a) a count of family-315 records in `Data.lua`.
Covers: AC-018
Root: T23
Depends on: —

## T19 — Owner validates map, tooltips and polish in game
Reasoning: Criteria marked "in game" can only be proven by the owner; this is the first small release after 1.1.
Task: The owner runs Part A of `docs/in-game-test-script.md`, covering T2-T14, on a low-level hunter, a high-level hunter, a Beast Mastery hunter and inside a dungeon, with zero Lua errors.
Done when: The owner reports each script step as passed.
Verify by: user confirmation
Covers: AC-007, AC-009, AC-011, AC-012, AC-014, AC-016, AC-018, AC-019, AC-020, AC-021, AC-025
Root: T19
Depends on: —

## T20 — Owner validates the pet finder in game
Reasoning: Second release; same reason as T19.
Task: The owner runs Part B of `docs/in-game-test-script.md` (search, filter default, scrolling, click to map, pins removed afterwards, ptBR names rule, dungeon).
Done when: The owner reports each script step as passed.
Verify by: user confirmation
Covers: AC-002, AC-004, AC-005, AC-006, AC-025
Root: T20
Depends on: —

## Plan quality gate (version 4)

- Grounded in an actual observation of current state: Pass (T22 and T23 reflections: candidate count 203; family-315 record count 0)
- Every acceptance criterion covered by TRACK done/no_op or a remaining task: Pass
- Every Must-priority requirement covered by TRACK done/no_op or a remaining task: Pass
- Every task lists Covers, or a task that transitively depends on it does: Pass
- Every ID in Covers exists in the SPEC: Pass
- Every task has one observable Done when: Pass
- Every task has a concrete Verify by: Pass
- No task describes HOW instead of WHAT: Pass
- Dependencies are ordered correctly and acyclic: Pass
- PLAN contains only future work; completed tasks exist only in TRACK: Pass
- No attempted TRACK task is reissued or retained; each remainder uses a new ID with Continues: Pass (T22 Continues T21)
- Every task carries Root, and Root is unchanged across every task in one lineage: Pass
- Surviving IDs remain stable and dependencies are repointed away from attempted tasks: Pass (T20 now depends on T22)
- Success criteria are unchanged from the SPEC (replan only): Pass (AC-022 bound unchanged)
- Causal premise check: Pass (the premise that Blizzard's tables alone can reach the bound was tested by instance-type classification and refuted; T22 does not reuse it)
- No strategy version changed during maintenance: N/A

Verdict: Ready
