#!/usr/bin/env python3
"""Circuit board wallpaper in the Cyberdream palette, and the trace data for its animation.

Writes into <out dir>:
  circuit.png       the picture, 3440x1440 (the 16:9 laptop panel shows its centre)
  circuit-data.png  per pixel near a trace: position along the trace (R, G), tint and id (B)
  circuit-glow.png  1 on a trace, fading to 0 about 7 px away; 0 = no trace

The layout is seeded: every run, at any scale, gives the same board. Needs numpy and Pillow:
  python -m venv /tmp/wp && /tmp/wp/bin/pip install numpy pillow
  /tmp/wp/bin/python generate.py .
Then rebuild the shader if circuit.frag changed (see its header).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
S = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0  # 0.5 for a quick preview
W, H = int(3440 * S), int(1440 * S)


def hexrgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


# Cyberdream, as in hypr/theme.lua
C = {k: hexrgb(v) for k, v in dict(bg="16181a", blue="5ea1ff", purple="bd5eff", cyan="5ef1ff").items()}
DIRS = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    out = np.empty(np.shape(t) + (3,))
    for ch in range(3):
        out[..., ch] = np.interp(t, [p for p, _ in stops], [c[ch] for _, c in stops])
    return out


def to_img(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))


def from_img(im):
    return np.asarray(im, dtype=float) / 255


def bloom(a, radius, strength):
    """Screen-blend a blurred copy: glow around the bright lines."""
    blur = from_img(to_img(a).filter(ImageFilter.GaussianBlur(radius * S)))
    return 1 - (1 - a) * (1 - np.clip(blur * strength, 0, 1))


def vignette(a, k):
    y, x = np.mgrid[0:H, 0:W]
    d = np.sqrt(((x - W / 2) / (W / 2)) ** 2 * 0.7 + ((y - H / 2) / (H / 2)) ** 2 * 0.5)
    v = np.clip(d, 0, 1)[..., None] ** 2 * k
    return a * (1 - v) + C["bg"] * v


def smooth_noise(cells, seed, size):
    """Value noise: a coarse random grid upsampled bicubically, in 0..1."""
    w, h = size
    g = np.random.default_rng(seed).random((max(2, int(h / w * cells)), cells)).astype(np.float32)
    n = np.asarray(Image.fromarray(g, mode="F").resize((w, h), Image.BICUBIC))
    return (n - n.min()) / (n.max() - n.min())


def board():
    """Draw the board; return the picture and the traces as (cells, tint) lists."""
    ss = 2  # supersampling for anti-aliased lines
    g = int(26 * S)
    cols, rows = W // g, H // g
    occ = np.zeros((rows + 1, cols + 1), bool)
    rng = np.random.default_rng(5)
    img = Image.new("RGB", (W * ss, H * ss), 0)
    dr = ImageDraw.Draw(img)
    tint_map = smooth_noise(4, 9, (cols + 1, rows + 1))
    traces = []

    def colour(cx, cy, level):
        t = tint_map[min(cy, rows), min(cx, cols)]
        base = ramp(t, [(0, C["blue"]), (0.6, C["purple"]), (1, C["cyan"])])
        return tuple(int(v * 255 * level) for v in base)

    def pt(c):
        return (c[0] * g * ss + g * ss // 2, c[1] * g * ss + g * ss // 2)

    def trace(start, d, length, level):
        path, cell = [start], start
        for _ in range(length):
            if rng.random() < 0.12:
                d = (d + rng.choice([-1, 1])) % 8
            nxt = (cell[0] + DIRS[d][0], cell[1] + DIRS[d][1])
            if not (0 <= nxt[0] <= cols and 0 <= nxt[1] <= rows) or occ[nxt[1], nxt[0]]:
                break
            path.append(nxt)
            occ[nxt[1], nxt[0]] = True
            cell = nxt
        if len(path) < 3:
            return
        traces.append((path, tint_map[min(path[0][1], rows), min(path[0][0], cols)]))
        col = colour(*path[0], level)
        dr.line([pt(c) for c in path], fill=col, width=int(2.2 * S * ss) or 1, joint="curve")
        r = int(5 * S * ss) or 2
        ex, ey = pt(path[-1])
        dr.ellipse([ex - r, ey - r, ex + r, ey + r], outline=col, width=int(2 * S * ss) or 1)
        sx, sy = pt(path[0])
        r2 = int(3 * S * ss) or 1
        dr.ellipse([sx - r2, sy - r2, sx + r2, sy + r2], fill=col)

    # chips with their pins first (their traces start at the chip), then free traces
    for _ in range(7):
        w, h = rng.integers(5, 11), rng.integers(3, 7)
        x0, y0 = rng.integers(2, cols - w - 2), rng.integers(2, rows - h - 2)
        if occ[y0 - 1:y0 + h + 2, x0 - 1:x0 + w + 2].any():
            continue
        occ[y0:y0 + h + 1, x0:x0 + w + 1] = True
        level = rng.uniform(0.5, 0.9)
        (ax, ay), (bx, by) = pt((x0, y0)), pt((x0 + w, y0 + h))
        dr.rounded_rectangle([ax, ay, bx, by], radius=int(6 * S * ss), fill=tuple(int(v * 255 * 0.06) for v in C["purple"]),
                             outline=colour(x0, y0, level), width=int(2 * S * ss) or 1)
        for px in range(x0 + 1, x0 + w):
            trace((px, y0), 6, rng.integers(4, 30), level * rng.uniform(0.5, 1))
            trace((px, y0 + h), 2, rng.integers(4, 30), level * rng.uniform(0.5, 1))
        for py in range(y0 + 1, y0 + h):
            trace((x0, py), 4, rng.integers(4, 30), level * rng.uniform(0.5, 1))
            trace((x0 + w, py), 0, rng.integers(4, 30), level * rng.uniform(0.5, 1))
    for _ in range(9600):
        cx, cy = rng.integers(0, cols), rng.integers(0, rows)
        if occ[cy, cx]:
            continue
        occ[cy, cx] = True
        d = rng.choice([0, 2, 4, 6]) if rng.random() < 0.7 else rng.integers(0, 8)
        level = rng.choice([0.22, 0.35, 0.6, 1.0], p=[0.45, 0.3, 0.17, 0.08])
        trace((cx, cy), d, rng.integers(5, 45), level)
    a = C["bg"] + from_img(img.resize((W, H), Image.LANCZOS))
    return vignette(bloom(np.clip(a, 0, 1), 8, 0.6), 0.55), traces, g


def trace_data(traces, g):
    """Data and glow images read by circuit.frag; both lossless and aligned with the picture.

    data, R and G: 16-bit position along the trace in cells x 128, plus a random offset per trace
          so that pulses do not line up; B: tint level (2 high bits, 0 blue .. 3 cyan) and trace
          id (6 bits), which picks the traces carrying pulses
    """
    rng = np.random.default_rng(55)
    data = Image.new("RGB", (W, H), 0)
    dd = ImageDraw.Draw(data)
    core = Image.new("L", (W, H), 0)
    dc = ImageDraw.Draw(core)
    step = max(2.0, 4 * S)

    prepared = []
    for cells, tint in traces:
        pts = [(c[0] * g + g / 2, c[1] * g + g / 2) for c in cells]
        b = (min(3, int(tint * 4)) << 6) | int(rng.integers(0, 64))
        segs, arc = [], rng.uniform(0, 380)
        for (c0, c1), (p0, p1) in zip(zip(cells, cells[1:]), zip(pts, pts[1:])):
            length = np.hypot(c1[0] - c0[0], c1[1] - c0[1])
            n = max(1, int(np.ceil(np.hypot(p1[0] - p0[0], p1[1] - p0[1]) / step)))
            for k in range(n):
                q0 = (p0[0] + (p1[0] - p0[0]) * k / n, p0[1] + (p1[1] - p0[1]) * k / n)
                q1 = (p0[0] + (p1[0] - p0[0]) * (k + 1) / n, p0[1] + (p1[1] - p0[1]) * (k + 1) / n)
                v = int((arc + length * (k + 0.5) / n) * 128)
                segs.append((q0, q1, (v >> 8, v & 255, b)))
            arc += length
        prepared.append((pts, segs))
        dc.line(pts, fill=255, width=max(1, int(2.2 * S)), joint="curve")
    # widest first: trace centres, drawn last, win where the glows of two traces overlap
    for width in (14 * S, 7 * S, 3 * S):
        w = max(1, int(round(width)))
        for pts, segs in prepared:
            for q0, q1, rgb in segs:
                dd.line([q0, q1], fill=rgb, width=w)
            for (x, y), rgb in ((pts[0], segs[0][2]), (pts[-1], segs[-1][2])):
                r = max(w / 2, 6 * S)
                dd.ellipse([x - r, y - r, x + r, y + r], fill=rgb)
    c = np.asarray(core, dtype=float) / 255
    blur = np.asarray(core.filter(ImageFilter.GaussianBlur(4 * S)), dtype=float) / 255
    glow = np.clip(np.maximum(c, blur * 2.2), 0, 1)
    glow[np.asarray(data).sum(-1) == 0] = 0
    return data, Image.fromarray((glow * 255 + 0.5).astype(np.uint8))


if __name__ == "__main__":
    picture, traces, cell = board()
    data, glow = trace_data(traces, cell)
    to_img(picture).save(os.path.join(OUT, "circuit.png"), optimize=True)
    data.save(os.path.join(OUT, "circuit-data.png"), optimize=True)
    glow.save(os.path.join(OUT, "circuit-glow.png"), optimize=True)
    print(f"{len(traces)} traces, {W}x{H} -> {OUT}")
