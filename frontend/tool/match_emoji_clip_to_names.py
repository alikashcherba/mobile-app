#!/usr/bin/env python3
"""
НЕ РЕКОМЕНДУЕТСЯ для плоских цветных эмодзи: CLIP даёт случайные подписи
(«grinning face» -> «dragon», «star-struck» -> «black truck») — модель не для таких иконок.

Для списка имён из файла используйте вместо этого:
  python tool/match_emoji_names_fuzzy.py

Зависимости:
  pip install open_clip_torch torch torchvision pillow tqdm

Запуск (только если осознанно экспериментируете):
  python tool/match_emoji_clip_to_names.py [путь_к_txt]
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path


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


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    ap = argparse.ArgumentParser()
    ap.add_argument(
        "names_file",
        nargs="?",
        default=r"C:\Users\vsevo\Downloads\emoji_names_single_line.txt",
        help="Файл со списком имён через запятую",
    )
    ap.add_argument("--dry-run", action="store_true", help="Только mapping.json, без переименования")
    ap.add_argument("--batch", type=int, default=48, help="Размер батча изображений")
    args = ap.parse_args()

    try:
        import torch
        import open_clip
        from PIL import Image
        from tqdm import tqdm
    except ImportError:
        print(
            "Нужны пакеты: pip install open_clip_torch torch torchvision pillow tqdm",
            file=sys.stderr,
        )
        sys.exit(1)

    names_path = Path(args.names_file)
    if not names_path.is_file():
        print(f"Нет файла: {names_path}", file=sys.stderr)
        sys.exit(1)

    manifest_path = root / "assets" / "emoji" / "manifest.txt"
    flat_dir = root / "assets" / "emoji" / "flat"
    if not manifest_path.is_file():
        print(f"Нет {manifest_path}", file=sys.stderr)
        sys.exit(1)

    unique_names = parse_user_names(names_path.read_text(encoding="utf-8"))
    print(f"Уникальных подписей в списке: {len(unique_names)}")

    rels = [
        ln.strip()
        for ln in manifest_path.read_text(encoding="utf-8").splitlines()
        if ln.strip() and not ln.startswith("#")
    ]
    print(f"Файлов в manifest: {len(rels)}")

    for rel in rels:
        p = root / rel.replace("/", os.sep)
        if not p.is_file():
            print(f"Нет файла: {p}", file=sys.stderr)
            sys.exit(1)

    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"Устройство: {device}")

    model, _, preprocess = open_clip.create_model_and_transforms(
        "ViT-B-32", pretrained="laion2b_s34b_b79k"
    )
    model = model.to(device).eval()
    tokenizer = open_clip.get_tokenizer("ViT-B-32")

    def text_embed_one(label: str) -> torch.Tensor:
        # Несколько шаблонов — усредняем (эмодзи в стиле «картинка»)
        prompts = [
            label[:200],
            f"emoji of {label}"[:200],
            f"{label} emoji"[:200],
        ]
        with torch.no_grad():
            tokens = tokenizer(prompts).to(device)
            tfeat = model.encode_text(tokens)
            tfeat = tfeat / tfeat.norm(dim=-1, keepdim=True)
            return tfeat.mean(dim=0)

    print("Текстовые эмбеддинги…")
    text_stack = torch.stack([text_embed_one(n) for n in tqdm(unique_names)])
    text_stack = text_stack / text_stack.norm(dim=-1, keepdim=True)

    print("Изображения…")
    img_feats: list[torch.Tensor] = []
    bs = args.batch
    for i in tqdm(range(0, len(rels), bs)):
        batch_paths = [root / rel.replace("/", os.sep) for rel in rels[i : i + bs]]
        tensors = []
        for bp in batch_paths:
            im = Image.open(bp).convert("RGB")
            tensors.append(preprocess(im))
        batch = torch.stack(tensors).to(device)
        with torch.no_grad():
            feat = model.encode_image(batch)
            feat = feat / feat.norm(dim=-1, keepdim=True)
        img_feats.append(feat.cpu())
    img_matrix = torch.cat(img_feats, dim=0)

    # Косинус = скалярное произведение нормированных векторов
    sim = img_matrix @ text_stack.T
    best_idx = sim.argmax(dim=1).tolist()
    best_score = sim.max(dim=1).values.tolist()

    rows: list[dict] = []
    for rel, bi, sc in zip(rels, best_idx, best_score):
        picked = unique_names[bi]
        rows.append(
            {
                "old_rel": rel,
                "picked_label": picked,
                "score": round(float(sc), 4),
            }
        )

    mapping_json = root / "tool" / "emoji_clip_mapping.json"
    import json

    mapping_json.write_text(
        json.dumps(rows, ensure_ascii=False, indent=0), encoding="utf-8"
    )
    print(f"Записано {mapping_json} (посмотрите score — чем выше, тем увереннее)")

    if args.dry_run:
        print("Dry-run: переименование пропущено.")
        return

    # Уникальные slug при коллизиях
    used: dict[str, int] = {}
    planned: list[tuple[str, str, str]] = []  # old_abs, new_rel, label

    for r in rows:
        base = slugify(r["picked_label"])
        used[base] = used.get(base, 0) + 1
        n = used[base]
        slug = base if n == 1 else f"{base}_{n}"
        new_rel = f"assets/emoji/flat/{slug}.png"
        old_abs = root / r["old_rel"].replace("/", os.sep)
        planned.append((str(old_abs), new_rel, r["picked_label"]))

    tmp: dict[str, str] = {}
    t = 0
    for old_abs, _, _ in planned:
        tmp[old_abs] = str(flat_dir / f"__clip_tmp_{t:05d}.png")
        t += 1

    print("Переименование (двухфазное)…")
    for old, tp in tmp.items():
        os.replace(old, tp)

    for old_abs, new_rel, _ in planned:
        dest = root / new_rel.replace("/", os.sep)
        os.replace(tmp[old_abs], dest)

    manifest_path.write_text(
        "\n".join(p[1] for p in planned) + "\n", encoding="utf-8"
    )

    kw_path = root / "assets" / "emoji" / "emoji_keywords.txt"
    lines_kw = ["# path<TAB>слова для поиска (CLIP + подпись)"]
    for _, new_rel, label in planned:
        low = re.sub(r"[^a-z0-9]+", " ", label.lower()).strip()
        sw = slugify(label).replace("_", " ")
        lines_kw.append(f"{new_rel}\t{label} {low} {sw}")
    kw_path.write_text("\n".join(lines_kw) + "\n", encoding="utf-8")

    print("Готово: manifest.txt, emoji_keywords.txt, flat/*.png")


if __name__ == "__main__":
    main()
