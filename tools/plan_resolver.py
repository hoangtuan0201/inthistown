import json
import re
import sys
from pathlib import Path

from voice import normalize_word

ANCHOR_RE = re.compile(r"^([^\s+#-]+)(?:#(\d+))?(?:([+-]\d+(?:\.\d+)?))?$")


def build_word_index(words: list[dict]) -> dict[str, list[tuple[int, dict]]]:
    idx: dict[str, list[tuple[int, dict]]] = {}
    for i, item in enumerate(words):
        k = normalize_word(item["w"])
        idx.setdefault(k, []).append((i, item))
    return idx


def context_around(words: list[dict], pos: int, radius: int = 3) -> str:
    lo = max(0, pos - radius)
    hi = min(len(words), pos + radius + 1)
    return " ".join(w["w"] for w in words[lo:hi])


def resolve_time(val, words: list[dict], widx: dict, duration: float, log: list[str]) -> float:
    if isinstance(val, (int, float)):
        return round(float(val), 3)
    if not isinstance(val, str):
        raise ValueError(f"Invalid time value: {val!r}")
    s = val.strip()
    if s == "@START":
        return 0.0
    if s == "@END":
        return round(duration, 3)
    m = ANCHOR_RE.match(s)
    if not m:
        raise ValueError(f"Cannot parse time anchor: {val!r}")
    word_raw, occ_s, off_s = m.group(1), m.group(2), m.group(3)
    key = normalize_word(word_raw)
    occ = int(occ_s) if occ_s else 1
    offset = float(off_s) if off_s else 0.0
    hits = widx.get(key, [])
    if len(hits) < occ:
        raise ValueError(f"Anchor '{val}' not found (word '{key}' has {len(hits)} occurrences)")
    pos, item = hits[occ - 1]
    t = max(0.0, round(item["s"] + offset, 3))
    log.append(f"  {val:24s} -> {t:6.2f}s | ... {context_around(words, pos)} ...")
    return t


def resolve_recursive(obj, words, widx, duration, log):
    if isinstance(obj, dict):
        out = {}
        for k, v in obj.items():
            if k in ("t", "from", "to", "start", "end", "until", "at") and isinstance(v, (str, int, float)):
                out[k] = resolve_time(v, words, widx, duration, log)
            else:
                out[k] = resolve_recursive(v, words, widx, duration, log)
        return out
    if isinstance(obj, list):
        return [resolve_recursive(x, words, widx, duration, log) for x in obj]
    return obj


def check_plan(plan: dict) -> list[str]:
    warnings = []
    cast_ids = {c["id"] for c in plan.get("cast", [])}
    shots = plan.get("shots", [])
    prev_size = None
    for i, sh in enumerate(shots):
        if not sh.get("why"):
            warnings.append(f"Shot {i}: missing 'why' reason")
        dur = sh.get("to", 0) - sh.get("from", 0)
        stations = sh.get("stations", [])
        if len(stations) <= 1 and dur > 3.05:
            warnings.append(f"Shot {i} ({sh.get('from'):.2f}-{sh.get('to'):.2f}s): single static station over 3s ({dur:.2f}s)")
        size = stations[0].get("size") if stations else sh.get("size")
        if size in ("cu", "close") and prev_size in ("cu", "close"):
            warnings.append(f"Shot {i}: two close-ups in a row")
        prev_size = size
    for cid, beats in plan.get("beats", {}).items():
        if cid not in cast_ids:
            warnings.append(f"Beats reference unknown character '{cid}'")
    return warnings


def resolve_plan(story_dir: Path) -> Path:
    words_path = story_dir / "words.json"
    plan_path = story_dir / "plan.json"
    words = json.loads(words_path.read_text(encoding="utf-8"))
    plan = json.loads(plan_path.read_text(encoding="utf-8"))
    duration = words[-1]["e"] + 0.35 if words else 5.0
    widx = build_word_index(words)
    log: list[str] = []

    resolved = resolve_recursive(plan, words, widx, duration, log)
    resolved["duration"] = round(duration, 3)

    out_path = story_dir / "plan_resolved.json"
    out_path.write_text(json.dumps(resolved, ensure_ascii=False, indent=2), encoding="utf-8")

    print("Resolved anchors:")
    for line in log:
        print(line)

    warns = check_plan(resolved)
    if warns:
        print("\nPlan warnings:")
        for w in warns:
            print("  !", w)
    else:
        print("\nPlan checks: OK")
    return out_path


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/plan_resolver.py <story_dir>")
        sys.exit(1)
    resolve_plan(Path(sys.argv[1]))
