"""Builds the 3D waxwing in Blender. Nothing here is drawn by hand: the body is
a soft shape made from a few round ones, and then a few thousand feathers get
laid over it like roof tiles.

x points forward, y to the bird's left and z up. The bird is about 1.6 tall.
render.py uses this. It isn't needed to run Waxwing.
"""
import math
import bpy
import numpy as np

SPACE, FACE = 1.0, True             # flat.py uses bigger feathers, and draws the face itself
rng = np.random.default_rng(7)      # the same numbers each time, so the bird never changes


def norm(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def colour(text):
    """#rrggbb the way Blender wants it (linear light)."""
    c = np.array([int(text[i:i + 2], 16) / 255 for i in (1, 3, 5)])
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def mix(a, b, part):
    part = np.clip(np.asarray(part, float), 0, 1)[..., None]
    return a * (1 - part) + b * part


def smooth(low, high, value):
    t = np.clip((np.asarray(value, float) - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


# --------------------------------------------------------------- soft shapes
# Each of these says how far a point is from a shape. Under 0 is inside.

def ball(p, at, size, turn=0.0):
    """A stretched ball. "turn" tips it forward, in degrees."""
    q = p - np.array(at, float)
    a = math.radians(turn)
    x, z = q[..., 0] * math.cos(a) + q[..., 2] * math.sin(a), -q[..., 0] * math.sin(a) + q[..., 2] * math.cos(a)
    q = np.stack([x, q[..., 1], z], -1)
    size = np.array(size, float)
    far = np.linalg.norm(q / size, axis=-1)
    return far * (far - 1) / np.maximum(np.linalg.norm(q / size ** 2, axis=-1), 1e-6)


def stick(p, a, b, ra, rb):
    """A round stick that can be thinner at one end."""
    a, b = np.array(a, float), np.array(b, float)
    t = np.clip(((p - a) @ (b - a)) / np.dot(b - a, b - a), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * (b - a)), axis=-1) - (ra + (rb - ra) * t)


def join(a, b, soft):
    """Puts two shapes together like wax that melted a bit."""
    h = np.clip(0.5 + 0.5 * (b - a) / soft, 0, 1)
    return b * (1 - h) + a * h - soft * h * (1 - h)


HEAD = np.array([0.335, 0.0, 0.60])
EYE = np.array([0.425, 0.158, 0.632])
LEAN = 56                            # how upright it sits, in degrees
ALONG = np.array([math.cos(math.radians(LEAN)), 0, math.sin(math.radians(LEAN))])


def body(p):
    d = ball(p, (0.01, 0, 0.0), (0.52, 0.355, 0.375), LEAN)
    d = join(d, ball(p, (0.14, 0, 0.10), (0.33, 0.335, 0.345), LEAN), 0.10)          # chest
    d = join(d, ball(p, HEAD, (0.245, 0.212, 0.222), 10), 0.17)
    d = join(d, stick(p, (0.44, 0, 0.60), (0.50, 0, 0.585), 0.105, 0.06), 0.07)     # where the beak starts
    d = join(d, stick(p, (-0.20, 0, -0.30), (-0.42, 0, -0.60), 0.20, 0.085), 0.16)  # towards the tail
    d = join(d, stick(p, (0.05, 0.13, -0.28), (0.08, 0.11, -0.43), 0.11, 0.05), 0.07)
    return join(d, stick(p, (0.05, -0.13, -0.28), (0.08, -0.11, -0.43), 0.11, 0.05), 0.07)


def slope(f, p, e=0.004):
    """Which way is out."""
    steps = np.eye(3) * e
    return norm(np.stack([f(p + s) - f(p - s) for s in steps], -1))


def surface(f, low, high, step):
    """Turns a soft shape into a mesh. The method is called surface nets: every
    small cube that the surface goes through gets one point."""
    axes = [np.arange(l, h, step) for l, h in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    d = np.concatenate([f(part) for part in np.array_split(grid, 24)])
    inside = d < 0
    n = np.array(d.shape) - 1
    total, count = np.zeros((*n, 3)), np.zeros(n)
    corner = lambda a, o: a[o[0]:o[0] + n[0], o[1]:o[1] + n[1], o[2]:o[2] + n[2]]
    for axis in range(3):
        for i in range(2):
            for j in range(2):
                o = [0, 0, 0]
                o[(axis + 1) % 3], o[(axis + 2) % 3] = i, j
                e = list(o)
                e[axis] = 1
                da, db = corner(d, o), corner(d, e)
                cross = (da < 0) != (db < 0)
                t = np.where(cross, da / np.where(cross, da - db, 1), 0)
                at = np.zeros((*n, 3)) + np.array(o, float)
                at[..., axis] += t
                total += at * cross[..., None]
                count += cross
    used = count > 0
    number = np.full(n, -1)
    number[used] = np.arange(used.sum())
    place = np.stack(np.nonzero(used), -1)
    points = (place + total[used] / count[used][:, None]) * step + np.array(low)
    faces = []
    for axis in range(3):
        b, c = (axis + 1) % 3, (axis + 2) % 3
        one, two = [slice(None)] * 3, [slice(None)] * 3
        one[axis], two[axis] = slice(0, -1), slice(1, None)
        change = inside[tuple(one)] != inside[tuple(two)]
        at = np.stack(np.nonzero(change), -1)
        at = at[(at[:, b] > 0) & (at[:, c] > 0) & (at[:, b] < n[b]) & (at[:, c] < n[c])]
        first = inside[tuple(at.T)]
        quad = []
        for db, dc in ((0, 0), (1, 0), (1, 1), (0, 1)):
            q = at.copy()
            q[:, b] -= db
            q[:, c] -= dc
            quad.append(number[tuple(q.T)])
        quad = np.stack(quad, -1)
        quad[~first] = quad[~first][:, ::-1]
        faces.append(quad)
    return points, np.concatenate(faces)


# --------------------------------------------------------------- Blender things

def material(name, rough=0.6, **more):
    """Takes its colour from the mesh, so one material fits every feather."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    b = nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "paint"
    links.new(paint.outputs["Color"], b.inputs["Base Color"])
    for key, value in more.items():
        b.inputs[key.replace("_", " ")].default_value = value
    return m


def feather_material(name, glow=0.0):
    m = material(name, 0.62, Sheen_Weight=0.25)
    nodes, links = m.node_tree.nodes, m.node_tree.links
    b, paint = nodes["Principled BSDF"], nodes["Color Attribute"]
    # Thin slanted lines, like the hairs of a feather.
    uv = nodes.new("ShaderNodeUVMap")
    wave = nodes.new("ShaderNodeTexWave")
    wave.inputs["Scale"].default_value = 5.0
    wave.inputs["Distortion"].default_value = 1.6
    wave.bands_direction = "DIAGONAL"
    links.new(uv.outputs["UV"], wave.inputs["Vector"])
    dark = nodes.new("ShaderNodeMix")
    dark.data_type = "RGBA"
    dark.blend_type = "MULTIPLY"
    dark.inputs[0].default_value = 0.20
    links.new(paint.outputs["Color"], dark.inputs[6])
    links.new(wave.outputs["Color"], dark.inputs[7])
    links.new(dark.outputs[2], b.inputs["Base Color"])
    if glow:
        links.new(paint.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = glow
    return m


def add_mesh(name, points, faces, paint, mat, uv=None):
    if len(faces) == 0:
        return None
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points.tolist(), [], np.asarray(faces).tolist())
    layer = mesh.color_attributes.new("paint", "FLOAT_COLOR", "POINT")
    layer.data.foreach_set("color", np.concatenate([paint, np.ones((len(paint), 1))], 1).ravel())
    if uv is not None:
        corners = np.zeros(len(mesh.loops), int)
        mesh.loops.foreach_get("vertex_index", corners)
        mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[corners].ravel())
    mesh.shade_smooth()
    thing = bpy.data.objects.new(name, mesh)
    thing.data.materials.append(mat)
    bpy.context.collection.objects.link(thing)
    return thing


class Feathers:
    """Collects feathers and makes one mesh of them all."""
    def __init__(self, across=7, down=12):
        self.ACROSS, self.DOWN = across, down
        self.points, self.paint, self.uv = [], [], []

    def add(self, at, way, out, length, width, colours, bend=0.0, lift=0.0, tip=0.5, cup=0.10, sweep=0.0):
        """One feather. It starts at "at" and goes "way", and "out" is up from
        the skin. colours(along, side) gives the colour at each point. tip is
        how pointed it is: 0.3 is pointed, 0.8 is round."""
        way = norm(way)
        out = norm(out - np.dot(out, way) * way)
        side = np.cross(out, way)
        t = np.linspace(0, 1, self.DOWN)[:, None]
        s = np.linspace(-1, 1, self.ACROSS)[None, :]
        # Narrow at the start, widest past the middle, and round at the end.
        wide = np.sin(np.clip(t * 1.25, 0, 1) * math.pi / 2) ** 0.7 * np.clip(1 - t ** (2 + tip * 6), 0, 1) ** 0.5
        along = t * length
        up = lift * along + bend * length * t ** 2 - cup * width * (s ** 2) * wide + 0.02 * width * (1 - np.abs(s)) ** 3
        # The hairs point to the tip, so the sides sit further back.
        back = -0.30 * width * np.abs(s) * wide
        p = (at + way * (along + back)[..., None] + side * (s * wide * width / 2 + sweep * length * t ** 2)[..., None] + out * up[..., None])
        self.points.append(p.reshape(-1, 3))
        t, s = np.broadcast_arrays(t, s)
        self.paint.append(np.asarray(colours(t.ravel(), s.ravel())).reshape(-1, 3))
        shift = rng.random() * 5
        self.uv.append(np.stack([np.abs(s.ravel()) + shift, t.ravel() * length / max(width, 1e-3) + shift], -1))

    def build(self, name, mat):
        a, d = self.ACROSS, self.DOWN
        i = (np.arange(d - 1)[:, None] * a + np.arange(a - 1)[None, :]).ravel()
        one = np.stack([i, i + a, i + a + 1, i + 1], -1)
        faces = np.concatenate([one + n * a * d for n in range(len(self.points))])
        return add_mesh(name, np.concatenate(self.points), faces, np.concatenate(self.paint), mat, np.concatenate(self.uv))


def settle(at, way, length, high, bend):
    """How much a feather has to lift so that its tip ends up just above the skin."""
    tip = np.asarray(at) + norm(way) * length
    return (high - body(tip)) / length - bend


# --------------------------------------------------------------- what colour is where

BUFF, CROWN, BACK = colour("#c8956b"), colour("#c98a5a"), colour("#8d7363")
BELLY, RUMP, RUST = colour("#e6cf9c"), colour("#8b8480"), colour("#a5532c")
BLACK, WHITE = colour("#15110f"), colour("#f4ead9")
WING, WING_DARK = colour("#75604f"), colour("#332b2a")
YELLOW, RED = colour("#f6bd2c"), colour("#d3142c")


def mask_edge(p):
    """How far inside the black mask a point is. 0 is the edge."""
    u = p[..., 0] - HEAD[0]
    v = p[..., 2] - (HEAD[2] + 0.026 + 0.10 * np.clip(-u, 0, 1))
    wide = 0.060 * smooth(-0.185, 0.02, u) - 0.030 * smooth(-0.13, -0.20, u)
    eye = wide - np.abs(v)
    chin = 0.098 - np.linalg.norm((p - np.array([0.505, 0, 0.512])) * np.array([1.0, 0.85, 1.15]), axis=-1)
    front = 0.066 - np.linalg.norm(p - np.array([0.545, 0, 0.60]), axis=-1)
    return np.maximum(np.maximum(eye, chin), front)


def skin(p):
    """The colour of the small feathers at a point on the body."""
    along = (p - np.array([0, 0, 0.02])) @ ALONG              # -0.7 tail end, +0.8 head
    across = np.array([ALONG[2], 0, -ALONG[0]])
    front = p @ across                                        # over 0 is the belly side
    c = mix(BACK, BUFF, smooth(-0.10, 0.10, front + 0.45 * along - 0.10))
    c = mix(c, CROWN, smooth(0.50, 0.68, along))
    c = mix(c, BELLY, smooth(0.10, 0.26, front - 0.35 * np.clip(along, 0, 1)) * smooth(0.36, 0.08, along))
    c = mix(c, RUMP, smooth(-0.30, -0.42, along) * smooth(0.02, -0.06, front))
    c = mix(c, RUST, smooth(-0.44, -0.56, along) * smooth(0.0, 0.07, front))
    if not FACE:
        return c
    edge = mask_edge(p)
    c = mix(c, WHITE, smooth(-0.022, -0.012, edge) * smooth(0.0, -0.004, edge) * smooth(0.52, 0.47, p[..., 0]) * smooth(0.13, 0.17, p[..., 0]))
    return mix(c, BLACK, smooth(-0.008, -0.002, edge))


# --------------------------------------------------------------- the parts

def make_body():
    points, faces = surface(body, (-0.75, -0.48, -0.85), (0.72, 0.48, 0.98), 0.013)
    add_mesh("body", points, faces, skin(points) * 0.8, material("skin", 0.8))

    # Pick places for the small feathers, not too close together.
    points, _ = surface(body, (-0.75, -0.48, -0.85), (0.72, 0.48, 0.98), 0.0085)
    face = smooth(0.34, 0.20, np.linalg.norm(points - HEAD, axis=-1))
    cells, places, sizes = {}, [], []
    for i in rng.permutation(len(points)):
        p = points[i]
        space = (0.027 - 0.012 * face[i]) * SPACE
        key = tuple(np.floor(p / (0.027 * SPACE)).astype(int))
        near = [q for dx in (-1, 0, 1) for dy in (-1, 0, 1) for dz in (-1, 0, 1) for q in cells.get((key[0] + dx, key[1] + dy, key[2] + dz), ())]
        if all(np.dot(p - q, p - q) > space * space for q in near):
            cells.setdefault(key, []).append(p)
            places.append(p)
            sizes.append((0.098 - 0.056 * face[i]) * SPACE ** 0.7)
    places, sizes = np.array(places), np.array(sizes)
    outs, paints = slope(body, places), skin(places)
    head = smooth(0.32, 0.20, np.linalg.norm(places - HEAD, axis=-1))[:, None]
    # Feathers lie back, away from the beak and towards the tail.
    ways = (1 - head) * -ALONG + head * norm(places - np.array([0.60, 0, 0.58]))
    ways = norm(ways - np.sum(ways * outs, -1, keepdims=True) * outs + rng.normal(0, 0.09, places.shape))
    sizes = sizes * (0.85 + 0.3 * rng.random(len(sizes)))
    bend = -0.16
    lifts = (0.0065 - body(places + ways * sizes[:, None])) / sizes - bend
    small = Feathers(7, 7)
    for p, out, way, size, lift, paint in zip(places, outs, ways, sizes, lifts, paints):
        ink = paint * (0.88 + 0.20 * rng.random())
        small.add(p - out * 0.003, way, out, size, size * 0.78,
                  lambda t, s, ink=ink: mix(ink * 0.66, ink * 1.10, smooth(0.15, 0.95, t)), bend=bend, lift=lift, tip=0.6, cup=0.10)
    small.build("small feathers", feather_material("feather"))
    return len(places)


def make_wings():
    wing, wax = Feathers(), []
    for y in (1, -1):
        def spot(back, down):
            """A place on the side of the body: how far back, and how far down."""
            p = np.array([0.12, 0, 0.32]) - ALONG * back + np.array([ALONG[2], 0, -ALONG[0]]) * down
            # Push it out until it's just above the feathers.
            low, high = 0.0, 0.6
            for _ in range(22):
                middle = (low + high) / 2
                if body(np.array([p[0], y * middle, p[2]])) < 0:
                    low = middle
                else:
                    high = middle
            return np.array([p[0], y * low, p[2]])

        def feather(back, down, length, width, angle, colours, high, **more):
            at = spot(back, down)
            out = slope(body, at)
            across = np.array([ALONG[2], 0, -ALONG[0]])
            way = -ALONG * math.cos(math.radians(angle)) + across * math.sin(math.radians(angle))
            way = way - np.dot(way, out) * out * 0.9
            way = norm(way + np.array([0, -y * 0.10, 0]))
            bend = more.pop("bend")
            lift = settle(at + out * high, way, length, high, bend)
            wing.add(at + out * high, way, out, length, width, colours, bend=bend, lift=lift, **more)
            end = at + out * high + way * length * 0.985 + out * (lift + bend) * length
            return end, norm(way + out * (lift + 2 * bend)), out

        # The long ones at the end of the wing, with yellow edges at the tip
        for n in range(9):
            part = n / 8
            def long_paint(t, s, n=n):
                c = mix(WING_DARK * 0.9, WING_DARK * 1.35, np.abs(s))
                c = mix(c, YELLOW, smooth(0.80, 0.87, t) * smooth(-0.25, 0.05, s * y) * (n > 1))
                return mix(c, WHITE, smooth(0.95, 0.99, t) * 0.8)
            feather(0.42 + 0.030 * part, 0.045 - 0.115 * part, 0.62 - 0.17 * part, 0.085, -3 + 5 * part, long_paint, 0.012 + 0.003 * n, bend=-0.03, tip=0.45, cup=0.05)
        # The middle ones. These end in drops of red wax.
        for n in range(7):
            part = n / 6
            def middle_paint(t, s):
                c = mix(WING * 0.85, colour("#8f7663"), np.abs(s))
                return mix(c, WHITE, smooth(0.90, 0.95, t) * 0.75)
            end, way, out = feather(0.24 + 0.055 * part, 0.165 - 0.21 * part, 0.40 - 0.03 * part, 0.125, 5 - 3 * part, middle_paint, 0.030 + 0.0038 * n, bend=-0.04, tip=0.7, cup=0.06)
            wax.append((end, way, out))
        # Rows of short feathers over those, like roof tiles
        for row, (back, count, length, width) in enumerate(((0.215, 11, 0.185, 0.105), (0.145, 11, 0.160, 0.095), (0.080, 11, 0.140, 0.085), (0.020, 10, 0.125, 0.078), (-0.035, 9, 0.110, 0.070), (-0.085, 9, 0.100, 0.062), (-0.125, 8, 0.095, 0.058))):
            for n in range(count):
                part = np.clip((n + rng.uniform(-0.18, 0.18)) / (count - 1), 0, 1)
                ink = mix(colour("#84695a"), mix(BACK, BUFF, 0.35), row / 6) * (0.92 + 0.16 * rng.random())
                feather(back + 0.02 * math.sin(part * math.pi), 0.19 - 0.33 * part, length, width, 6 - 8 * part,
                        lambda t, s, ink=ink: mix(ink * 0.60, mix(ink, colour("#c9ab90"), 0.30), smooth(0.35, 0.98, t)), 0.050 - 0.0068 * row + 0.0009 * n, bend=-0.12, tip=0.75, cup=0.10)
    wing.build("wings", bpy.data.materials["feather"])

    # The drops themselves
    add_mesh("wax places", np.array([end for end, _, _ in wax]), [], None, None)
    drop = lambda p: join(ball(p, (0.030, 0, 0), (0.034, 0.017, 0.013)), ball(p, (0.0, 0, 0), (0.030, 0.008, 0.008)), 0.012)
    points, faces = surface(drop, (-0.05, -0.03, -0.03), (0.08, 0.03, 0.03), 0.004)
    shiny = material("wax drop", 0.12, Coat_Weight=1.0, Subsurface_Weight=0.15)
    everything, sides = [], []
    for end, way, out in wax:
        turn = np.stack([way, np.cross(out, way), out], 0)
        sides.append(faces + len(everything) * len(points))
        everything.append(points * 1.32 @ turn + end)
    everything = np.concatenate(everything)
    add_mesh("wax drops", everything, np.concatenate(sides), np.tile(RED, (len(everything), 1)), shiny)


def make_tail():
    tail = Feathers()
    start = np.array([-0.30, 0, -0.43])
    way = norm(np.array([-0.66, 0, -0.80]))
    up = norm(np.array([-0.80, 0, 0.66]))
    for n in range(12):
        side = (n - 5.5) / 5.5
        def paint(t, s):
            c = mix(colour("#7f7672"), colour("#5a514e"), smooth(0.2, 0.6, t))
            c = mix(c, BLACK * 1.4, smooth(0.58, 0.72, t))
            return mix(c, YELLOW * 1.05, smooth(0.825, 0.845, t))
        turned = norm(way + np.array([0, side * 0.30, 0]))
        tail.add(start + np.array([0, side * 0.06, 0]) + up * (0.012 * (1 - abs(side)) * 5 - 0.02), turned, up + np.array([0, side * 0.35, 0]), 0.62 - 0.05 * abs(side), 0.125, paint, bend=0.02, tip=0.85, cup=0.06)
    # A few short ones that hide where they start, above and below
    for n in range(26):
        above = n % 2 == 0
        side = rng.uniform(-1, 1)
        ink = (RUMP if above else RUST) * (0.85 + 0.3 * rng.random())
        at = start + way * rng.uniform(-0.08, 0.10) + np.array([0, side * 0.075, 0]) + up * (0.055 if above else -0.055) * (1.05 - 0.4 * abs(side))
        tail.add(at, way + np.array([0, side * 0.12, 0]), up if above else -up, 0.20, 0.10, lambda t, s, ink=ink: mix(ink * 0.75, ink * 1.1, t), bend=-0.05, tip=0.6)
    tail.build("tail", bpy.data.materials["feather"])


def make_crest():
    """The crest is feathers and a flame at the same time."""
    fire = Feathers()
    dark, orange, gold, pale = colour("#a5201c"), colour("#e4501a"), colour("#f79a22"), colour("#ffd978")
    roots = 84
    for n in range(roots):
        layer = n / (roots - 1)                  # 0 is outside, 1 is in the middle
        side = (n * 0.618 % 1 * 2 - 1) * (1 - 0.75 * layer)
        back = n * 0.7549 % 1
        at = np.array([0.40 - 0.26 * back, side * 0.075, 0])
        z = 1.0
        low, high = HEAD[2], HEAD[2] + 0.4
        for _ in range(18):
            z = (low + high) / 2
            if body(np.array([at[0], at[1], z])) < 0:
                low = z
            else:
                high = z
        at[2] = low - 0.02
        way = norm(np.array([-0.62 - 0.55 * back, side * 0.12, 1.0 - 0.35 * back]))
        out = norm(np.array([-0.7, side * 1.2, 0.5]))
        length = (0.50 - 0.20 * abs(back - 0.35)) * (0.72 + 0.32 * rng.random()) * (1 - 0.35 * layer)
        inner = layer > 0.6
        def paint(t, s, inner=inner):
            if inner:
                return mix(mix(orange, gold, smooth(0.0, 0.3, t)), pale, smooth(0.25, 0.8, t))
            c = mix(mix(CROWN, dark, smooth(0.02, 0.20, t)), orange, smooth(0.15, 0.50, t))
            return mix(c, gold, smooth(0.50, 0.95, t))
        fire.add(at, way, out, length * 1.08, 0.075 * (0.8 + 0.5 * rng.random()), paint, bend=0.16 + rng.normal(0, 0.06), tip=0.12, cup=0.25, sweep=rng.normal(0, 0.035))
    fire.build("crest", feather_material("fire", 0.35))


def make_face():
    # Eyes: a dark red-brown ball with a black middle and a clear layer on top
    for y in (1, -1):
        at = np.array([EYE[0], 0, EYE[2]])
        low, high = 0.0, 0.4
        for _ in range(22):
            middle = (low + high) / 2
            if body(np.array([at[0], middle, at[2]])) < 0:
                low = middle
            else:
                high = middle
        at[1] = low - 0.021
        look = norm(np.array([0.30, 1.0, 0.05]))
        f = lambda p: np.linalg.norm(p, axis=-1) - 0.043
        points, faces = surface(f, (-0.06,) * 3, (0.06,) * 3, 0.004)
        paint = mix(colour("#7a2c10"), colour("#050303"), smooth(0.80, 0.86, norm(points) @ look))
        points, at, look = points * np.array([1, y, 1]), at * np.array([1, y, 1]), look
        if y < 0:
            faces = faces[:, ::-1]
        add_mesh("eye", points + at, faces, paint, material("eye", 0.03, Coat_Weight=1.0))

    # A short wide beak with a small hook, and a line where it opens
    def upper(p):
        d = stick(p, (0.51, 0, 0.602), (0.660, 0, 0.586), 0.054, 0.016)
        d = join(d, stick(p, (0.660, 0, 0.586), (0.678, 0, 0.566), 0.016, 0.005), 0.014)
        return np.maximum(d, 0.577 - p[..., 2] - 0.06 * smooth(0.63, 0.67, p[..., 0]))
    lower = lambda p: np.maximum(stick(p, (0.51, 0, 0.568), (0.645, 0, 0.571), 0.042, 0.010), p[..., 2] - 0.574)
    horn = material("beak", 0.32, Coat_Weight=0.3)
    for name, f, ink in (("beak top", upper, "#2b2422"), ("beak bottom", lower, "#3a302c")):
        points, faces = surface(f, (0.45, -0.08, 0.49), (0.71, 0.08, 0.68), 0.0045)
        add_mesh(name, points, faces, np.tile(colour(ink), (len(points), 1)), horn)


TOP = -0.545            # the top of the candle


def make_feet():
    def f(p):
        d = np.full(p.shape[:-1], 9.0)
        for y in (0.115, -0.115):
            heel = (0.085, y, TOP + 0.035)
            d = join(d, stick(p, (0.075, y, -0.40), heel, 0.022, 0.019), 0.01)
            for x, side in ((0.125, 0.0), (0.105, 0.065), (0.105, -0.065), (-0.085, 0.0)):
                knuckle = (heel[0] + x * 0.55, y + side * 0.55, TOP + 0.036)
                tip = (heel[0] + x, y + side, TOP + 0.014)
                claw = (heel[0] + x * 1.28, y + side * 1.25, TOP + 0.002)
                d = join(d, stick(p, heel, knuckle, 0.018, 0.017), 0.008)
                d = join(d, stick(p, knuckle, tip, 0.017, 0.013), 0.008)
                d = join(d, stick(p, tip, claw, 0.010, 0.003), 0.004)
        return d
    points, faces = surface(f, (-0.12, -0.28, TOP - 0.03), (0.32, 0.28, -0.34), 0.0065)
    add_mesh("feet", points, faces, np.tile(colour("#2f2826"), (len(points), 1)), material("feet", 0.5))


def make_candle():
    runs = [(angle + rng.uniform(-0.12, 0.12), rng.uniform(0.08, 0.20), rng.uniform(0.026, 0.042)) for angle in np.linspace(0, 2 * math.pi, 15)[:-1]]
    middle, wide, deep = np.array([0.04, 0]), 0.325, 0.27

    def f(p):
        round_ = np.linalg.norm(p[..., :2] - middle, axis=-1)
        d = np.maximum(round_ - wide + 0.05, np.abs(p[..., 2] - (TOP - deep / 2)) - deep / 2 + 0.05)
        q = np.stack([np.maximum(round_ - wide + 0.045, 0), np.maximum(np.abs(p[..., 2] - (TOP - deep / 2)) - deep / 2 + 0.045, 0)], -1)
        d = np.linalg.norm(q, axis=-1) - 0.045 + np.minimum(np.maximum(round_ - wide + 0.045, np.abs(p[..., 2] - (TOP - deep / 2)) - deep / 2 + 0.045), 0)
        # The rim that melted, and the wax that ran down from it
        ring = np.stack([round_ - wide + 0.018, p[..., 2] - TOP + 0.022], -1)
        d = join(d, np.linalg.norm(ring, axis=-1) - 0.034, 0.03)
        for angle, long, thick in runs:
            x, y = middle + np.array([math.cos(angle), math.sin(angle)]) * (wide + 0.003)
            d = join(d, stick(p, (x, y, TOP - 0.02), (x, y, TOP - long), thick * 0.75, thick), 0.03)
        # A shallow pool on top
        return np.maximum(d, -(np.linalg.norm((p - np.array([0.04, 0, TOP + 0.33])), axis=-1) - 0.345))
    points, faces = surface(f, (-0.40, -0.44, TOP - 0.42), (0.48, 0.44, TOP + 0.05), 0.013)
    paint = mix(colour("#9c1730"), colour("#d8384a"), smooth(TOP - 0.27, TOP, points[:, 2]))
    add_mesh("candle", points, faces, paint, material("candle", 0.28, Subsurface_Weight=0.35, Subsurface_Scale=0.08, Coat_Weight=0.4))


def make_berries():
    """A small rowan twig on the edge of the candle."""
    spots = [(0.33, -0.14, 0.036), (0.29, -0.215, 0.037), (0.355, -0.215, 0.035), (0.315, -0.18, 0.092)]
    points, faces = surface(lambda p: np.linalg.norm(p, axis=-1) - 0.040, (-0.06,) * 3, (0.06,) * 3, 0.0055)
    mat = material("berry", 0.18, Coat_Weight=0.8, Subsurface_Weight=0.1)
    for x, y, z in spots:
        out = norm(np.array([x - 0.2, y, 0.03]))
        paint = mix(colour("#c8182a"), colour("#3a0a0c"), smooth(0.93, 0.97, norm(points) @ out))
        add_mesh("berry", points + np.array([x, y, TOP + z]), faces, paint, mat)
    leaves = Feathers()
    for x, y, turn, long in ((0.30, -0.10, 65, 0.17), (0.25, -0.20, 205, 0.15), (0.33, -0.25, -60, 0.16)):
        way = np.array([math.cos(math.radians(turn)), math.sin(math.radians(turn)), 0.25])
        leaves.add(np.array([x, y, TOP + 0.03]), way, np.array([0, 0, 1.0]), long, long * 0.42, lambda t, s: mix(colour("#6f8f3c"), colour("#33561f"), np.abs(s) * 0.6 + 0.3 * t), bend=-0.25, tip=0.2, cup=-0.2)
    leaves.build("leaves", bpy.data.materials["feather"])


def make():
    count = make_body()
    make_wings()
    make_tail()
    make_crest()
    make_face()
    make_feet()
    make_candle()
    make_berries()
    return count
