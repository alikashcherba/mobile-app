"""Откат CLIP-переименования по tool/emoji_clip_mapping.json и текущему manifest."""
import json
import os
from pathlib import Path

def main():
    root = Path(__file__).resolve().parents[1]
    mapping = json.loads((root / "tool" / "emoji_clip_mapping.json").read_text(encoding="utf-8"))
    manifest_path = root / "assets" / "emoji" / "manifest.txt"
    cur = [ln.strip() for ln in manifest_path.read_text(encoding="utf-8").splitlines() if ln.strip() and not ln.startswith("#")]
    if len(cur) != len(mapping):
        raise SystemExit(f"manifest {len(cur)} != mapping {len(mapping)}")
    flat = root / "assets" / "emoji" / "flat"
    tmp = {}
    t = 0
    for new_rel, row in zip(cur, mapping):
        old_rel = row["old_rel"]
        a = root / new_rel.replace("/", os.sep)
        if not a.is_file():
            raise SystemExit(f"Нет {a}")
        tmp[str(a)] = flat / f"__rev_{t:05d}.png"
        t += 1
    for old, tp in tmp.items():
        os.replace(old, tp)
    for new_rel, row in zip(cur, mapping):
        old_rel = row["old_rel"]
        dest = root / old_rel.replace("/", os.sep)
        os.replace(tmp[str(root / new_rel.replace("/", os.sep))], dest)
    manifest_path.write_text("\n".join(row["old_rel"] for row in mapping) + "\n", encoding="utf-8")
    # keywords: минимально из имён файлов
    kw = root / "assets" / "emoji" / "emoji_keywords.txt"
    lines = ["# path<TAB>слова для поиска"]
    for row in mapping:
        rel = row["old_rel"]
        stem = Path(rel).stem.replace("_", " ")
        lines.append(f"{rel}\t{stem}")
    kw.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("Откат OK, manifest + keywords упрощены")

if __name__ == "__main__":
    main()
