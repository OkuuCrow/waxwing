#!/usr/bin/env python3
"""Draws the full-colour logo and everything made from it.

The bird is built from layers: tail, candle, crest, body, face, drops. Each
layer is a function that returns SVG. The feathers come from the 3D bird in
tools/bird3d. This needs numpy. That way the awake bird, the sleeping
one, the badge and the moving one in the shell always match.

The one-colour bird (waxwing-symbolic) is drawn by hand, because it has to work
at 16 pixels.
"""
import os, re, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOGO = os.path.join(HERE, "assets/logo")
LINE = "#2d2420"          # the dark outline

NOTE = """<!-- Waxwing logo. Flame and candle-stub shapes adapted from the niri logo
     (https://github.com/niri-wm/niri, docs/wiki/logo), CC BY-SA 4.0. Bird drawn new around them.
     This file is CC BY-SA 4.0 too. Made by tools/make_logo.py. -->"""

# This is the flame from niri's logo. We don't change its shape.
FLAME = ("M 101.5994 42.333286 C 84.666067 42.333286 84.666625 67.732989 84.666625 101.59965 C 84.666625 123.79745 80.433973 148.16671 88.900639 165.10004 "
         "C 94.120654 175.54007 102.8727 180.83855 110.17226 183.52332 C 116.85346 185.98066 119.34762 181.52878 116.3685 175.04874 "
         "C 113.20966 168.17779 110.06743 158.69699 110.06743 148.16726 C 110.06743 134.95286 114.29954 110.06605 122.7662 110.06604 "
         "C 128.82404 110.06603 139.70034 114.29978 148.16701 122.76645 C 156.63368 131.23312 160.86741 139.69963 160.86741 152.39963 "
         "C 160.86741 159.48891 158.07401 166.40619 154.75634 172.12178 C 149.81849 180.62857 152.27761 186.15558 161.15568 182.01152 "
         "C 172.87504 176.54121 186.26658 164.03894 186.26658 135.46685 C 186.26658 93.13352 118.53274 42.333286 101.5994 42.333286 z")

DEFS = {
    # name: (x1, y1, x2, y2, [(place, colour), ...]), in the picture's own units
    "crest": (95, 185, 150, 45, [(0, "#c93a55"), (.45, "#e2693f"), (1, "#f6b445")]),
    "fire": (292, 138, 196, 28, [(0, "#a81f2c"), (.28, "#dc4a26"), (.65, "#f28a2a"), (1, "#ffc652")]),
    "middle": (130, 190, 124, 80, [(0, "#ee7f3a"), (1, "#fbc65a")]),
    "melt": (206, 0, 376, 0, [(0, "#d24c5b"), (.35, "#f0817a"), (.6, "#ee7a75"), (1, "#c23c54")]),
    "core": (125, 186, 128, 108, [(0, "#f7a63c"), (.6, "#fbd06a"), (1, "#fff1bd")]),
    "body": (330, 140, 220, 440, [(0, "#e2b183"), (.42, "#cb9f7d"), (.8, "#a98672"), (1, "#8f7265")]),
    "belly": (372, 270, 270, 430, [(0, "#f0cfa2"), (.6, "#f6e3c0"), (1, "#e9cfa6")]),
    "wing": (230, 262, 160, 440, [(0, "#a58878"), (.5, "#846a5f"), (1, "#5d4a45")]),
    "coverts": (240, 256, 226, 350, [(0, "#c4a48f"), (1, "#957a6c")]),
    "tail": (190, 370, 80, 480, [(0, "#8b7064"), (.5, "#6b564f"), (.72, "#43352f")]),
    "yellow": (120, 420, 60, 490, [(0, "#f7ca4d"), (1, "#eba42e")]),
    "drop": (0, -14, 0, 16, [(0, "#f0605a"), (1, "#c9283f")]),
    "beak": (376, 196, 420, 236, [(0, "#6a5850"), (1, "#3a2e29")]),
    "candle": (210, 0, 372, 0, [(0, "#b93350"), (.3, "#dc5560"), (.55, "#e8706a"), (1, "#a92c49")]),
    "top": (0, 424, 0, 452, [(0, "#f59a86"), (1, "#dd5c60")]),
    "berry": (0, -14, 0, 15, [(0, "#f0574f"), (1, "#b8223c")]),
    "rim": (60, 60, 440, 480, [(0, "#f6b445"), (1, "#c93a55")]),
    "letters": (0, 300, 1188, 60, [(0, "#cf3f59"), (.5, "#e5664f"), (1, "#f0a043")]),
    "leaf": (0, -10, 40, 14, [(0, "#8fa35c"), (1, "#5c7743")]),
}


def gradients(used):
    out = []
    for name, (x1, y1, x2, y2, stops) in DEFS.items():
        if f"url(#{name})" in used:
            dots = "".join(f'<stop offset="{place}" stop-color="{colour}"/>' for place, colour in stops)
            out.append(f'<linearGradient id="{name}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{dots}</linearGradient>')
    if "url(#cheek)" in used:
        out.append('<radialGradient id="cheek"><stop offset="0" stop-color="#d8643f" stop-opacity=".55"/><stop offset="1" stop-color="#d8643f" stop-opacity="0"/></radialGradient>')
    if "url(#night)" in used:
        out.append('<radialGradient id="night" cx=".45" cy=".3" r=".8"><stop offset="0" stop-color="#6d3f52"/><stop offset=".55" stop-color="#3f2b45"/><stop offset="1" stop-color="#251d31"/></radialGradient>')
    if "url(#halo)" in used:
        out.append('<radialGradient id="halo"><stop offset="0" stop-color="#ffd98a" stop-opacity=".85"/><stop offset=".45" stop-color="#f3a34c" stop-opacity=".35"/><stop offset="1" stop-color="#e2693f" stop-opacity="0"/></radialGradient>')
    return "<defs>" + "".join(out) + "</defs>"


def shape(d, fill, edge=9, extra=""):
    """A shape with the dark outline behind it, so the outline never covers it."""
    outline = f'<path d="{d}" fill="{LINE}" stroke="{LINE}" stroke-width="{edge * 2}" stroke-linejoin="round"/>' if edge else ""
    return f'{outline}<path d="{d}" fill="{fill}"{extra}/>'


def line(d, colour=LINE, width=4, opacity=1):
    see = f' opacity="{opacity}"' if opacity < 1 else ""
    return f'<path d="{d}" fill="none" stroke="{colour}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"{see}/>'


def tail():
    # Three feathers on top of each other, with the yellow band at the end.
    out = ""
    for turn, longer in ((9, 0.95), (0, 1.0), (-9, 0.93)):
        feather = "M 198 352 C 160 378 116 420 78 452 C 64 464 62 484 80 490 C 98 495 114 490 128 480 C 164 454 206 420 232 392 Z"
        band = "M 108 426 C 98 435 88 444 78 452 C 64 464 62 484 80 490 C 98 495 114 490 128 480 C 138 473 147 466 156 459 C 136 456 118 446 108 426 Z"
        dark = "M 124 411 C 118 417 113 421 108 426 C 118 446 136 456 156 459 C 163 454 169 449 175 444 C 152 440 134 430 124 411 Z"
        out += (f'<g transform="rotate({turn} 214 372) translate(214 372) scale({longer}) translate(-214 -372)">'
                + shape(feather, "url(#tail)", 8) + f'<path d="{dark}" fill="#3b2f2a"/><path d="{band}" fill="url(#yellow)"/>'
                + line("M 196 384 C 160 410 120 444 90 470", "#2d2420", 3.5, .45) + "</g>")
    return out


def candle():
    side = "M 208 440 L 208 484 C 208 498 240 504 290 504 C 340 504 372 498 372 484 L 372 440 Z"
    # Melted wax that ran over the edge and down the side
    lip = ("M 206 438 C 206 426 240 422 290 422 C 340 422 374 426 374 438 C 376 452 377 462 376 468 C 375 477 364 477 363 468 C 362 461 353 461 352 468 "
           "C 352 478 351 482 350 486 C 348 494 337 494 336 485 C 335 474 334 466 326 465 C 316 464 314 470 306 470 C 297 470 296 463 287 463 C 277 463 277 472 276 478 "
           "C 274 487 262 487 261 478 C 260 468 258 462 249 462 C 240 462 239 472 238 482 C 237 494 224 495 222 484 C 221 476 220 468 216 468 C 208 468 206 456 206 438 Z")
    return (shape(side, "url(#candle)", 9) + f'<path d="{lip}" fill="url(#melt)" stroke="{LINE}" stroke-width="4" stroke-opacity=".55"/>'
            + '<ellipse cx="290" cy="437" rx="78" ry="11" fill="url(#top)"/>'
            + line("M 228 456 C 228 466 229 474 229 480", "#ffd3c2", 5, .85) + line("M 267 460 L 268 474", "#ffd3c2", 4.5, .7) + line("M 343 460 L 343 480", "#ffd3c2", 4.5, .6))


def crest(sparks=3):
    middle = "M 122 82 C 110 84 100 118 99 146 C 98 166 106 184 134 188 C 162 184 174 166 173 146 C 172 116 136 80 122 82 Z"
    core = "M 124 112 C 116 114 111 136 111 152 C 111 170 120 184 136 188 C 152 182 160 168 159 152 C 158 134 134 110 124 112 Z"
    dots = "".join(f'<circle cx="{x}" cy="{y}" r="{r + 5}" fill="{LINE}"/><circle cx="{x}" cy="{y}" r="{r}" fill="#f8b84a"/>' for x, y, r in ((172, 54, 6), (190, 80, 3.5), (66, 74, 3.5))[:sparks])
    return ('<g transform="translate(284 156) rotate(-17) scale(1.1) translate(-133 -176)">'
            + dots + shape(FLAME, "url(#crest)", 8)
            + f'<path d="{middle}" fill="url(#middle)" opacity=".9"/><path d="{core}" fill="url(#core)"/>'
            + line("M 96 100 C 96 86 95 66 100 57", "#ffe3a0", 5.5, .9) + line("M 174 118 C 178 126 179 132 179 140", "#ffd38a", 4.5, .6) + "</g>")


# The three points at the top are short feathers, so the flame grows out of the head
BODY = ("M 304 137 C 342 134 374 157 384 194 C 389 214 384 232 388 254 C 396 290 404 326 390 366 C 374 410 332 436 278 436 "
        "C 226 436 184 410 172 372 C 162 336 182 300 206 268 C 224 244 226 226 232 202 C 235 188 240 177 247 168 C 242 160 238 151 238 141 C 248 145 257 148 266 150 C 263 141 262 130 265 120 "
        "C 273 127 281 133 288 138 C 288 131 290 123 295 116 C 298 124 301 131 304 137 Z")


FEATHERS = {}


def plumage():
    """The feathers of the body, wing and crest. They're the same ones as on the
    3D bird, seen from the side."""
    if not FEATHERS:
        sys.path.insert(0, os.path.join(HERE, "tools/bird3d"))
        import flat
        made = flat.feathers()
        FEATHERS["body"] = flat.drawn(made["small feathers"], bright=1.2)
        FEATHERS["wing"] = flat.drawn(made["wings"], lambda p: p[1] < 0, bright=1.12, banded=True)
        FEATHERS["crest"] = [one for one in flat.drawn(made["crest"]) if one[1][3] < "8"]     # only the red ones
        FEATHERS["drops"] = [flat.on_paper(flat.turned(p)) for p in made["wax places"] if p[1] < 0][::2]
    return FEATHERS


# ---- The big bird, with real feathers

def big_crest(sparks=2, loose=True):
    """niri's flame, with lines like the hairs of a feather. loose puts some feathers
    and sparks around it."""
    wisps = plumage()["crest"]
    behind = edge_of(wisps, 12) + '<g stroke="#8c2016" stroke-opacity=".45" stroke-width="1.2">' + "".join(f'<path d="{d}" fill="url(#fire)"/>' for d, _ in wisps) + "</g>"
    dark = ("M 92 160 C 84 130 86 90 96 58", "M 99 172 C 90 140 92 100 104 62", "M 104 178 C 92 130 96 90 113 68", "M 165 176 C 180 160 184 132 170 108", "M 158 178 C 176 150 176 120 156 94", "M 166 170 C 178 140 172 110 142 82")
    light = ("M 95 150 C 88 120 90 90 98 66", "M 106 110 C 108 94 114 84 122 80", "M 170 150 C 176 134 172 118 162 104")
    inner = ("M 116 176 C 104 150 112 120 122 104", "M 128 182 C 116 156 120 134 126 118", "M 142 182 C 156 164 154 140 138 122")
    hairs = "".join(line(d, "#8f1f1c", 1.7, .35) for d in dark) + "".join(line(d, "#ffe7a0", 1.8, .5) for d in light) + "".join(line(d, "#c8611c", 1.5, .45) for d in inner)
    flame = crest(sparks if loose else 0)
    return (behind if loose else "") + f'<g transform="translate(-4 -14)">{flame[:flame.rindex("</g>")]}{hairs}</g></g>'


def big_body(asleep=False):
    parts = plumage()
    # The brown circle fills the tiny gaps at the neck.
    return (edge_of(parts["body"] + parts["wing"]) + '<circle cx="284" cy="244" r="48" fill="#bb8a62"/>' + group(parts["body"]) + group(parts["wing"], see=.5)
            + f'<g transform="{ON_HEAD}">{face(asleep, True)}</g>' + "".join(drop(round(x, 1), round(y, 1), 30, .88) for x, y in parts["drops"]))


def big_feet():
    return f'<g transform="translate(-76 84)">{feet()}</g>'


def big_tail():
    return f'<g transform="translate(112 484) rotate(-12) scale(.95) translate(-214 -372)">{tail()}</g>'


def big_stand():
    return f'<g transform="translate(-71 95)">{candle()}{berries()}</g>' + big_feet()


ON_HEAD = "translate(20 -12) scale(.94)"       # where the face and hats go


def group(paths, edge="#2a1710", see=.32, width=1.0):
    inside = "".join(f'<path d="{d}" fill="{ink}"/>' for d, ink in paths)
    return f'<g stroke="{edge}" stroke-opacity="{see}" stroke-width="{width}" stroke-linejoin="round">{inside}</g>'


def edge_of(paths, width=13):
    """The dark line around everything: the same shapes, with a thick line."""
    return f'<path d="{"".join(d for d, *_ in paths)}" fill="{LINE}" stroke="{LINE}" stroke-width="{width}" stroke-linejoin="round"/>'


def face(asleep=False, slim=False):
    beak = "M 374 194 C 392 192 412 200 421 212 C 425 219 422 225 414 226 C 402 227 390 231 378 238 Z"
    # Waxwings have a black mask with a thin light edge, and a black chin.
    chin = "M 388 230 C 388 246 392 256 393 264 C 378 272 356 268 346 254 C 340 246 340 240 342 234 Z"
    if slim:
        chin = "M 388 230 C 388 246 380 262 366 271 C 352 270 344 256 342 234 Z"
    mask = "M 390 200 C 370 182 340 178 318 186 C 296 194 274 204 246 208 C 262 226 286 236 312 236 C 338 236 362 242 391 236 C 391 224 392 210 390 200 Z"
    out = shape(beak, "url(#beak)", 8) + line("M 384 215 C 396 213 406 214 415 217", "#1f1815", 4) + line("M 391 202 C 398 202 405 205 410 209", "#a8938a", 4, .9)
    out += '<ellipse cx="318" cy="246" rx="44" ry="26" fill="url(#cheek)"/>'
    out += line("M 248 209 C 264 227 286 237 312 237 C 324 237 334 238 344 240", "#fbeedb", 10) + line("M 250 207 C 274 203 296 194 318 186 C 336 180 352 181 368 188", "#fbeedb", 8)
    out += f'<path d="{chin}" fill="{LINE}"/><path d="{mask}" fill="{LINE}"/>'
    if asleep:
        return out + line("M 322 210 C 328 222 346 222 352 210", "#fff4e2", 6.5) + line("M 324 219 l -4 5 M 337 222 l 0 6 M 350 219 l 4 5", "#fff4e2", 4)
    return (out + '<circle cx="336" cy="210" r="18" fill="#a3582b"/><circle cx="337" cy="210" r="13" fill="#140e0b"/>'
            '<circle cx="343" cy="204" r="6" fill="#fff"/><circle cx="331" cy="217" r="3" fill="#fff" opacity=".85"/>')


def drop(x, y, turn, size):
    d = "M 0 -15 C 5 -5 13 0 13 9 C 13 17 7 21 0 21 C -7 21 -13 17 -13 9 C -13 0 -5 -5 0 -15 Z"
    return (f'<g transform="translate({x} {y}) rotate({turn}) scale({size})">' + shape(d, "url(#drop)", 5.5)
            + '<ellipse cx="-4.500" cy="7" rx="3" ry="5" fill="#ffc9bd" opacity=".9"/></g>')


def feet():
    out = ""
    for x in (268, 316):
        toes = f"M {x} 428 L {x} 440 M {x} 438 C {x - 6} 440 {x - 11} 444 {x - 13} 450 M {x} 438 L {x + 1} 452 M {x} 438 C {x + 7} 440 {x + 12} 444 {x + 14} 450"
        out += line(toes, LINE, 13) + line(toes, "#7a6257", 5.5)
    return out


def berries():
    # A little rowan twig. Waxwings eat almost nothing else in winter.
    twig = "M 366 488 C 384 480 398 466 408 448 M 390 474 C 402 474 412 472 420 468"
    leaf = "M 0 0 C 8 -14 26 -20 44 -14 C 38 2 20 12 0 0 Z"
    out = line(twig, LINE, 13) + line(twig, "#7b6a45", 5)
    for x, y, turn, size in ((406, 450, -52, 1), (384, 478, 160, .62)):
        out += f'<g transform="translate({x} {y}) rotate({turn}) scale({size})">' + shape(leaf, "url(#leaf)", 7) + line("M 6 -1 C 18 -4 28 -9 36 -11", "#d5dba6", 3, .8) + "</g>"
    for x, y, r in ((427, 456, 1.0), (404, 484, 1.12), (434, 484, 1.05)):
        out += (f'<g transform="translate({x} {y}) scale({r})"><circle r="21" fill="{LINE}"/><circle r="14" fill="url(#berry)"/>'
                f'<circle cx="-4.500" cy="-5" r="3.600" fill="#ffd2c4"/><circle cx="4.500" cy="6" r="2.800" fill="{LINE}" opacity=".6"/></g>')
    return out


# Only the head and neck, for small sizes. The bottom edge is running wax.
BUST = BODY[:BODY.index("C 389 214")] + ("C 389 214 386 230 392 256 C 398 280 396 304 382 312 C 372 316 366 308 358 306 C 350 305 350 312 346 322 C 341 332 328 331 324 320 "
        "C 321 311 318 307 310 308 C 302 309 302 317 297 328 C 291 339 276 337 272 325 C 269 314 266 307 257 307 C 248 307 246 315 236 312 "
        "C 214 306 206 284 212 262 C 217 243 227 224 232 202 ") + BODY[BODY.index("C 235 188"):]


def bust():
    return (shape(BUST, "url(#body)", 13) + line("M 262 176 C 274 164 288 158 304 158", "#f6d3aa", 8, .75)
            + line("M 284 308 L 284 320", "#f6d3aa", 7, .6))


# ---- Things the bird can wear. They use the same places as the head above.

def scarf():
    band = "M 208 254 C 250 274 330 282 388 256 C 396 266 396 280 390 290 C 330 312 250 304 200 282 C 196 270 200 260 208 254 Z"
    end = "M 330 282 C 346 286 360 284 370 280 C 374 306 382 330 388 350 C 376 360 356 362 342 358 C 338 332 334 306 330 282 Z"
    fringe = "".join(line(f"M {x} 356 L {x + 1} 370", LINE, 9) + line(f"M {x} 354 L {x + 1} 369", "#f3e4c8", 4) for x in (348, 359, 370, 381))
    return (fringe + shape(end, "#2f7f86", 8) + line("M 336 312 C 350 318 364 316 377 310", "#f3e4c8", 8) + line("M 341 336 C 354 342 370 340 384 334", "#f3e4c8", 8)
            + shape(band, "#38929a", 8) + "".join(line(d, "#f3e4c8", 8) for d in ("M 232 267 L 226 288", "M 274 276 L 270 298", "M 318 278 L 319 299", "M 358 270 L 362 291")))


def bowtie():
    left = "M 352 274 C 334 262 316 256 308 260 C 302 274 302 294 308 306 C 318 308 336 298 352 288 Z"
    right = "M 364 274 C 380 262 396 256 404 260 C 410 274 410 294 404 306 C 394 308 380 298 364 288 Z"
    dots = "".join(f'<circle cx="{x}" cy="{y}" r="4.500" fill="#f7e3bf"/>' for x, y in ((320, 274), (322, 292), (337, 281), (393, 274), (391, 292), (378, 281)))
    return shape(left, "#5a55a6", 8) + shape(right, "#5a55a6", 8) + dots + shape("M 350 270 C 356 266 362 266 367 270 C 371 278 371 286 367 293 C 362 297 356 297 350 293 C 346 286 346 278 350 270 Z", "#7a74c9", 7)


def glasses():
    # Round ones. The dark line sits behind the gold one.
    ring = '<circle cx="338" cy="211" r="33" fill="#bfe3e6" fill-opacity=".16" stroke="{c}" stroke-width="{w}"/>'
    arm = "M 306 205 C 284 200 262 198 240 202 M 371 208 C 378 204 384 204 391 206"
    return ring.format(c=LINE, w=16) + line(arm, LINE, 16) + ring.format(c="#f3c14f", w=7) + line(arm, "#f3c14f", 7) + line("M 320 196 C 324 190 330 187 336 186", "#fff", 5, .8)


def headphones():
    band = "M 262 214 C 236 150 274 112 316 118 C 350 122 372 146 376 176"
    cup = "M 262 176 C 284 172 298 190 298 212 C 298 236 284 250 264 248 C 244 246 234 230 235 211 C 236 192 246 179 262 176 Z"
    return line(band, LINE, 30) + line(band, "#e9e0d2", 14) + shape(cup, "#d6455a", 9) + '<circle cx="267" cy="212" r="19" fill="#2d2420"/><circle cx="267" cy="212" r="12" fill="#f3c14f"/>' + line("M 250 194 C 254 188 260 186 266 186", "#ff9d94", 5, .9)


def party():
    cone = "M 236 172 C 226 130 220 84 224 34 C 268 62 306 98 330 138 C 300 138 262 150 236 172 Z"
    out = shape(cone, "#4d79b8", 9)
    for d, c in (("M 230 128 C 250 110 270 100 293 96", "#f3c14f"), ("M 226 84 C 238 76 248 70 260 66", "#e4576a"), ("M 240 160 C 262 142 290 132 318 130", "#e4576a")):
        out += line(d, c, 13)
    band = "M 232 170 C 262 148 298 136 334 136"
    pom = "".join(line(d, LINE, 22) for d in ("M 224 34 L 208 14", "M 224 34 L 232 10", "M 224 34 L 200 38", "M 224 34 L 246 24")) + "".join(line(d, c, 8) for d, c in (("M 224 34 L 208 14", "#f3c14f"), ("M 224 34 L 232 10", "#e4576a"), ("M 224 34 L 200 38", "#8fc7c4"), ("M 224 34 L 246 24", "#f7e3bf")))
    return out + line(band, LINE, 26) + line(band, "#f7e3bf", 11) + pom


def santa():
    hat = "M 238 170 C 220 130 206 98 166 92 C 176 60 232 44 278 70 C 312 90 330 112 336 142 C 302 138 266 148 238 170 Z"
    band = "M 236 176 C 264 152 304 140 342 144"
    return (shape(hat, "#cf3148", 9) + line("M 204 84 C 236 78 270 90 292 112", "#8f1c33", 5, .6) + line("M 196 74 C 222 64 250 66 270 76", "#ef7a7a", 6, .8)
            + line(band, LINE, 46) + line(band, "#f6efe3", 28) + f'<circle cx="164" cy="104" r="31" fill="{LINE}"/><circle cx="164" cy="104" r="22" fill="#f6efe3"/>'
            + line("M 152 96 C 155 91 160 88 166 88", "#fff", 6))


def crown():
    gold = "M 230 178 L 222 108 L 256 134 L 266 82 L 296 116 L 324 76 L 336 142 C 300 140 262 152 230 178 Z"
    gems = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{c}"/>' for x, y, r, c in ((222, 108, 7, "#e4576a"), (266, 82, 7, "#58a7b0"), (324, 76, 7, "#e4576a"), (248, 154, 6, "#58a7b0"), (283, 138, 7, "#d6334b"), (317, 131, 6, "#58a7b0")))
    return shape(gold, "#f0b93a", 9) + line("M 236 166 C 262 148 298 134 332 134", "#ffe08d", 6, .9) + gems


def flower():
    petals = "".join(f'<ellipse cx="0" cy="-19" rx="11" ry="16" fill="{{c}}" stroke="{{c}}" stroke-width="{{w}}" transform="rotate({n * 60})"/>' for n in range(6))
    return f'<g transform="translate(262 158) rotate(10)">{petals.format(c=LINE, w=16)}{petals.format(c="#f8eef0", w=0)}<circle r="11" fill="#f3b53c"/><circle cx="-3" cy="-3" r="4" fill="#ffe08d"/></g>'


OUTFITS = {"scarf": scarf, "bowtie": bowtie, "glasses": glasses, "headphones": headphones, "party": party, "santa": santa, "crown": crown, "flower": flower}


def tidy(text):
    return re.sub(r"(\.\d*?)0+(?=[\" ])", lambda m: m.group(1) if m.group(1) != "." else "", text)


WHOLE = dict(box="0 0 512 512", move="translate(80 12) scale(.775)")
# The head fills the picture, so it can be tiny.
HEAD = dict(box="0 0 512 512", move="translate(-185 10) scale(1.42)")


def picture(name, inside, label="Waxwing", box="0 0 512 512", size=(512, 512), move=""):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{size[0]}" height="{size[1]}" viewBox="{box}" role="img" aria-label="{label}">\n{NOTE}\n'
           f'{gradients(inside)}<g transform="{move}">{inside}</g>\n</svg>\n')
    path = os.path.join(LOGO, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as file:
        file.write(tidy(svg))


def badge():
    # A round one for profile pictures. The flame sticks out at the top.
    stars = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#ffe9c2" opacity="{o}"/>' for x, y, r, o in
                    ((112, 190, 4, .8), (96, 262, 3, .6), (392, 150, 4, .8), (430, 236, 3, .7), (150, 136, 3, .6), (352, 108, 2.5, .7), (418, 310, 2.5, .5), (88, 322, 2.5, .5)))
    ring = f'<circle cx="256" cy="276" r="222" fill="{LINE}"/><circle cx="256" cy="276" r="210" fill="url(#rim)"/><circle cx="256" cy="276" r="196" fill="url(#night)"/>'
    glow = '<circle cx="272" cy="108" r="104" fill="url(#halo)"/>'
    hill = '<path d="M 84 368 C 150 340 216 384 286 366 C 346 350 392 352 431 364 C 396 430 330 472 256 472 C 182 472 118 432 84 368 Z" fill="#241a26" opacity=".6"/>'
    bird = big_tail() + big_stand() + big_crest() + big_body()
    return ring + stars + glow + hill + f'<g transform="translate(110 12) scale(.665)">{bird}</g>'


def wordmark():
    letters = open(os.path.join(HERE, "tools/wordmark-letters.txt")).read().strip()
    # Wax running down from some of the letters
    runs = ((58, 292, 34, 15), (146, 291, 20, 11), (247, 292, 24, 12), (330, 290, 44, 14), (408, 292, 22, 12), (590, 292, 40, 15), (686, 288, 20, 11), (785, 292, 30, 14), (868, 290, 24, 12), (962, 288, 46, 14), (1066, 340, 24, 13))
    drips = "".join(f"M {x - w} {y - 16} C {x - w + 3} {y} {x - w * .62:.1f} {y + long * .4:.1f} {x - w * .62:.1f} {y + long * .7:.1f} C {x - w * .7:.1f} {y + long + 12} {x + w * .7:.1f} {y + long + 12} {x + w * .62:.1f} {y + long * .7:.1f} C {x + w * .62:.1f} {y + long * .4:.1f} {x + w - 3} {y} {x + w} {y - 16} Z " for x, y, long, w in runs)
    # Two paths and not one. Where shapes in the same path overlap, they can make holes.
    def both(more):
        return f'<path d="{drips}" {more}/><path d="{letters}" {more}/>'
    # A light line at the top left of each letter makes it look wet
    shine = "".join(line(d, "#fff", 8, .5) for d in (
        "M 22 208 C 24 192 29 180 38 175", "M 162 176 C 170 175 176 181 180 190", "M 246 184 C 258 176 274 173 288 174", "M 396 184 C 398 177 404 174 410 175", "M 482 176 C 488 173 494 174 498 178",
        "M 550 208 C 552 192 557 180 566 175", "M 690 176 C 698 175 704 181 708 190", "M 773 196 C 773 190 776 186 780 185", "M 858 180 C 859 173 864 170 870 170", "M 916 180 C 928 175 940 176 950 183",
        "M 1026 218 C 1028 200 1038 186 1054 180", "M 1140 162 C 1146 158 1152 159 1156 164")) + "".join(line(f"M {x - 3} {y + 4} L {x - 3} {y + long * .55:.0f}", "#fff", 5, .4) for x, y, long, w in runs if long > 26)
    flame = ('<g transform="translate(786.5 156.4) scale(.62) translate(-133 -184)">' + shape(FLAME, "url(#crest)", 16)
             + '<path d="M 124 112 C 116 114 111 136 111 152 C 111 166 118 174 134 172 C 152 174 160 168 159 152 C 158 134 134 110 124 112 Z" fill="url(#core)"/>' + line("M 97 98 C 97 84 96 66 100 58", "#ffe3a0", 7, .85) + "</g>")
    bird = f'<g transform="translate(330 -162) scale(.6)">{big_tail()}{big_feet()}{big_crest()}{big_body()}</g>'
    return (both(f'fill="{LINE}" stroke="{LINE}" stroke-width="20" stroke-linejoin="round"') + flame
            + both('fill="url(#letters)"') + shine + bird)


if __name__ == "__main__":
    back = big_tail() + big_stand()
    picture("waxwing-icon.svg", back + big_crest() + big_body(), **WHOLE)
    picture("waxwing-icon-asleep.svg", back + big_crest() + big_body(True), "Waxwing, asleep", **WHOLE)
    picture("waxwing-small.svg", crest(0) + bust() + face(), **HEAD)
    picture("waxwing-small-asleep.svg", crest(0) + bust() + face(True), "Waxwing, asleep", **HEAD)
    picture("waxwing-badge.svg", badge())
    picture("waxwing-wordmark.svg", wordmark(), box="-18 -186 1218 584", size=(1218, 584))

    # The same bird in pieces, so the shell can move them
    for name, inside in (("back", back), ("crest", big_crest(loose=False)), ("crest-loose", big_crest()), ("front", big_body()), ("front-asleep", big_body(True))):
        picture(f"parts/{name}.svg", inside, **WHOLE)
    for name, inside in (("head", bust() + face()), ("head-asleep", bust() + face(True)), ("head-crest", crest(0))):
        picture(f"parts/{name}.svg", inside, **HEAD)
    for name, draw in OUTFITS.items():
        picture(f"parts/wear-{name}.svg", f'<g transform="{ON_HEAD}">{draw()}</g>', f"A {name}", **WHOLE)
        picture(f"parts/head-wear-{name}.svg", draw(), f"A {name}", **HEAD)
    print(len(OUTFITS), "outfits, and the logo files in assets/logo")
