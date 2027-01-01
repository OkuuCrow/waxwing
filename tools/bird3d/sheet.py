#!/usr/bin/env python3
"""Puts all the pictures of one turn on one sheet, 12 next to each other.

    python3 tools/bird3d/sheet.py folder assets/bird3d/whole.png 96

The last number is how big each one gets. It needs Pillow and numpy.
"""
import glob, os, sys
import numpy as np
from PIL import Image

folder, target, size = sys.argv[1], sys.argv[2], int(sys.argv[3])
ACROSS = 12
EDGE = 3
frames = sorted(glob.glob(folder + "/*.png"))
sheet = Image.new("RGBA", (size * ACROSS, size * -(-len(frames) // ACROSS)))
for i, name in enumerate(frames):
    picture = Image.open(name).convert("RGBa")          # so the edges don't get dark
    # A bit of empty space, or its neighbours show when it's made smaller.
    small = picture.resize((size - EDGE * 2, size - EDGE * 2), Image.LANCZOS).convert("RGBA")
    sheet.paste(small, (i % ACROSS * size + EDGE, i // ACROSS * size + EDGE))
# Nearly see-through dust from the light only makes the file bigger.
data = np.array(sheet)
data[data[..., 3] < 6] = 0
sheet = Image.fromarray(data).quantize(256, Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG)
os.makedirs(os.path.dirname(target), exist_ok=True)
sheet.save(target, optimize=True)
print(len(frames), "pictures,", os.path.getsize(target) // 1024, "KB")
