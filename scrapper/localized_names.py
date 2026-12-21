from __future__ import annotations

import argparse
import csv
import json
import re
import shutil
import subprocess
import tempfile
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from scrapper.existing_pet_data import load_existing_pet_records
from scrapper.lua_export import lua_quote


DEFAULT_OUTPUT = Path("LocalizedNamesData.lua")
DEFAULT_CACHE_DIR = Path("scrapper/generated/cache/localized_names")
DEFAULT_OVERRIDES_PATH = Path("scrapper/localized_name_overrides.json")
MANIFEST_PATH = Path("scrapper/reference/blizzard/manifest.json")
LOCALIZED_LOCALES = ("ptBR", "zhCN")

# Wowhead's tooltip endpoint serves localized creature names by NPC ID without the WAF-protected page.
WOWHEAD_TOOLTIP_NPC_URL = "https://nether.wowhead.com/tooltip/npc/{npc_id}?locale={locale}"

_STABLE_NPC_ID_RE = re.compile(r'\["npcID"\]\s*=\s*(\d+),')


def _wago_build() -> str:
    if MANIFEST_PATH.exists():
        try:
            build = json.loads(MANIFEST_PATH.read_text(encoding="utf-8")).get("build")
            if build:
                return str(build)
        except (OSError, ValueError):
            pass
    return "12.1.5.70783"


def load_stable_master_ids(path: Path = Path("StableMastersData.lua")) -> list[int]:
    text = path.read_text(encoding="utf-8")
    return [int(match.group(1)) for match in _STABLE_NPC_ID_RE.finditer(text)]


def load_pet_ids(path: Path = Path("Data.lua")) -> list[int]:
    records, _summary = load_existing_pet_records(path)
    return list(records.keys())


def _read_csv(path: Path) -> list[dict[str, str]]:
    with path.open(newline="", encoding="utf-8-sig") as handle:
        return list(csv.DictReader(handle))


def _fetch_wago_csv(db: str, locale: str, cache_dir: Path, build: str | None = None) -> Path:
    build = build or _wago_build()
    cache_dir.mkdir(parents=True, exist_ok=True)
    target = cache_dir / f"{db}_{locale}.csv"
    if target.exists() and target.stat().st_size > 0:
        return target
    url = f"https://wago.tools/db2/{db}/csv?build={urllib.parse.quote(build)}&locale={locale}"
    request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request, timeout=120) as response:
        target.write_bytes(response.read())
    return target


def _load_npc_name_overrides(path: Path = DEFAULT_OVERRIDES_PATH) -> dict[str, dict[int, str]]:
    if not path.exists():
        return {}
    try:
        raw = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    if not isinstance(raw, dict):
        return {}

    def parse_entries(entries: object) -> dict[int, str]:
        parsed = {}
        if isinstance(entries, dict):
            for key, value in entries.items():
                if isinstance(value, str) and value:
                    try:
                        parsed[int(key)] = value
                    except (TypeError, ValueError):
                        continue
        return parsed

    # Current format: { "zhCN": { "204828": "..." }, "ptBR": { ... } }.
    if any(isinstance(value, dict) for value in raw.values()):
        result = {}
        for locale, entries in raw.items():
            parsed = parse_entries(entries)
            if parsed:
                result[str(locale)] = parsed
        return result
    # Legacy flat format: { "204828": "..." } (zhCN only).
    flat = parse_entries(raw)
    return {"zhCN": flat} if flat else {}


def _is_placeholder_name(name: str | None) -> bool:
    if not isinstance(name, str) or not name:
        return True
    return name.startswith("[") and name.endswith("]")


def _load_npc_names_cache(cache_path: Path) -> dict[int, str]:
    if not cache_path.exists():
        return {}
    try:
        raw = json.loads(cache_path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    result = {}
    for key, value in raw.items():
        if isinstance(value, str) and value:
            try:
                result[int(key)] = value
            except (TypeError, ValueError):
                continue
    return result


def _fetch_npc_names(npc_ids: list[int], cache_dir: Path, locale: str = "zhCN") -> dict[int, str]:
    cache_path = cache_dir / f"npc_names_{locale}.json"
    cached = _load_npc_names_cache(cache_path)
    missing = sorted(set(npc_ids) - set(cached))
    if missing:
        fetched = _fetch_npc_names_network(missing, locale)
        cached.update(fetched)
        cache_dir.mkdir(parents=True, exist_ok=True)
        cache_path.write_text(
            json.dumps({str(k): v for k, v in sorted(cached.items())}, ensure_ascii=False, indent=0),
            encoding="utf-8",
        )
    return {npc_id: cached[npc_id] for npc_id in npc_ids if npc_id in cached}


def _fetch_npc_names_network(npc_ids: list[int], locale: str) -> dict[int, str]:
    curl = shutil.which("curl")
    if curl:
        try:
            return _fetch_npc_names_with_curl(curl, npc_ids, locale)
        except OSError:
            pass
    return _fetch_npc_names_with_python(npc_ids, locale)


def _fetch_npc_names_with_curl(curl: str, npc_ids: list[int], locale: str) -> dict[int, str]:
    with tempfile.TemporaryDirectory(prefix="ghp-npc-names-") as temp_dir:
        temp_path = Path(temp_dir)
        config_path = temp_path / "curl.cfg"
        lines = []
        for npc_id in npc_ids:
            url = WOWHEAD_TOOLTIP_NPC_URL.format(npc_id=npc_id, locale=locale)
            lines.append(f'url = "{url}"')
            lines.append(f'output = "{temp_path / f"{npc_id}.json"}"')
        config_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        subprocess.run(
            [curl, "-sS", "--http2", "--parallel", "--parallel-max", "48", "--retry", "3",
             "--retry-delay", "1", "--config", str(config_path)],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        result = {}
        for npc_id in npc_ids:
            file_path = temp_path / f"{npc_id}.json"
            if not file_path.exists():
                continue
            try:
                payload = json.loads(file_path.read_text(encoding="utf-8"))
            except (OSError, ValueError):
                continue
            name = payload.get("name") if isinstance(payload, dict) else None
            if isinstance(name, str) and name:
                result[npc_id] = name
        return result


def _fetch_npc_names_with_python(npc_ids: list[int], locale: str) -> dict[int, str]:
    def fetch_one(npc_id: int) -> tuple[int, str | None]:
        url = WOWHEAD_TOOLTIP_NPC_URL.format(npc_id=npc_id, locale=locale)
        request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                payload = json.loads(response.read().decode("utf-8", errors="replace"))
        except Exception:
            return npc_id, None
        name = payload.get("name") if isinstance(payload, dict) else None
        return npc_id, name if isinstance(name, str) and name else None

    result = {}
    with ThreadPoolExecutor(max_workers=8) as executor:
        for npc_id, name in executor.map(fetch_one, npc_ids):
            if name:
                result[npc_id] = name
    return result


def _build_locale_sections(
    locale: str,
    npc_ids: list[int],
    cache_dir: Path,
    build: str,
    overrides: dict[int, str],
) -> dict[str, dict]:
    raw_npc_names = _fetch_npc_names(npc_ids, cache_dir, locale)
    npc_names = {}
    for npc_id in npc_ids:
        name = overrides.get(npc_id) or raw_npc_names.get(npc_id)
        if not _is_placeholder_name(name):
            npc_names[npc_id] = name

    family_rows = _read_csv(_fetch_wago_csv("CreatureFamily", locale, cache_dir, build))
    family_names = {}
    for row in family_rows:
        raw_id = row.get("ID", "")
        name = row.get("Name_lang", "")
        if raw_id.isdigit() and name:
            family_names[int(raw_id)] = name

    uimap_rows = _read_csv(_fetch_wago_csv("UiMap", locale, cache_dir, build))
    zone_names = {}
    for row in uimap_rows:
        raw_id = row.get("ID", "")
        name = row.get("Name_lang", "")
        if raw_id.isdigit() and name:
            zone_names[int(raw_id)] = name

    en_maps = _read_csv(_fetch_wago_csv("Map", "enUS", cache_dir, build))
    localized_maps = _read_csv(_fetch_wago_csv("Map", locale, cache_dir, build))
    localized_by_id = {
        int(row["ID"]): row.get("MapName_lang", "") for row in localized_maps if row.get("ID", "").isdigit()
    }
    instance_names = {}
    for row in en_maps:
        raw_id = row.get("ID", "")
        if not raw_id.isdigit():
            continue
        english = row.get("MapName_lang", "")
        localized = localized_by_id.get(int(raw_id), "")
        if english and localized:
            instance_names[english] = localized

    return {
        "npcNames": npc_names,
        "familyNames": family_names,
        "zoneNames": zone_names,
        "instanceNames": instance_names,
    }


def build_localized_names(
    cache_dir: Path = DEFAULT_CACHE_DIR,
    overrides_path: Path = DEFAULT_OVERRIDES_PATH,
) -> dict[str, dict[str, dict]]:
    build = _wago_build()
    pet_ids = load_pet_ids()
    stable_ids = load_stable_master_ids()
    npc_ids = sorted(set(pet_ids) | set(stable_ids))
    all_overrides = _load_npc_name_overrides(overrides_path)

    return {
        locale: _build_locale_sections(locale, npc_ids, cache_dir, build, all_overrides.get(locale, {}))
        for locale in LOCALIZED_LOCALES
    }


def export_localized_names(data: dict[str, dict[str, dict]]) -> str:
    lines = [
        "-- Generated by scrapper/localized_names.py; do not edit by hand.",
        "local addonName, GHP = ...",
        "",
        'if UnitClass and select(3, UnitClass("player")) ~= 3 then',
        "    return",
        "end",
        "",
        "GHP.localized_names = {",
    ]

    def add_section(name: str, entries: list[tuple[int | str, str]], indent: str = "        ") -> None:
        lines.append(f"{indent}{name} = {{")
        for key, value in entries:
            if isinstance(key, int):
                lines.append(f'{indent}    [{key}] = {lua_quote(value)},')
            else:
                lines.append(f'{indent}    [{lua_quote(key)}] = {lua_quote(value)},')
        lines.append(f"{indent}}},")

    for locale in sorted(data):
        locale_data = data[locale]
        lines.append(f"    {locale} = {{")
        add_section("npcNames", sorted(locale_data.get("npcNames", {}).items()))
        add_section("familyNames", sorted(locale_data.get("familyNames", {}).items()))
        add_section("zoneNames", sorted(locale_data.get("zoneNames", {}).items()))
        add_section("instanceNames", sorted(locale_data.get("instanceNames", {}).items()))
        lines.append("    },")
    lines.extend(["}", ""])
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate LocalizedNamesData.lua for the addon.")
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--cache-dir", type=Path, default=DEFAULT_CACHE_DIR)
    parser.add_argument("--overrides", type=Path, default=DEFAULT_OVERRIDES_PATH)
    args = parser.parse_args()

    data = build_localized_names(args.cache_dir, args.overrides)
    args.output.write_text(export_localized_names(data), encoding="utf-8")
    for locale in sorted(data):
        locale_data = data[locale]
        print(
            f"Wrote {args.output} [{locale}] ({len(locale_data['npcNames'])} NPC names, "
            f"{len(locale_data['familyNames'])} families, {len(locale_data['zoneNames'])} zones, "
            f"{len(locale_data['instanceNames'])} instance names)"
        )


if __name__ == "__main__":
    main()
