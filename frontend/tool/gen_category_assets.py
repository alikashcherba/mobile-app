"""Generates category placeholder PNGs (gradient + soft 3D-style highlights)."""
from __future__ import annotations

import math
import os

from PIL import Image, ImageDraw

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "images", "categories")

# (filename_stem, hex1, hex2) — match lib/data/challenge_categories.dart
SPECS = [
    ("cat_fitness", 0x0D9488, 0x34D399),
    ("cat_study", 0x4F46E5, 0x818CF8),
    ("cat_habits", 0xEA580C, 0xFBBF24),
    ("cat_food", 0xDC2626, 0xF87171),
    ("cat_social", 0x7C3AED, 0xC084FC),
    ("cat_creative", 0xDB2777, 0xF472B6),
]


def hex_rgb(h: int) -> tuple[int, int, int]:
    return ((h >> 16) & 0xFF, (h >> 8) & 0xFF, h & 0xFF)


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def lerp_c(
    c1: tuple[int, int, int], c2: tuple[int, int, int], t: float
) -> tuple[int, int, int]:
    return (
        int(lerp(c1[0], c2[0], t)),
        int(lerp(c1[1], c2[1], t)),
        int(lerp(c1[2], c2[2], t)),
    )


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    w, h = 512, 512
    for stem, h1, h2 in SPECS:
        c1, c2 = hex_rgb(h1), hex_rgb(h2)
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        px = img.load()
        # Diagonal linear gradient
        for y in range(h):
            for x in range(w):
                t = (x * 0.55 + y * 0.45) / (w + h) * 1.35
                t = min(1.0, max(0.0, t))
                r, g, b = lerp_c(c1, c2, t)
                px[x, y] = (r, g, b, 255)

        overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        dr = ImageDraw.Draw(overlay)
        # Soft "gloss" ellipses (pseudo-3D)
        cx, cy = w * 0.62, h * 0.28
        for i in range(120, 0, -3):
            a = int(55 * (1 - i / 120) ** 2)
            dr.ellipse(
                [cx - i, cy - i * 0.55, cx + i, cy + i * 0.55],
                fill=(255, 255, 255, a),
            )
        cx2, cy2 = w * 0.25, h * 0.72
        for i in range(90, 0, -4):
            a = int(35 * (1 - i / 90) ** 2)
            dr.ellipse(
                [cx2 - i * 0.7, cy2 - i, cx2 + i * 0.7, cy2 + i],
                fill=(255, 255, 255, a),
            )
        img = Image.alpha_composite(img, overlay)

        # Subtle vignette (darken edges)
        black = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        bpx = black.load()
        for y in range(h):
            for x in range(w):
                dx = (x - w / 2) / (w / 2)
                dy = (y - h / 2) / (h / 2)
                d = math.sqrt(dx * dx + dy * dy)
                edge = min(1.0, max(0.0, d - 0.35) / 0.65)
                bpx[x, y] = (0, 0, 0, int(70 * edge**1.5))
        img = Image.alpha_composite(img, black)

        out = os.path.join(OUT_DIR, f"{stem}.png")
        img.save(out, "PNG", optimize=True)
        print(out)


if __name__ == "__main__":
    main()
