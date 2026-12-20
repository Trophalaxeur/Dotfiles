#!/usr/bin/env python3
"""Pictures of the Cyberdream Grid Firefox theme: a laser grid world, made for vertical tabs.

With vertical tabs, the theme shows through a thin toolbar band at the top and the tab strip on
the left; the page hides the rest. Firefox scales the pictures with the UI
(layout.css.devPixelsPerPx), so nothing here assumes a window size. Frame layers, top one first
in manifest.json:

  top-beam.png   laser along the top window edge, repeated across
  left-beam.png  softer laser along the left window edge, cyan to purple downwards
  scene.png      anchored bottom left: synthwave horizon at the foot of the tab strip (perspective
                 floor, wireframe sun, glowing horizon)
  grid.png       seamless square of a faint grid with twinkling crossings, repeated everywhere
  newtab.png     New Tab wallpaper, the same world full size; uploaded by hand
  blank.png      1x1 transparent picture for the theme_frame slot

Light is drawn additively on black, then turned into colour + alpha so that it blends over the
frame colour. Needs Pillow (python-pillow), then from this directory:
  python make-theme.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageMath

HERE = Path(__file__).resolve().parent
FRAME = (0x03, 0x03, 0x06)  # theme frame colour, near black
CYAN, BLUE, PURPLE, MAGENTA = (0x5E, 0xF1, 0xFF), (0x5E, 0xA1, 0xFF), (0xBD, 0x5E, 0xFF), (0xFF, 0x5E, 0xF1)
GRID_WHITE = (0xCF, 0xEF, 0xFF)
CELL = 40  # flat grid spacing, px
SS = 2  # supersampling of drawn lines
random.seed(84)


# --- light helpers: images are additive light on black ----------------------------------------

def colour_image(size, stops, axis):
    """Colour gradient through (position 0..1, colour) stops, along "x" or "y"."""
    length = size[0] if axis == "x" else size[1]
    line = Image.new("RGB", (length, 1))
    for i in range(length):
        t = i / max(1, length - 1)
        for (t0, c0), (t1, c1) in zip(stops, stops[1:]):
            if t <= t1:
                k = (t - t0) / (t1 - t0) if t1 > t0 else 0
                line.putpixel((i, 0), tuple(round(a + (b - a) * k) for a, b in zip(c0, c1)))
                break
    if axis == "y":
        line = line.rotate(-90, expand=True)
    return line.resize(size, Image.NEAREST)


def tint(mask, colour):
    """Mask 0..255 times a colour (tuple) or a colour image."""
    if isinstance(colour, tuple):
        colour = Image.new("RGB", mask.size, colour)
    return ImageChops.multiply(colour, Image.merge("RGB", [mask] * 3))


def scale(image, factor):
    return image.point(lambda v: min(255, round(v * factor)))


def neon(mask, colour, glows, white=0.7):
    """Laser look: coloured mask, white hot core, glow steps (blur radius, strength)."""
    base = tint(mask, colour)
    lit = ImageChops.add(base, Image.merge("RGB", [mask.point(lambda v: round(255 * white * (v / 255) ** 3))] * 3))
    for radius, strength in glows:
        lit = ImageChops.screen(lit, scale(base.filter(ImageFilter.GaussianBlur(radius)), strength))
    return lit


def to_rgba(light, under=None):
    """Light on black to colour + alpha; `under` (RGBA) is composited below it."""
    r, g, b = light.split()
    alpha = ImageChops.lighter(ImageChops.lighter(r, g), b)
    safe = alpha.point(lambda v: max(v, 1))
    rgb = [ImageMath.lambda_eval(lambda a: a["c"] * 255 / a["m"], c=c, m=safe).convert("L") for c in (r, g, b)]
    out = Image.merge("RGBA", rgb + [alpha])
    return Image.alpha_composite(under, out) if under else out


def supersampled(size):
    mask = Image.new("L", (size[0] * SS, size[1] * SS), 0)
    return mask, ImageDraw.Draw(mask)


def down(mask, size):
    return mask.resize(size, Image.LANCZOS)


def lobes(length, cells, low, high, periodic=False):
    """1D value noise between low and high; periodic noise wraps around, for repeated pictures."""
    values = [random.random() for _ in range(cells if periodic else cells + 1)]
    out = []
    for i in range(length):
        t = i * cells / length
        k, f = int(t), (1 - math.cos(math.pi * (t - int(t)))) / 2
        a, b = values[k % len(values)], values[(k + 1) % len(values)]
        out.append(low + (high - low) * (a + (b - a) * f))
    return out


# --- flat grid --------------------------------------------------------------------------------

def grid_tile(tile=640, cell=CELL, base=0.05, peak=0.22, sparkles=0.35):
    """Seamless square of a faint grid, brighter near each crossing, with small twinkling crosses."""
    line = [round(255 * (base + peak * math.exp(-min(d, cell - d) / 3))) for d in range(cell)]
    mask = Image.new("L", (tile, tile), 0)
    for i in range(tile):
        for j in range(0, tile, cell):
            mask.putpixel((i, j), line[i % cell])
            mask.putpixel((j, i), line[i % cell])
    draw = ImageDraw.Draw(mask)
    for y in range(cell, tile, cell):  # never on the tile edges, so that no cross gets cut
        for x in range(cell, tile, cell):
            if random.random() < sparkles:
                v = round(255 * random.uniform(0.35, 1.0) ** 2)
                arm = random.choice((2, 3, 4))
                draw.line([(x - arm, y), (x + arm, y)], fill=v)
                draw.line([(x, y - arm), (x, y + arm)], fill=v)
    # glow on a 3x3 mosaic, so that it wraps around the tile edges
    mosaic = tiled(mask, (tile * 3, tile * 3))
    return neon(mosaic, GRID_WHITE, [(2, 0.6)], white=0.3).crop((tile, tile, tile * 2, tile * 2))


def tiled(image, size):
    out = Image.new(image.mode, size)
    for y in range(0, size[1], image.height):
        for x in range(0, size[0], image.width):
            out.paste(image, (x, y))
    return out


# --- laser beams along the window edges -------------------------------------------------------

def beam(length, colour, strength, cells, periodic=False, depth=48):
    """Laser along x, glow towards +y: crisp core, glow in uneven lobes as in a laser chamber."""
    glow_lobes = lobes(length, cells, 0.25, 1.0, periodic)
    mask = Image.new("L", (length, depth), 0)
    for i in range(length):
        for d in range(depth):
            core = 1.0 if d < 2 else (0.5 if d == 2 else 0.0)
            glow = 0.3 * math.exp(-d / 4) + 0.22 * glow_lobes[i] * math.exp(-d / 12)
            mask.putpixel((i, d), round(255 * min(1.0, strength * (core + glow))))
    return neon(mask, colour, [], white=0.6)


# --- synthwave horizon -------------------------------------------------------------------------

def horizon_scene(size, horizon, vanish_x, sun_radius, floor_cell, trails=(), line=2.2):
    """Perspective floor below `horizon`, wireframe sun and glow above it.

    Returns (light, floor mask): the floor mask is opaque below the horizon so that the flat grid
    of the layer below does not show through the floor.
    """
    width, height = size
    depth = height - horizon

    def project(x, z):  # floor point (x across, z ahead, camera height 1, z = 1 at the bottom)
        return vanish_x + x * depth * floor_cell / z, horizon + depth / z

    # floor grid: lines across at z = 1, 2, 3... and lines ahead at x = k
    mask, draw = supersampled(size)
    w = max(1, round(line * SS))
    for k in range(0, 200):
        z = 1 + k * 0.5
        y = project(0, z)[1]
        if y - project(0, z + 0.5)[1] < 7:  # closer lines would merge into a solid band
            break
        draw.line([(0, y * SS), (width * SS, y * SS)], fill=255, width=w)
    reach = int(width / (depth * floor_cell)) + 2
    for k in range(-reach * 3, reach * 3 + 1):
        (x0, y0), (x1, y1) = project(k * 0.5, 1 / 3), project(k * 0.5, 40)
        draw.line([(x0 * SS, y0 * SS), (x1 * SS, y1 * SS)], fill=255, width=w)
    floor = down(mask, size)
    fade = Image.linear_gradient("L").resize(size)  # dark at the horizon, full at the bottom
    fade = fade.point(lambda v, h=horizon / height: 0 if v / 255 < h else round(255 * ((v / 255 - h) / (1 - h)) ** 2))
    floor = ImageChops.multiply(floor, fade)
    floor_colour = colour_image(size, [(0, PURPLE), (horizon / height, MAGENTA), (min(1, horizon / height + 0.15), PURPLE), (1, CYAN)], "y")
    light = neon(floor, floor_colour, [(3, 1.2), (12, 0.6)], white=0.5)

    # light cycle trails on the floor: (points as (x, z), colour)
    for points, colour in trails:
        mask, draw = supersampled(size)
        pts = [tuple(v * SS for v in project(x, z)) for x, z in points]
        draw.line(pts, fill=255, width=max(1, round(line * 1.6 * SS)), joint="curve")
        light = ImageChops.screen(light, neon(down(mask, size), colour, [(3, 1.6), (14, 1.0), (40, 0.5)], white=0.8))

    # wireframe sun: outline and slats, clipped at the horizon
    mask, draw = supersampled(size)
    cx, r = vanish_x * SS, sun_radius * SS
    draw.ellipse([cx - r, (horizon - sun_radius) * SS, cx + r, (horizon + sun_radius) * SS], outline=255, width=max(1, round(line * SS)))
    for k, t in enumerate((0.12, 0.26, 0.42, 0.6)):
        y = horizon - sun_radius * t
        half = (sun_radius ** 2 - (horizon - y) ** 2) ** 0.5
        draw.line([((vanish_x - half) * SS, y * SS), ((vanish_x + half) * SS, y * SS)], fill=200 - 30 * k, width=max(1, round(line * SS)))
    sun = down(mask, size)
    sun.paste(0, (0, horizon, width, height))
    sun_colour = colour_image(size, [(0, MAGENTA), (horizon / height, PURPLE), (1, PURPLE)], "y")
    sun_light = neon(sun, sun_colour, [(3, 1.6), (18, 1.2), (60, 0.8)], white=0.6)

    # horizon line and haze
    mask, draw = supersampled(size)
    draw.line([(0, horizon * SS), (width * SS, horizon * SS)], fill=255, width=max(2, round(line * 1.4 * SS)))
    halo = down(mask, size)
    across = Image.new("L", (width, 1))  # brightest below the sun
    across.putdata([round(255 * max(0.0, 1 - abs(x - vanish_x) / (width * 0.5)) ** 1.2) for x in range(width)])
    halo = ImageChops.multiply(halo, across.resize(size, Image.NEAREST).point(lambda v: 80 + v * 175 // 255))
    haze = neon(halo, MAGENTA, [(3, 2.0), (20, 1.6), (80, 1.2)], white=0.9)
    light = ImageChops.screen(ImageChops.screen(light, sun_light), haze)

    floor_mask = Image.new("L", size, 0)
    floor_mask.paste(255, (0, horizon, width, height))
    floor_mask = floor_mask.filter(ImageFilter.GaussianBlur(6))
    return light, floor_mask


def opaque(mask, colour=FRAME):
    under = Image.new("RGBA", mask.size, colour + (0,))
    under.putalpha(mask)
    return under


# --- pictures -------------------------------------------------------------------------------

to_rgba(beam(1600, CYAN, 0.9, 6, periodic=True)).save(HERE / "top-beam.png", optimize=True)
left = beam(3000, colour_image((3000, 48), [(0, CYAN), (0.2, BLUE), (0.45, PURPLE), (1, PURPLE)], "x"), 0.5, 12)
to_rgba(left.transpose(Image.TRANSPOSE)).save(HERE / "left-beam.png", optimize=True)
tile = grid_tile()
to_rgba(tile).save(HERE / "grid.png", optimize=True)

# foot of the tab strip: vanishing point near the middle of a 260 px wide strip
scene_size = (900, 520)
light, floor_mask = horizon_scene(scene_size, horizon=260, vanish_x=130, sun_radius=80, floor_cell=0.4,
                                  trails=[([(-3.0, 1.0), (-3.0, 2.2), (-0.6, 2.2), (-0.6, 60)], CYAN)])
to_rgba(light, opaque(floor_mask)).save(HERE / "scene.png", optimize=True)

# New Tab: the same world, full size, with two light cycles racing to the horizon
nt_size = (3440, 1440)
light, floor_mask = horizon_scene(nt_size, horizon=930, vanish_x=1720, sun_radius=300, floor_cell=0.32, line=2.6,
                                  trails=[([(-9.0, 1.0), (-9.0, 1.9), (-1.5, 1.9), (-1.5, 300)], CYAN),
                                          ([(8.0, 1.0), (8.0, 3.2), (1.0, 3.2), (1.0, 300)], MAGENTA)])
sky = to_rgba(tiled(tile, nt_size), opaque(Image.new("L", nt_size, 255)))
newtab = Image.alpha_composite(sky, to_rgba(light, opaque(floor_mask)))
newtab.convert("RGB").save(HERE / "newtab.png", optimize=True)

Image.new("RGBA", (1, 1)).save(HERE / "blank.png")
print("top-beam.png, left-beam.png, scene.png, grid.png, newtab.png")
