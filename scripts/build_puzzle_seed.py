#!/usr/bin/env python3
"""Build ChessMemo's small offline seed from the public Lichess puzzle dataset."""

import json
import random
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "puzzles" / "starter_pack.json"
CACHE_DIR = Path(tempfile.gettempdir()) / "chessmemo_puzzle_seed_cache"
DATASET = "Lichess/chess-puzzles"
DATASET_REVISION = "12434b4c89fba2b304c0582dc296fb82f36f6c50"
API = "https://datasets-server.huggingface.co/search"
PAGE_SIZE = 100
MAX_ROWS_PER_THEME = 5000
RANDOM_SEED = 20261128


STAGES = [
    (1, "Mate in One", 600, 850, [(["mateIn1"], 12)], ["mateIn1"], 1),
    (2, "Loose Pieces", 650, 900, [(["hangingPiece"], 12)], ["hangingPiece"], 4),
    (3, "Fork Finder", 700, 950, [(["fork"], 12)], ["fork"], 4),
    (4, "Pin Power", 750, 1000, [(["pin"], 12)], ["pin"], 4),
    (5, "Skewer Shot", 800, 1050, [(["skewer"], 12)], ["skewer"], 4),
    (6, "Hidden Attack", 850, 1100, [(["discoveredAttack"], 12)], ["discoveredAttack"], 5),
    (7, "Back Rank Trap", 900, 1150, [(["backRankMate"], 12)], ["backRankMate"], 5),
    (8, "Mate in Two", 950, 1200, [(["mateIn2"], 12)], ["mateIn2"], 3),
    (9, "Double Trouble", 1000, 1250, [(["doubleCheck"], 12)], ["doubleCheck"], 6),
    (10, "No Escape", 1050, 1300, [(["trappedPiece"], 12)], ["trappedPiece"], 6),
    (11, "Remove the Guard", 1100, 1350, [(["capturingDefender"], 12)], ["capturingDefender"], 7),
    (12, "Deflect the Defender", 1150, 1400, [(["deflection"], 12)], ["deflection"], 7),
    (13, "Lure to Danger", 1200, 1450, [(["attraction"], 12)], ["attraction"], 7),
    (14, "Reveal the Check", 1250, 1500, [(["discoveredCheck"], 12)], ["discoveredCheck"], 7),
    (15, "Choose Your Promotion", 1300, 1550, [(["promotion"], 8), (["underPromotion"], 4)], ["underPromotion", "promotion"], 8),
    (16, "The Only Defence", 1350, 1600, [(["defensiveMove", "equality"], 12)], ["defensiveMove", "equality"], 8),
    (17, "Calculate the Sacrifice", 1400, 1650, [(["sacrifice"], 12)], ["sacrifice"], 9),
    (18, "Open the Line", 1450, 1700, [(["clearance"], 6), (["interference"], 6)], ["clearance", "interference"], 9),
    (19, "The Unexpected Move", 1500, 1750, [(["quietMove"], 4), (["intermezzo"], 4), (["zugzwang"], 4)], ["quietMove", "intermezzo", "zugzwang"], 10),
    (20, "The Final Trial", 1100, 1850, [
        (["mateIn1", "mateIn2", "backRankMate"], 2),
        (["fork", "pin", "skewer"], 2),
        (["discoveredAttack", "capturingDefender"], 2),
        (["defensiveMove", "deflection"], 2),
        (["promotion", "sacrifice"], 2),
        (["quietMove", "intermezzo", "zugzwang"], 2),
    ], ["mateIn1", "fork", "discoveredAttack", "deflection", "underPromotion", "quietMove"], 10),
]


def fetch_page(theme, offset):
    CACHE_DIR.mkdir(parents=True, exist_ok=True)
    cache_path = CACHE_DIR / f"{DATASET_REVISION}_{theme}_{offset}.json"
    if cache_path.exists():
        try:
            return json.loads(cache_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            cache_path.unlink()
    query = urllib.parse.urlencode({
        "dataset": DATASET,
        "config": "default",
        "split": "train",
        "query": theme,
        "offset": offset,
        "length": PAGE_SIZE,
    })
    request = urllib.request.Request(
        f"{API}?{query}",
        headers={"User-Agent": "ChessMemo-puzzle-seed/1.0"},
    )
    for attempt in range(5):
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                page = json.load(response)
            cache_path.write_text(json.dumps(page), encoding="utf-8")
            return page
        except (OSError, urllib.error.URLError, TimeoutError, json.JSONDecodeError):
            if attempt == 4:
                raise
            time.sleep(2 ** attempt)
    raise RuntimeError(f"Could not fetch Lichess theme {theme}.")


def quality_tier(row):
    if row["Popularity"] >= 60 and row["NbPlays"] >= 20 and row["RatingDeviation"] <= 150:
        return 0
    if row["Popularity"] >= 40 and row["NbPlays"] >= 10 and row["RatingDeviation"] <= 200:
        return 1
    if row["Popularity"] >= 0 and row["NbPlays"] >= 5 and row["RatingDeviation"] <= 250:
        return 2
    return None


def collect_theme(theme, low, high, max_solution_plies):
    candidates = {}
    offset = 0
    while offset < MAX_ROWS_PER_THEME:
        page = fetch_page(theme, offset)
        rows = page.get("rows", [])
        if not rows:
            break
        for item in rows:
            row = item["row"]
            if theme not in (row.get("Themes") or []):
                continue
            if not low <= row["Rating"] <= high:
                continue
            moves = row["Moves"].split()
            if len(moves) < 2 or len(moves) - 1 > max_solution_plies:
                continue
            tier = quality_tier(row)
            if tier is None:
                continue
            puzzle_id = row["PuzzleId"]
            previous = candidates.get(puzzle_id)
            if previous is None or tier < previous["qualityTier"]:
                candidates[puzzle_id] = {
                    "id": puzzle_id,
                    "rawFen": row["FEN"],
                    "moves": moves,
                    "rating": row["Rating"],
                    "ratingDeviation": row["RatingDeviation"],
                    "popularity": row["Popularity"],
                    "nbPlays": row["NbPlays"],
                    "themeIds": row["Themes"],
                    "gameId": row.get("GameId", ""),
                    "gameUrl": f"https://lichess.org/{row.get('GameId', '')}",
                    "qualityTier": tier,
                }
        offset += PAGE_SIZE
        if len(candidates) >= 16 and offset >= 300:
            break
    return list(candidates.values())


def load_pool(themes, stage, cache):
    stage_id, _, low, high, _, _, max_solution_plies = stage
    result = {}
    for theme in themes:
        key = (stage_id, theme)
        if key not in cache:
            cache[key] = collect_theme(theme, low, high, max_solution_plies)
            print(f"stage {stage_id:02} {theme}: {len(cache[key])} candidates")
        for puzzle in cache[key]:
            result[puzzle["id"]] = puzzle
    return list(result.values())


def candidate_score(puzzle):
    return (
        -puzzle["qualityTier"],
        puzzle["rating"],
        len(puzzle["moves"]),
        puzzle["popularity"],
        puzzle["nbPlays"],
    )


def choose_group(pool, tags, amount, rng, used_ids):
    candidates = [
        puzzle for puzzle in pool
        if not used_ids.intersection([puzzle["id"]])
        and any(tag in puzzle["themeIds"] for tag in tags)
    ]
    candidates.sort(key=candidate_score)
    if len(candidates) < amount:
        raise RuntimeError(
            f"Need {amount} puzzles for {tags}, found {len(candidates)}."
        )
    preferred = []
    for tier in sorted({puzzle["qualityTier"] for puzzle in candidates}):
        preferred.extend(
            puzzle for puzzle in candidates if puzzle["qualityTier"] == tier
        )
        if len(preferred) >= amount:
            break
    short_candidates = [
        puzzle for puzzle in preferred if "short" in puzzle["themeIds"]
    ]
    if len(short_candidates) >= amount:
        preferred = short_candidates
    if amount == 1:
        selected = [max(preferred, key=candidate_score)]
    else:
        selected = rng.sample(preferred, amount)
    return selected


def main():
    rng = random.Random(RANDOM_SEED)
    cache = {}
    records = []
    counts = {}
    global_used_ids = set()

    for stage in STAGES:
        stage_id, title, low, high, groups, boss_tags, max_plies = stage
        requested_tags = set(boss_tags)
        for tags, _ in groups:
            requested_tags.update(tags)
        pool = load_pool(sorted(requested_tags), stage, cache)
        stage_records = []
        bosses = [
            puzzle for puzzle in pool
            if puzzle["id"] not in global_used_ids
            if any(tag in puzzle["themeIds"] for tag in boss_tags)
        ]
        if not bosses:
            raise RuntimeError(f"No boss puzzle available for stage {stage_id}.")
        boss = max(bosses, key=candidate_score)
        used_ids = global_used_ids | {boss["id"]}

        for tags, amount in groups:
            selected = choose_group(pool, tags, amount, rng, used_ids)
            for puzzle in selected:
                used_ids.add(puzzle["id"])
                stage_records.append({**puzzle, "stageId": stage_id, "role": "puzzle"})

        stage_records.append({**boss, "stageId": stage_id, "role": "boss"})
        for record in stage_records:
            record.pop("qualityTier", None)
            record.pop("gameId", None)
            global_used_ids.add(record["id"])
        records.extend(stage_records)
        counts[str(stage_id)] = {
            "title": title,
            "puzzles": sum(record["role"] == "puzzle" for record in stage_records),
            "bosses": sum(record["role"] == "boss" for record in stage_records),
            "themeCounts": {
                tag: sum(
                    record["role"] == "puzzle" and tag in record["themeIds"]
                    for record in stage_records
                )
                for tag in requested_tags
            },
            "ratingRange": [low, high],
            "maxSolutionPlies": max_plies,
        }
        print(
            f"stage {stage_id:02}: "
            f"{counts[str(stage_id)]['puzzles']} puzzles + "
            f"{counts[str(stage_id)]['bosses']} boss"
        )

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "schemaVersion": 1,
        "source": "Lichess Puzzle Database",
        "sourceUrl": "https://database.lichess.org/#puzzles",
        "datasetMirror": f"https://huggingface.co/datasets/{DATASET}",
        "datasetRevision": DATASET_REVISION,
        "license": "CC0-1.0",
        "generatedAt": "2026-11-28",
        "qualityFilters": {
            "preferred": {"popularityMin": 60, "playsMin": 20, "ratingDeviationMax": 150},
            "fallback": {"popularityMin": 40, "playsMin": 10, "ratingDeviationMax": 200},
            "rareThemeFallback": {"popularityMin": 0, "playsMin": 5, "ratingDeviationMax": 250},
        },
        "stageCounts": counts,
        "puzzles": records,
    }
    OUTPUT.write_text(
        json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + "\n",
        encoding="utf-8",
    )
    print(f"Wrote {len(records)} records to {OUTPUT}")


if __name__ == "__main__":
    main()
