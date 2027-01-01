"""Draws the 3D bird's feathers flat, for the logo.

It makes the same feathers as the 3D bird, looks at them from the side, and
writes each one down as a small shape with its own colour. make_logo.py puts
the eye, beak, feet, candle and crest around them.
"""
import math
import os
import sys
import types

import numpy as np

# model.py only needs Blender for the last step, which we don't do.
sys.modules.setdefault("bpy", types.SimpleNamespace())
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import model  # noqa: E402

TURN = math.radians(-14)                      # a little towards us, so it isn't flat
LIGHT = model.norm(np.array([-0.35, -0.75, 0.70]))
SCALE, MIDDLE = 298, (207.0, 371.0)           # fits on top of the head in make_logo.py


def turned(p):
    c, s = math.cos(TURN), math.sin(TURN)
    return np.stack([p[..., 0] * c - p[..., 1] * s, p[..., 0] * s + p[..., 1] * c, p[..., 2]], -1)


def on_paper(p):
    return np.stack([MIDDLE[0] + p[..., 0] * SCALE, MIDDLE[1] - p[..., 2] * SCALE], -1)


def as_hex(c):
    c = np.clip(c, 0, 1)
    c = np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)
    return "#" + "".join(f"{int(round(v * 255)):02x}" for v in c)


def drawn(feathers, keep=lambda p: True, bright=1.0, banded=False):
    """Turns feathers into a list of (path, colour at the tip, colour), from the
    back to the front."""
    out = []
    a, d = feathers.ACROSS, feathers.DOWN
    for grid, paint in zip(feathers.points, feathers.paint):
        g = turned(grid.reshape(d, a, 3))
        ink = paint.reshape(d, a, 3)
        # Which way it faces. Away from us means it's on the other side.
        across, along = g[d // 2, -1] - g[d // 2, 0], g[-1, a // 2] - g[0, a // 2]
        face = model.norm(np.cross(along, across))
        if face[1] > -0.03 or not keep(g[d // 2, a // 2]):
            continue
        light = (0.62 + 0.62 * max(0.0, float(face @ LIGHT))) * bright
        plain = ink[d // 3:(d * 3) // 4].mean((0, 1))
        change = np.abs(ink.mean(1) - plain).max(1) > 0.16
        cut = int(np.argmax(change)) if change[-3:].any() and not change[d // 3:d // 2].any() else 0
        far = g[..., 1].mean()
        out.append((far, outline(g), as_hex(plain * light)))
        # Some have a tip in another colour
        if banded and cut > d // 2:
            end = ink[min(cut + 1, d - 2)].mean(0)
            out.append((far - 1e-6, end_of(g, cut), as_hex(end * min(light, 1.15))))
    return [one[1:] for one in sorted(out, key=lambda one: -one[0])]


def end_of(g, cut):
    """Only the last bit of a feather."""
    a = g.shape[1]
    points = [on_paper(g[row, col]) for row, col in ((cut, 0), (cut + (len(g) - cut) // 2, 0), (len(g) - 1, a // 2), (cut + (len(g) - cut) // 2, a - 1), (cut, a - 1))]
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points)


def outline(g):
    """One feather: up one side to the tip, and back down the other."""
    d, a = g.shape[:2]
    start, wide, end = d // 5 or 1, int(d * 0.60), d - 2
    tip = on_paper(g[-1, a // 2])
    left, right = [on_paper(g[[start, wide, end], side]) for side in (0, -1)]
    out = lambda side, other: side[1] + (side[1] - other[1]) * 0.12
    points = [out(left, right), left[2] * 0.5 + (tip + left[1] - on_paper(g[wide, a // 2])) * 0.5, tip,
              right[2] * 0.5 + (tip + right[1] - on_paper(g[wide, a // 2])) * 0.5, out(right, left), right[0]]
    # Small c means "from where we are", and that makes the numbers shorter.
    here = np.round(left[0], 1)
    text = f"M{number(here[0])} {number(here[1])}c"
    for i in (0, 3):
        three = [np.round(p - here, 1) for p in points[i:i + 3]]
        text += "".join(("" if j == i == 0 or value < 0 else " ") + number(value) for j, value in enumerate(np.concatenate(three)))
        here = here + three[2]
    return text


def number(value):
    """1.0 is just 1, and 0.5 can be .5"""
    return f"{value:.1f}".removesuffix(".0").replace("-0.", "-.").removeprefix("0") or "0"


def feathers():
    """Every feather that's drawn: small ones, tail and wing, from back to front."""
    made = {}
    model.Feathers.build = lambda self, name, mat: made.setdefault(name, self)
    model.add_mesh = lambda name, points, *rest, **more: made.setdefault(name, points)
    model.material = model.feather_material = lambda *a, **k: None
    model.bpy.data = types.SimpleNamespace(materials={"feather": None})
    model.SPACE = 1.55                        # fewer and bigger ones than in 3D
    model.FACE = False
    # Paper is flatter than light, so everything is a bit warmer here.
    model.BELLY, model.BUFF = model.colour("#f6e2b0"), model.colour("#d79f70")
    model.WING_DARK = model.colour("#40332f")
    model.make_body()
    model.make_wings()
    model.make_crest()
    return made
