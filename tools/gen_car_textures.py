#!/usr/bin/env python3
"""Procedural PBR detail maps for the car (generated here, so no extra licence).
Run from the repo root: python3 tools/gen_car_textures.py
"""
import numpy as np
from PIL import Image, ImageFilter
import os

OUT = "assets/tex"
os.makedirs(OUT, exist_ok=True)
S = int(os.environ.get("TEXSIZE", "1024"))


def norm_from_height(h, strength=2.0):
    gy, gx = np.gradient(h)
    nx = -gx * strength
    ny = -gy * strength
    nz = np.ones_like(h)
    l = np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([nx / l * 0.5 + 0.5, ny / l * 0.5 + 0.5, nz / l * 0.5 + 0.5], axis=-1)
    return (np.clip(rgb, 0, 1) * 255).astype(np.uint8)


def save(arr, name):
    Image.fromarray(arr).save(os.path.join(OUT, name), optimize=True)
    print("wrote", name, arr.shape)


def carbon():
    cells = 96
    cw = S // cells
    yy, xx = np.mgrid[0:S, 0:S]
    ci = xx // cw
    cj = yy // cw
    horiz = ((ci + cj) // 2) % 2 == 0
    fx = np.sin(xx * (np.pi * 2.0 / (cw * 0.5))) * 0.5 + 0.5
    fy = np.sin(yy * (np.pi * 2.0 / (cw * 0.5))) * 0.5 + 0.5
    fib = np.where(horiz, fx, fy)
    rng = np.random.default_rng(7)
    h = fib * 0.55 + np.where(horiz, 1.0, 0.0) * 0.10 + rng.normal(0, 0.02, (S, S))
    save(norm_from_height(h, 1.6), "carbon_weave_normal.png")
    alb = 0.030 + fib * 0.028 + np.where(horiz, 0.006, 0.0)
    save((np.clip(np.stack([alb, alb * 0.99, alb * 1.03], -1), 0, 1) * 255).astype(np.uint8), "carbon_weave_albedo.png")
    save((np.clip(0.42 - fib * 0.16, 0, 1) * 255).astype(np.uint8), "carbon_weave_rough.png")


def voronoi_cells(size, count, seed):
    rng = np.random.default_rng(seed)
    pts = rng.random((count, 2)) * size
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    d1 = np.full((size, size), 1e9, dtype=np.float32)
    d2 = np.full((size, size), 1e9, dtype=np.float32)
    for px, py in pts:
        d = np.sqrt((xx - px) ** 2 + (yy - py) ** 2)
        m = d < d1
        d2 = np.where(m, d1, np.minimum(d2, d))
        d1 = np.where(m, d, d1)
    return d1, d2


def leather():
    d1, d2 = voronoi_cells(256, 90, 3)
    edge = np.clip((d2 - d1) / 6.0, 0, 1)
    edge = np.array(Image.fromarray((edge * 255).astype(np.uint8)).resize((S, S), Image.BICUBIC), dtype=np.float32) / 255.0
    rng = np.random.default_rng(11)
    grain = rng.normal(0, 1, (S, S)).astype(np.float32)
    grain = np.array(Image.fromarray(((grain * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(1.2)), dtype=np.float32) / 255.0
    h = edge * 0.8 + grain * 0.35
    save(norm_from_height(h, 1.1), "leather_normal.png")
    alb = 0.16 + edge * 0.05 + (grain - 0.5) * 0.03
    save((np.clip(np.stack([alb, alb * 0.96, alb * 0.93], -1), 0, 1) * 255).astype(np.uint8), "leather_albedo.png")
    save((np.clip(0.55 - edge * 0.18, 0, 1) * 255).astype(np.uint8), "leather_rough.png")


def orange_peel():
    rng = np.random.default_rng(5)
    n = rng.normal(0, 1, (S, S)).astype(np.float32)
    img = Image.fromarray(((n * 0.5 + 0.5) * 255).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6))
    save(norm_from_height(np.array(img, dtype=np.float32) / 255.0, 0.55), "paint_orangepeel_normal.png")


def brushed():
    rng = np.random.default_rng(9)
    rows = rng.normal(0, 1, (S, 1)).astype(np.float32)
    h = np.repeat(rows, S, axis=1) + rng.normal(0, 0.25, (S, S)).astype(np.float32)
    img = Image.fromarray(((h * 0.25 + 0.5) * 255).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6))
    save(norm_from_height(np.array(img, dtype=np.float32) / 255.0, 0.8), "brushed_metal_normal.png")


if __name__ == "__main__":
    carbon()
    leather()
    orange_peel()
    brushed()
