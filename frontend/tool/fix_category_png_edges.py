#!/usr/bin/env python3
"""Clean category PNGs: remove checkerboard trapped in holes, soften dark fringes."""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation, binary_erosion, gaussian_filter, label, uniform_filter


def _rgb_chroma_lum(rgb: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    r = rgb[..., 0].astype(np.float32)
    g = rgb[..., 1].astype(np.float32)
    b = rgb[..., 2].astype(np.float32)
    mx = np.maximum(np.maximum(r, g), b)
    mn = np.minimum(np.minimum(r, g), b)
    chroma = mx - mn
    lum = (r + g + b) / 3.0
    return chroma, lum


def _grow_from_chroma_seeds(
    rgb: np.ndarray,
    alpha: np.ndarray,
    *,
    chroma_thresh: int = 18,
    alpha_seed: int = 115,
    alpha_walk: int = 38,
) -> np.ndarray:
    """All pixels connected (4-neigh) to saturated seeds through alpha_walk."""
    chroma, _ = _rgb_chroma_lum(rgb)
    seed = (alpha >= alpha_seed) & (chroma >= chroma_thresh)
    if not np.any(seed):
        seed = (alpha >= alpha_seed) & (chroma >= 12)

    mask = seed.astype(bool)
    struct = np.ones((3, 3), dtype=bool)
    walk = alpha >= alpha_walk
    prev = -1
    while mask.sum() != prev:
        prev = int(mask.sum())
        mask = binary_dilation(mask, structure=struct) & walk
    return mask


def _checkerboard_trapped(
    rgb: np.ndarray,
    alpha: np.ndarray,
    object_mask: np.ndarray,
) -> np.ndarray:
    """Baked transparency grid: neutral, bright, textured inside object silhouette."""
    chroma, lum = _rgb_chroma_lum(rgb)
    trapped = np.zeros_like(object_mask, dtype=bool)
    for size, thr in ((5, 5.8), (9, 4.6), (13, 3.8)):
        lum_f = uniform_filter(lum, size=size)
        lum_sq_f = uniform_filter(lum**2, size=size)
        local_std = np.sqrt(np.maximum(lum_sq_f - lum_f**2, 0.0))
        trapped |= (
            object_mask
            & (chroma < 24)
            & (alpha > 82)
            & (lum > 138)
            & (lum < 249)
            & (local_std > thr)
        )
    return trapped


def _outside_walk(alpha: np.ndarray, walk_thresh: int = 92) -> np.ndarray:
    """Pixels reachable from image border through alpha < walk_thresh."""
    walk = alpha < walk_thresh
    mask = np.zeros_like(walk, dtype=bool)
    mask[0, :] |= walk[0, :]
    mask[-1, :] |= walk[-1, :]
    mask[:, 0] |= walk[:, 0]
    mask[:, -1] |= walk[:, -1]
    struct = np.ones((3, 3), dtype=bool)
    prev = -1
    while int(mask.sum()) != prev:
        prev = int(mask.sum())
        mask = binary_dilation(mask, structure=struct) & walk
    return mask


def _trapped_gloss_holes(
    rgb: np.ndarray,
    alpha: np.ndarray,
    *,
    min_area: int = 90,
    max_area: int = 5000,
) -> np.ndarray:
    """
    Bright, low-chroma regions fully surrounded by opaque matte (kettlebell handle,
    palette thumb hole). Safe only for assets without large white interior (not books).
    """
    chroma, lum = _rgb_chroma_lum(rgb)
    outside = _outside_walk(alpha, 92)
    trapped = (alpha > 100) & ~outside
    cand = trapped & (chroma < 30) & (lum > 134) & (lum < 252)
    labeled, n = label(cand)
    kill = np.zeros_like(cand, dtype=bool)
    for i in range(1, n + 1):
        m = labeled == i
        area = int(m.sum())
        if min_area <= area <= max_area:
            kill |= m
    return kill


def _defringe_alpha(alpha: np.ndarray, rgb: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Trim halo (dark + light), unpremultiply semi-transparent dark edge pixels."""
    a = alpha.astype(np.uint8).copy()
    r, g, b = rgb[..., 0].copy(), rgb[..., 1].copy(), rgb[..., 2].copy()
    chroma, lum = _rgb_chroma_lum(np.stack([r, g, b], axis=-1))

    hard = a > 128
    if np.any(hard):
        e1 = binary_erosion(hard)
        e2 = binary_erosion(e1)
        outer_ring = hard & ~e1
        inner_ring = e1 & ~e2
        a[outer_ring] = (a[outer_ring].astype(np.float32) * 0.78).astype(np.uint8)
        light = outer_ring & (chroma < 36) & (lum > 172)
        a[light] = (a[light].astype(np.float32) * 0.45).astype(np.uint8)
        light2 = inner_ring & (chroma < 30) & (lum > 182)
        a[light2] = (a[light2].astype(np.float32) * 0.65).astype(np.uint8)

    af = a.astype(np.float32) / 255.0
    t = np.clip(af, 0.04, 1.0)
    edge = (a > 12) & (a < 252)
    dark = lum < 72
    fix = edge & dark
    if np.any(fix):
        r[fix] = np.clip(r[fix].astype(np.float32) / t[fix], 0, 255).astype(np.uint8)
        g[fix] = np.clip(g[fix].astype(np.float32) / t[fix], 0, 255).astype(np.uint8)
        b[fix] = np.clip(b[fix].astype(np.float32) / t[fix], 0, 255).astype(np.uint8)

    a2 = gaussian_filter(a.astype(np.float32), sigma=0.48)
    a2 = np.where(a > 4, a2, 0.0)
    a_out = np.clip(np.round(a2), 0, 255).astype(np.uint8)
    return a_out, np.stack([r, g, b], axis=-1)


def fix_png(path: Path) -> None:
    img = Image.open(path).convert("RGBA")
    a = np.array(img)
    rgb, alpha = a[..., :3], a[..., 3].astype(np.int16)

    grown = _grow_from_chroma_seeds(rgb, alpha)
    trapped = _checkerboard_trapped(rgb, alpha, grown)
    keep = grown & ~trapped

    gloss_holes = np.zeros_like(keep, dtype=bool)
    if path.stem in {"cat_fitness", "cat_creative"}:
        gloss_holes = _trapped_gloss_holes(rgb, alpha)
        keep &= ~gloss_holes

    new_a = alpha.copy().astype(np.uint8)
    new_a[~keep] = 0
    new_a[gloss_holes] = 0
    new_rgb = rgb.copy()

    new_a, new_rgb = _defringe_alpha(new_a, new_rgb)

    out = np.dstack([new_rgb, new_a])
    Image.fromarray(out, "RGBA").save(path, optimize=True)


def main() -> None:
    root = Path(__file__).resolve().parents[1] / "assets" / "images" / "categories"
    paths = sorted(root.glob("cat_*.png"))
    if not paths:
        print("No cat_*.png under", root, file=sys.stderr)
        sys.exit(1)
    for p in paths:
        fix_png(p)
        print("fixed", p.name)


if __name__ == "__main__":
    main()
