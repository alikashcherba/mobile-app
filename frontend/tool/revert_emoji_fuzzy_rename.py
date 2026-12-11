"""Откат match_emoji_names_fuzzy.py по tool/emoji_fuzzy_mapping.json."""
import json
import os
from pathlib import Path

def main():
    root = Path(__file__).resolve().parents[1]
    mapping = json.loads((root / "tool" / "emoji_fuzzy_mapping.json").read_text(encoding="utf-8"))
    flat = root / "assets" / "emoji" / "flat"
    tmp = {}
    t = 0
    for row in mapping:
        src = root / row["new_rel"].replace("/", os.sep)
        if not src.is_file():
            raise SystemExit(f"Missing {src}")
        tmp[str(src)] = str(flat / f"__rfz_{t:05d}.png")
        t += 1
    for s, tp in tmp.items():
        os.replace(s, tp)
    for row in mapping:
        dst = root / row["old_rel"].replace("/", os.sep)
        os.replace(tmp[str(root / row["new_rel"].replace("/", os.sep))], dst)
    manifest = root / "assets" / "emoji" / "manifest.txt"
    manifest.write_text("\n".join(r["old_rel"] for r in mapping) + "\n", encoding="utf-8")
    print("Fuzzy revert OK")

if __name__ == "__main__":
    main()
