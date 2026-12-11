#!/usr/bin/env python3
"""
Сопоставляет эмодзи с вашим списком имён БЕЗ просмотра картинок:
для каждого символа берётся официальное имя из emoji-test.txt (как в Unicode),
затем из вашего comma-separated файла выбирается наиболее похожая строка
(SequenceMatcher). Так подписи из вашего файла попадают в имена там, где
формулировки близки (например «smiling face with heart-shaped eyes»).

Запуск из brian_app:
  python tool/match_emoji_names_fuzzy.py [путь_к_emoji_names_single_line.txt]

Опции:
  --min-ratio 0.48   ниже — оставляем имя из emoji-test для slug
  --dry-run
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from pathlib import Path

try:
    from rapidfuzz import fuzz, process as rf_process
except ImportError:
    rf_process = None  # type: ignore[misc, assignment]

from difflib import SequenceMatcher


def slugify(s: str) -> str:
    t = re.sub(r"[^a-z0-9]+", "_", s.lower())
    t = re.sub(r"_+", "_", t).strip("_")
    if len(t) > 100:
        t = t[:100].rstrip("_")
    return t or "emoji"


def parse_user_names(text: str) -> list[str]:
    merged = re.sub(r"[\r\n]+", " ", text).strip()
    parts = [x.strip() for x in merged.split(",") if x.strip()]
    seen: set[str] = set()
    out: list[str] = []
    for p in parts:
        k = p.lower()
        if k not in seen:
            seen.add(k)
            out.append(p)
    return out


def parse_cldr(text: str) -> list[tuple[str, str]]:
    """(hex_key, official_name) в порядке fully-qualified."""
    rows: list[tuple[str, str]] = []
    for raw in text.split("\n"):
        line = raw.rstrip()
        if "; fully-qualified" not in line:
            continue
        h = line.find("#")
        if h < 0:
            continue
        after = line[h + 1 :].strip()
        m = re.search(r"\bE\d+\.\d+\b", after)
        if not m:
            continue
        name = after[m.end() :].strip()
        if not name:
            continue
        left = line.split(";")[0].strip()
        hex_key = left.replace(" ", "_").lower()
        rows.append((hex_key, name))
    return rows


_STOP = frozenset(
    "a an the of and or with in on at to for from by as is are was were be been being".split()
)


def _keywords(s: str) -> set[str]:
    s = re.sub(r"[^a-z0-9\s]", " ", s.lower())
    return {w for w in s.split() if len(w) > 2 and w not in _STOP}


def _word_coverage(official: str, pick: str) -> float:
    """Доля «смысловых» слов из official, которые есть в pick (не путать hearts/horns)."""
    ko, kp = _keywords(official), _keywords(pick)
    if not ko:
        return 1.0
    return len(ko & kp) / len(ko)


def best_fuzzy(official: str, candidates: list[str]) -> tuple[str, float]:
    if rf_process is not None:
        hit = rf_process.extractOne(
            official,
            candidates,
            scorer=fuzz.token_sort_ratio,
        )
        if hit is None:
            return candidates[0], 0.0
        return hit[0], hit[1] / 100.0
    o = official.lower()
    best_c, best_r = candidates[0], 0.0
    for c in candidates:
        r = SequenceMatcher(None, o, c.lower()).ratio()
        if r > best_r:
            best_r, best_c = r, c
    return best_c, best_r


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "names_file",
        nargs="?",
        default=r"C:\Users\vsevo\Downloads\emoji_names_single_line.txt",
    )
    ap.add_argument(
        "--min-ratio",
        type=float,
        default=0.58,
        help="Мин. token_sort_ratio (0..1) для кандидата из вашего списка",
    )
    ap.add_argument(
        "--min-word-cover",
        type=float,
        default=0.72,
        help="Мин. доля слов из Unicode-имени, присутствующих в выбранной подписи",
    )
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    root = Path(__file__).resolve().parents[1]
    names_path = Path(args.names_file)
    if not names_path.is_file():
        print(f"Нет файла: {names_path}", file=sys.stderr)
        sys.exit(1)

    manifest_path = root / "assets" / "emoji" / "manifest.txt"
    test_path = root / "tool" / "data" / "emoji-test.txt"
    flat_dir = root / "assets" / "emoji" / "flat"

    cldr_all = parse_cldr(test_path.read_text(encoding="utf-8"))
    rels = [
        ln.strip()
        for ln in manifest_path.read_text(encoding="utf-8").splitlines()
        if ln.strip() and not ln.startswith("#")
    ]
    n = len(rels)
    cldr = cldr_all[:n]

    user_list = parse_user_names(names_path.read_text(encoding="utf-8"))
    print(f"manifest: {n} files, user name list: {len(user_list)} entries")

    rows_out: list[dict] = []
    planned: list[tuple[str, str, str, float]] = []  # old_abs, new_rel, label, ratio

    used_slugs: dict[str, int] = {}

    for i, rel in enumerate(rels):
        official = cldr[i][1]
        pick, ratio = best_fuzzy(official, user_list)
        cover = _word_coverage(official, pick)
        if ratio < args.min_ratio or cover < args.min_word_cover:
            label = official
            used_fuzzy = False
        else:
            label = pick
            used_fuzzy = True

        base = slugify(label)
        used_slugs[base] = used_slugs.get(base, 0) + 1
        nu = used_slugs[base]
        slug = base if nu == 1 else f"{base}_{nu}"
        new_rel = f"assets/emoji/flat/{slug}.png"

        old_abs = str(root / rel.replace("/", os.sep))
        planned.append((old_abs, new_rel, label, ratio))
        rows_out.append(
            {
                "index": i,
                "old_rel": rel,
                "new_rel": new_rel,
                "emoji_test_name": official,
                "picked_label": label,
                "from_user_list": used_fuzzy,
                "fuzzy_ratio": round(ratio, 4),
                "word_coverage": round(cover, 4),
            }
        )

    matched = sum(1 for r in rows_out if r["from_user_list"])
    print(
        f"From your list (ratio>={args.min_ratio}, word_cover>={args.min_word_cover}): "
        f"{matched} / {n}; else emoji-test name."
    )

    (root / "tool" / "emoji_fuzzy_mapping.json").write_text(
        json.dumps(rows_out, ensure_ascii=False, indent=2), encoding="utf-8"
    )

    if args.dry_run:
        print("Dry-run: no renames. See tool/emoji_fuzzy_mapping.json")
        return

    tmp: dict[str, str] = {}
    t = 0
    for old_abs, _, _, _ in planned:
        tmp[old_abs] = str(flat_dir / f"__fz_{t:05d}.png")
        t += 1

    for old, tp in tmp.items():
        os.replace(old, tp)

    for old_abs, new_rel, _, _ in planned:
        dest = root / new_rel.replace("/", os.sep)
        os.replace(tmp[old_abs], dest)

    manifest_path.write_text("\n".join(p[1] for p in planned) + "\n", encoding="utf-8")

    kw_path = root / "assets" / "emoji" / "emoji_keywords.txt"
    lines_kw = ["# path<TAB>слова для поиска"]
    for _, new_rel, label, _ in planned:
        low = re.sub(r"[^a-z0-9]+", " ", label.lower()).strip()
        sw = slugify(label).replace("_", " ")
        lines_kw.append(f"{new_rel}\t{label} {low} {sw}")
    kw_path.write_text("\n".join(lines_kw) + "\n", encoding="utf-8")

    print("Done: manifest.txt, emoji_keywords.txt, flat/*.png")


if __name__ == "__main__":
    main()
