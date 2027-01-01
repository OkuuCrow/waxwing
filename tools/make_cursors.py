#!/usr/bin/env python3
"""Draws the two mouse cursor themes: Waxwing (dark) and Waxwing-Light.

They're meant to look normal: a plain arrow, a hand, a text bar. Every cursor
is a small SVG on a 48x48 sheet. We render it in five sizes and pack those in
one Xcursor file, which is the format Linux uses. Needs rsvg-convert, numpy
and Pillow. The results are in assets/cursors, so building doesn't need this.
"""
import io, os, shutil, struct, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "assets/cursors")
SIZES = (24, 32, 48, 64, 96)
FRAMES = 15                      # pictures in one turn of the waiting ring
RED, GREEN, BLUE = "#d6334b", "#3f9a5c", "#3d7fc4"

# INK is the inside and EDGE is the line around it. They get real colours later.
def solid(d, line=4.5, more=""):
    """A filled shape with a line around it."""
    return f'<path d="{d}" fill="INK" stroke="EDGE" stroke-width="{line}" stroke-linejoin="round" paint-order="stroke" {more}/>'


def stroke(d, width=4, line=4, ink="INK"):
    """Something made of lines, with an edge around all of them."""
    look = 'fill="none" stroke-linecap="round" stroke-linejoin="round"'
    return f'<path d="{d}" {look} stroke="EDGE" stroke-width="{width + line}"/><path d="{d}" {look} stroke="{ink}" stroke-width="{width}"/>'


def turned(inside, angle):
    return f'<g transform="rotate({angle} 24 24)">{inside}</g>'


def sign(ink, mark):
    """A small round sign next to the arrow."""
    return f'<g transform="translate(35 35)"><circle r="10" fill="{ink}" stroke="#fff" stroke-width="2.5"/><path d="{mark}" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round"/></g>'


ARROW = solid("M7 4 L7 37 L14.8 30 L20 42 L26 39.4 L20.8 27.8 L31 27.5 Z")
# The fingers are one outline. The short lines between them make it a hand.
HAND = solid("M17 27 L17 8 C17 4 23 4 23 8 L23 20 C23.3 17.2 28.4 17.3 28.6 20.3 L28.6 21.6 C29 19 33.9 19.2 34.1 22.2 L34.1 23.4 C34.6 21.3 39.2 21.5 39.2 25 L39.2 32 C39.2 39.4 35.4 43.6 28.5 43.6 C22.6 43.6 19.5 41.4 16.8 37.4 L9.6 28.2 C7.5 25.2 11.5 21.9 14.3 24.4 Z") + \
    '<path d="M23 20.500 V27 M28.600 22 V27.500 M34.100 23.800 V28" fill="none" stroke="EDGE" stroke-width="2" stroke-linecap="round"/>'
OPEN = solid("M14 26.500 L14 14.500 C14 11 19.200 11 19.200 14.500 L19.200 10.200 C19.200 6.700 24.400 6.700 24.400 10.200 L24.400 11.200 C24.400 7.800 29.600 7.800 29.600 11.200 L29.600 15.500 C29.600 12.200 34.800 12.200 34.800 15.500 L34.800 31 C34.800 39.200 31.300 43.400 24.800 43.400 C19.300 43.400 16.200 41 13.600 37 L7.400 28.300 C5.600 25.300 9.500 22.200 12.100 24.600 Z") + \
    '<path d="M19.200 15 V24 M24.400 12 V24 M29.600 16 V24" fill="none" stroke="EDGE" stroke-width="2" stroke-linecap="round"/>'
CLOSED = solid("M13 25 C12.800 19.300 18.700 18.600 19.200 21.500 C19.400 18 24.200 18 24.400 21 C24.600 18 29.400 18.200 29.600 21.500 C29.900 19.200 34.800 19.400 34.800 23.300 L34.800 31 C34.800 39.200 31.300 43.400 24.800 43.400 C18 43.400 12.600 39.600 11.200 33.500 L10.400 30 C9.800 27 11 25.600 13 25 Z") + \
    '<path d="M19.200 22 V27 M24.400 21.500 V27 M29.600 22 V27" fill="none" stroke="EDGE" stroke-width="2" stroke-linecap="round"/>'
BEAM = stroke("M25 11 V37 M19 8 C22.500 8 25 9 25 12 C25 9 27.500 8 31 8 M19 40 C22.500 40 25 39 25 36 C25 39 27.500 40 31 40", 2, 4)
# Two arrows that point away from each other, left and right
TWO_WAY = solid("M4 24 L14 14 L14 21 L34 21 L34 14 L44 24 L34 34 L34 27 L14 27 L14 34 Z", 4)
SPLIT = solid("M3 24 L12 15 L12 21.500 L18 21.500 L18 26.500 L12 26.500 L12 33 Z M45 24 L36 15 L36 21.500 L30 21.500 L30 26.500 L36 26.500 L36 33 Z M21.500 9 H26.500 V39 H21.500 Z", 4)
FOUR_WAY = solid("M24 3 L31.500 11.500 L26.500 11.500 L26.500 21.500 L36.500 21.500 L36.500 16.500 L45 24 L36.500 31.500 L36.500 26.500 L26.500 26.500 L26.500 36.500 L31.500 36.500 L24 45 L16.500 36.500 L21.500 36.500 L21.500 26.500 L11.500 26.500 L11.500 31.500 L3 24 L11.500 16.500 L11.500 21.500 L21.500 21.500 L21.500 11.500 L16.500 11.500 Z", 4)
UP = solid("M24 4 L36 18 L28 18 L28 43 L20 43 L20 18 L12 18 Z")
GLASS = '<circle cx="20" cy="20" r="13" fill="EDGE" fill-opacity=".35"/>' + stroke("M30 30 L41 41", 6) + stroke("M33 20 A13 13 0 1 1 7 20 A13 13 0 1 1 33 20 Z", 3.5)
NO = '<circle cx="24" cy="24" r="16" fill="none" stroke="#fff" stroke-width="10"/><path d="M13 13 L35 35" stroke="#fff" stroke-width="10"/>' + \
    f'<circle cx="24" cy="24" r="16" fill="none" stroke="{RED}" stroke-width="5.500"/><path d="M13 13 L35 35" stroke="{RED}" stroke-width="5.500"/>'


def ring(part, x=24, y=24, r=15, width=6):
    """The waiting ring. part is how far it turned, from 0 to 1."""
    around = 2 * 3.14159 * r
    return (f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="EDGE" stroke-width="{width + 4}"/><circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="INK" stroke-opacity=".28" stroke-width="{width}"/>'
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="INK" stroke-width="{width}" stroke-linecap="round" stroke-dasharray="{around * .30:.2f} {around:.2f}" transform="rotate({part * 360 - 90:.1f} {x} {y})"/>')


# name: (drawing or list of drawings, x and y of the point that clicks)
CURSORS = {
    "default": (ARROW, 7, 4),
    "pointer": (HAND, 20, 5),
    "text": (BEAM, 25, 24),
    "vertical-text": (turned(BEAM, 90), 24, 25),
    "wait": ([ring(i / FRAMES) for i in range(FRAMES)], 24, 24),
    "progress": ([ARROW + ring(i / FRAMES, 36, 15, 7.5, 3.5) for i in range(FRAMES)], 7, 4),
    "help": (ARROW + stroke("M31 12 C31 5 42 5 42 11.500 C42 16 36.500 16 36.500 21 M36.500 27 V27.200", 4, 4), 7, 4),
    "context-menu": (ARROW + '<rect x="29" y="5" width="15" height="17" rx="2" fill="INK" stroke="EDGE" stroke-width="2.500"/><path d="M32.500 10 H40.500 M32.500 13.700 H40.500 M32.500 17.400 H40.500" stroke="EDGE" stroke-width="1.800"/>', 7, 4),
    "copy": (ARROW + sign(GREEN, "M-5 0 H5 M0 -5 V5"), 7, 4),
    "alias": (ARROW + sign(BLUE, "M-4.500 4 C-4.500 -1 -1 -2 4 -2 M1 -5.500 L4.500 -2 L1 1.500"), 7, 4),
    "no-drop": (ARROW + sign(RED, "M-4 -4 L4 4"), 7, 4),
    "not-allowed": (NO, 24, 24),
    "crosshair": (stroke("M25 5 V45 M5 25 H45", 2, 4), 25, 25),
    "cell": (solid("M20 8 H28 V20 H40 V28 H28 V40 H20 V28 H8 V20 H20 Z"), 24, 24),
    "move": (FOUR_WAY, 24, 24),
    "grab": (OPEN, 24, 24),
    "grabbing": (CLOSED, 24, 26),
    "ew-resize": (TWO_WAY, 24, 24),
    "ns-resize": (turned(TWO_WAY, 90), 24, 24),
    "nwse-resize": (turned(TWO_WAY, 45), 24, 24),
    "nesw-resize": (turned(TWO_WAY, -45), 24, 24),
    "col-resize": (SPLIT, 24, 24),
    "row-resize": (turned(SPLIT, 90), 24, 24),
    "zoom-in": (GLASS + '<path d="M20 14.500 V25.500 M14.500 20 H25.500" stroke="INK" stroke-width="3" stroke-linecap="round"/>', 20, 20),
    "zoom-out": (GLASS + '<path d="M14.500 20 H25.500" stroke="INK" stroke-width="3" stroke-linecap="round"/>', 20, 20),
    "up-arrow": (UP, 24, 4),
    "right-arrow": (turned(UP, 90), 44, 24),
    "down-arrow": (turned(UP, 180), 24, 44),
    "left-arrow": (turned(UP, 270), 4, 24),
    "right_ptr": (f'<g transform="translate(48 0) scale(-1 1)">{ARROW}</g>', 41, 4),
    "x-cursor": (stroke("M12 12 L36 36 M36 12 L12 36", 5), 24, 24),
    "pencil": (solid("M6 42 L9 31 L31 9 C33 7 36 7 38 9 L39 10 C41 12 41 15 39 17 L17 39 Z") + '<path d="M28 12 L36 20 M9 31 L17 39" stroke="EDGE" stroke-width="2"/>', 6, 42),
    "color-picker": (solid("M6 42 L8 34 L24 18 L22 16 L25 13 L28 16 L33 11 C36 8 40 8 42 10 C44 12 44 16 41 19 L36 24 L39 27 L36 30 L34 28 L18 44 L8 44 Z", 4), 6, 42),
}

# Other names for the same thing. Old apps use the long ones.
ALIASES = {
    "default": "arrow left_ptr top_left_arrow",
    "pointer": "hand1 hand2 pointing_hand 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106",
    "text": "ibeam xterm",
    "wait": "watch",
    "progress": "half-busy left_ptr_watch 00000000000000020006000e7e9ffc3f 08e8e1c95fe2fc01f976f1e063a24ccd 3ecb610c1bf2410f44200f48c40d3599",
    "help": "left_ptr_help question_arrow whats_this 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b",
    "copy": "dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8",
    "alias": "link dnd-link dnd-ask 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8",
    "no-drop": "dnd-no-drop",
    "not-allowed": "circle crossed_circle forbidden pirate 03b6e0fcb3499374a867c041f52298f0",
    "crosshair": "cross tcross cross_reverse diamond_cross",
    "cell": "plus",
    "move": "all-scroll fleur size_all",
    "grab": "openhand",
    "grabbing": "closedhand dnd-move dnd-none 4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f fcf21c00b30f7e3f83fe0dfd12e71cff",
    "ew-resize": "e-resize w-resize h_double_arrow sb_h_double_arrow left_side right_side size-hor size_hor 028006030e0e7ebffc7f7070c0600140",
    "ns-resize": "n-resize s-resize v_double_arrow sb_v_double_arrow top_side bottom_side size-ver size_ver double_arrow 00008160000006810000408080010102",
    "nwse-resize": "nw-resize se-resize bd_double_arrow top_left_corner bottom_right_corner size-fdiag size_fdiag c7088f0f3e6c8088236ef8e1e3e70000",
    "nesw-resize": "ne-resize sw-resize fd_double_arrow top_right_corner bottom_left_corner size-bdiag size_bdiag fcf1c3c7cd4491d801f1e1c78f100000",
    "col-resize": "split_h 14fef782d02440884392942c11205230",
    "row-resize": "split_v 2870a09082c103050810ffdffffe0204",
    "up-arrow": "center_ptr sb_up_arrow",
    "right-arrow": "sb_right_arrow", "down-arrow": "sb_down_arrow", "left-arrow": "sb_left_arrow",
    "right_ptr": "draft_large draft_small",
    "x-cursor": "X_cursor", "pencil": "draft",
}

THEMES = {
    "Waxwing": ("#2b2321", "#ffffff", "Dark with a white edge"),
    "Waxwing-Light": ("#ffffff", "#2b2321", "White with a dark edge"),
}


def picture(inside, size, ink, edge):
    """Renders one drawing. Answers with the pixels the way Xcursor wants them."""
    # A very soft shadow, so it's easy to see on a page with the same colour
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="{size}" height="{size}"><defs><filter id="s" x="-20%" y="-20%" width="150%" height="150%">'
           f'<feDropShadow dx=".8" dy="1.4" stdDeviation="1.1" flood-color="#000" flood-opacity=".33"/></filter></defs><g filter="url(#s)">{inside}</g></svg>').replace("INK", ink).replace("EDGE", edge)
    png = subprocess.run(["rsvg-convert", "-f", "png"], input=svg.encode(), stdout=subprocess.PIPE, check=True).stdout
    data = np.array(Image.open(io.BytesIO(png)).convert("RGBA")).astype(np.uint32)
    alpha = data[..., 3]
    r, g, b = [(data[..., i] * alpha + 127) // 255 for i in range(3)]
    return (alpha << 24 | r << 16 | g << 8 | b).astype("<u4").tobytes()


def pack(pictures):
    """The Xcursor format: a list of where each picture is, then the pictures.
    pictures is a list of (size, x, y, milliseconds, pixels)."""
    place = 16 + 12 * len(pictures)
    head, body = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(pictures)), b""
    for size, x, y, delay, pixels in pictures:
        head += struct.pack("<III", 0xFFFD0002, size, place + len(body))
        body += struct.pack("<9I", 36, 0xFFFD0002, size, 1, size, size, x, y, delay) + pixels
    return head + body


def make(theme):
    ink, edge, about = THEMES[theme]
    folder = os.path.join(OUT, theme)
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder + "/cursors")
    for name, (drawing, x, y) in CURSORS.items():
        frames = drawing if isinstance(drawing, list) else [drawing]
        jobs = [(frame, size) for size in SIZES for frame in frames]
        with ThreadPoolExecutor() as pool:
            pixels = list(pool.map(lambda job: picture(*job, ink, edge), jobs))
        delay = 60 if len(frames) > 1 else 0
        spot = lambda value, size: min(size - 1, int(value * size / 48))
        with open(f"{folder}/cursors/{name}", "wb") as file:
            file.write(pack([(size, spot(x, size), spot(y, size), delay, data) for (_, size), data in zip(jobs, pixels)]))
    with open(folder + "/index.theme", "w") as file:
        file.write(f"[Icon Theme]\nName={theme.replace('-', ' ')}\nComment={about}\nInherits=Adwaita\n")


if __name__ == "__main__":
    for theme in THEMES:
        make(theme)
    # Links don't survive every zip program, so they're made while installing.
    with open(OUT + "/aliases", "w") as file:
        for name, others in ALIASES.items():
            assert name in CURSORS, name
            file.write("".join(f"{other} {name}\n" for other in others.split()))
    print(len(CURSORS), "cursors in", len(THEMES), "themes,", sum(len(v.split()) for v in ALIASES.values()), "other names")
