---
type: lesson
id: LESSON-001
title: Data Refresh Pipeline Operations
created: 2026-05-04
updated: 2026-11-10
tags: [lesson, cli]
sources: [wiki/raw/specs/data-refresh-runbook.md, docs/research/data-refresh-runbook.md, scrapper/area_map_resolver.py, scrapper/existing_pet_data.py, scrapper/refresh_data.py]
confidence: high
contested: false
contradictions: []
verified_by: human
approved: true
linked_issues: []
---

# LESSON-001: Data Refresh Pipeline Operations

## Trigger

Run the data refresh pipeline when:
- A new WoW patch adds zones, pets, or stable master NPCs
- Wowhead has updated pet or stable master data
- Existing `Data.lua` has known coordinate or zone inaccuracies

## Verified Lesson

### Authority Hierarchy

The checked-in production `Data.lua` is the **trusted shipped baseline** — validated by real player use. The pipeline treats Wowhead as a **corrective/additive layer**, not the primary authority:

1. **Wowhead scrape succeeds** → scraper wins, baseline is overridden
2. **Wowhead fails for a pet** → `Data.lua` baseline record used as fallback
3. **Entire family fails to parse or has no cache** → all pets for that family loaded from baseline
4. **Build fails** → only when zero total records are produced

`scrapper/wow_pets.db` is **auxiliary/comparison only** — never overrides baseline without explicit audit.

### Two Backends (Shared Cache)

| Module | Speed | When to Use |
|--------|-------|-------------|
| `scrapper.refresh_data_v_fast` (FastFetcher) | ~3-4x faster | **Default.** Python urllib with gzip/brotli, keep-alive, Chrome headers, referer chain, jitter. |
| `scrapper.refresh_data` (agent-browser) | Slower | Fallback if v-fast fails. Left untouched for stability. |

Cache and manifest are shared — switch freely between backends.

### Operational Commands

**Pets:**

```bash
# Collect (resumable, re-run until 0 new pages)
python3 -m scrapper.refresh_data_v_fast collect-pets --limit-pages 200 --delay 2

# Build from cache
python3 -m scrapper.refresh_data_v_fast build-pets --from-cache --output scrapper/generated/Data.candidate.lua

# Inspect reports
head -50 scrapper/generated/pet-fallback.md        # baseline recoveries
head -50 scrapper/generated/pet-skipped.md          # lost pets (usually dungeon-only)
head -50 scrapper/generated/pet-scraper-vs-baseline-diff.md  # zone/coord mismatches
```

**Stable Masters:**

```bash
python3 -m scrapper.refresh_data_v_fast collect-stable-masters --limit-pages 200 --delay 2
python3 -m scrapper.refresh_data_v_fast build-stable-masters --from-cache --output scrapper/generated/StableMastersData.lua
```

No shipped baseline exists for stable masters — skip-and-continue per record, but no fallback.

**Area resolution:**

When Wowhead's `g_mapperData` has no `uiMapId`, the build falls back to the Wowhead location, an AreaTable ID, and leaves `zone_name` empty. Those IDs are not uiMapIDs, so the addon used to pin such records on an unrelated map or on none. `scrapper/area_map_resolver.py` maps them with Blizzard's UiMap, UiMapAssignment, AreaTable and Map tables (stored in `scrapper/reference/blizzard/`):

- a playable open-world Zone or Orphan uiMap when one fits (for pets, when that map already holds placed records, one of the pet's points must lie near a spawn point of the same family there);
- otherwise `zoneID = 0` and `zone_name` = the English Map name of the instance when the area lies in one (dungeon, raid, scenario);
- otherwise `zoneID = 0` and `zone_name = ""` (location unknown).

`build-pets` and `build-stable-masters` run it on every build (reports `pet-area-resolution.md` and `stable-master-area-resolution.md` in `scrapper/generated/`). It can also run on a shipped file:

```bash
python -m scrapper.area_map_resolver apply                       # Data.lua -> scrapper/generated/Data.area-resolved.candidate.lua
python -m scrapper.area_map_resolver apply --kind stable-masters # StableMastersData.lua -> scrapper/generated/StableMastersData.area-resolved.candidate.lua
```

It only rewrites `zone_name`/`zoneID` of those records and refuses to overwrite its input. The 2026-11-10 promotion left `Data.lua` with 203 `zoneID = 0` records (158 instance-named, 45 unknown; 138 others resolved to a map) and `StableMastersData.lua` with 9 (4 instance-named, 5 unknown; 17 resolved).

### Promotion Checklist

Replace `Data.lua` only when:
- `pet-fallback.md` is within expected range (no massive regressions)
- `pet-scraper-vs-baseline-diff.md` audited line-by-line
- `pet-validation-errors.md` is empty/absent
- Spot-check of current-expansion pets exists in output

```bash
cp Data.lua Data.lua.bak
cp scrapper/generated/Data.candidate.lua Data.lua
```

## Evidence

### Locked-in Decisions

| Topic | Decision |
|-------|----------|
| Default backend | `refresh_data_v_fast` (FastFetcher with gzip + keep-alive) |
| Fallback source | Shipped `Data.lua` is authority |
| `wow_pets.db` | Auxiliary/comparison only |
| Drop on load | Baseline entries without `NpcId`, without a `zoneID` field or without coords are discarded; `zoneID = 0` rows are kept |
| `zoneID = 0` | No world map, never pinned: `zone_name` is the instance name (instance-only pet) or empty (location unknown); validators accept it for pets and stable masters |
| Wowhead area ID (`zone_name` empty) | Resolved by `scrapper/area_map_resolver.py` in both builds and in `apply` |
| Scraper vs baseline conflict | Scraper wins when scrape succeeds; diff logged |
| Family (id, name) | Wowhead wins over baseline in fallback |
| `g_mapperData` empty/missing | Treated as "no coords" (not fatal); manifest self-heals |
| Malformed row in family listview | Drop row only; family continues |
| Stable masters | No fallback, skip-and-continue per record; root `StableMastersData.lua` feeds [[stable-master-pins]] through `StableMasterIndex.lua` and `StableMasterPins.lua` |
| Stable master Neutral records | Visible to Alliance and Horde in v1; see [[stable-master-neutral-faction]] |
| External `while true` loop | No longer needed |

### Wowhead Source Shape (validated 2026-04-28 / 2026-05-02)

| URL Pattern | Data Extracted |
|-------------|---------------|
| `wowhead.com/hunter-pets` | `g_listviews.pets.data` (families) |
| `wowhead.com/pet=<family-id>` | `g_listviews.tameable.data` (pets in family) |
| `wowhead.com/npc=<npc-id>` | `g_mapperData` (coordinates) |
| `wowhead.com/search?q=stable%20master` | `g_listviews.npcs.data` via `WH.getPageData` pointer (since 2026-05) |

## Future Guidance

- **Cloudflare 403s**: increase `--delay` from 2 to 3 or 4; wait a few minutes before resuming
- **`--reset-cache`**: almost never needed; only when cache key structure changes or forcing total re-collection
- **Manifest self-healing**: pages marked `parse_error` that parse successfully in a subsequent build revert to `ok`
- **Candidate record count differs from `Data.lua`**: explain it with the reports. The baseline parser no longer discards `zoneID = 0` rows (they are the resolver's no-map marker), so the old explanation ("~1400 rows with `zoneID=0` discarded") no longer applies
- **Area resolver tests after a promotion**: `ShippedDataTest` and `ShippedStableMastersTest` in `tests/python/test_area_map_resolver.py` check the promoted root data files (record counts, no area-ID records left, resolver is a no-op); the resolution outcomes are tested on pre-resolution fixtures in `tests/python/fixtures/`. The shipped-data counts need new numbers after every data refresh
- **Cache junk from old `agent-browser` runs**: 39-byte stubs marked `ok`; detect and clean with inline Python, then re-collect
- **Stable master release checks**: after promoting `StableMastersData.lua`, verify [[stable-master-pins]] in-game on Horde and Alliance Hunters. Confirm world map pins, minimap pins, tooltip content, toggle refresh, faction filtering, pet pin isolation, and icon texture availability.

## Related Pages

- [[pipeline-pitfalls]] — failure modes to check before changing refresh collection, fallback, or validation behavior
