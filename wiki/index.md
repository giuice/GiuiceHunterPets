---
type: index
project: "GiuiceHunterPets"
---

# CodeWiki Index

This index is the first file read by `codewiki query` before matched pages.

> Last updated: 2026-11-10 | Total pages: 10

## Entities

- [ENTITY-001: Stable Master Pins](entities/stable-master-pins.md) — Hunter-only stable master world map and minimap pins with independent data, index, renderer, settings, and HBD-Pins keys; area-resolved placement and doubtful records
- [ENTITY-002: Pet Map Pins](entities/pet-map-pins.md) — Hunter-only tameable pet world map and minimap pins: one pin per pet, classification filters, map indexes, `zoneID = 0` records never pinned
- [ENTITY-003: Addon Staging Script](entities/addon-staging-script.md) — Runtime-file staging and WoW AddOns sync helpers (bash and PowerShell) for release checks

## Decisions

- [ADR-001: Stable Master Neutral Faction Handling](decisions/stable-master-neutral-faction.md) — Treat Neutral stable master records as visible to both Alliance and Horde in v1

## Concepts

- [CONCEPT-001: WoW Addon API Migration](concepts/wow-addon-api-migration.md) — Breaking-wave migration path from 11.0.7 to 12.0.5
- [CONCEPT-002: Hunter-Only Runtime Initialization](concepts/hunter-only-runtime-initialization.md) — Class guard model for `.toc`-loaded modules with runtime side effects

## Comparisons

## Lessons

- [LESSON-001: Data Refresh Pipeline Operations](lessons/data-refresh-pipeline.md) — Authority hierarchy, locked-in decisions, area resolution, and operational commands for the data refresh pipeline
- [LESSON-002: Pipeline Pitfalls](lessons/pipeline-pitfalls.md) — 10 pitfalls with warning signs, prevention strategies, and phase mapping
- [LESSON-003: Library Update Safety](lessons/library-update-safety.md) — Step-by-step process for updating vendored libraries without breaking the addon

## Issues

## Sources

- [SOURCE-001: WoW API Migration Sources](sources/wow-api-migration-sources.md) — Ranked catalog of 10 active + 4 deprecated sources for WoW API migration

## Queries
