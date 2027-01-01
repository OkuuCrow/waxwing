"""Makes the pictures of the 3D bird. Run it like this:

    blender -b --factory-startup -P tools/bird3d/render.py -- still out.png 900 40
    blender -b --factory-startup -P tools/bird3d/render.py -- turn folder 192 96

"still" makes one picture: size, and how far it's turned. "turn" makes all the
pictures for one full turn: size, and how many. For the close-up, put this in
front of it: PIVOT=0.27 VIEW=16 LOOK=0.70

Debian's Blender can't clean up noise. CLEAN=0 SAMPLES=200 works there, slowly.
Then sheet.py puts the pictures together.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import model

what, target, size, number = sys.argv[sys.argv.index("--") + 1:][:4]
size, number = int(size), int(number)
samples = int(os.environ.get("SAMPLES", "48"))

for thing in list(bpy.data.objects):
    bpy.data.objects.remove(thing)
count = model.make()

# Everything hangs on one point, so turning that turns the bird.
middle = bpy.data.objects.new("middle", None)
bpy.context.collection.objects.link(middle)
for thing in bpy.data.objects:
    if thing.type == "MESH":
        thing.parent = middle
        # The close-up turns around the head and not around the candle.
        thing.location.x = -float(os.environ.get("PIVOT", "0"))


def lamp(name, at, energy, wide, ink):
    data = bpy.data.lights.new(name, "AREA")
    data.energy, data.size, data.color = energy, wide, ink
    thing = bpy.data.objects.new(name, data)
    thing.location = at
    aim(thing, (0, 0, 0.1))
    bpy.context.collection.objects.link(thing)


def aim(thing, at):
    from mathutils import Vector
    thing.rotation_euler = (Vector(at) - Vector(thing.location)).to_track_quat("-Z", "Y").to_euler()


lamp("key", (-2.2, -4.6, 3.4), 430, 1.8, (1.0, 0.93, 0.83))
lamp("fill", (4.2, -3.0, 0.8), 130, 3.0, (0.80, 0.88, 1.0))
lamp("rim", (1.6, 3.8, 3.0), 420, 1.6, (1.0, 0.86, 0.70))
world = bpy.data.worlds.new("world")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.58, 0.66, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.38

eye = bpy.data.cameras.new("camera")
eye.lens = 100
camera = bpy.data.objects.new("camera", eye)
camera.location = (0, -7.4, 1.05)
aim(camera, (0, 0, float(os.environ.get("LOOK", "0.13"))))
bpy.context.collection.objects.link(camera)
eye.sensor_width = float(os.environ.get("VIEW", "31"))

scene = bpy.context.scene
scene.camera, scene.world = camera, world
scene.render.engine = "CYCLES"
scene.cycles.samples = samples
scene.cycles.use_denoising = os.environ.get("CLEAN", "1") == "1"
scene.cycles.max_bounces = 5
scene.render.use_persistent_data = True
scene.render.film_transparent = True
scene.render.resolution_x = scene.render.resolution_y = size
scene.render.image_settings.color_mode = "RGBA"
scene.view_settings.view_transform = "Standard"

if what == "still":
    middle.rotation_euler.z = math.radians(number)
    scene.render.filepath = os.path.abspath(target)
    bpy.ops.render.render(write_still=True)
else:
    os.makedirs(target, exist_ok=True)
    for i in range(number):
        # It starts looking to the right, like the logo.
        middle.rotation_euler.z = -2 * math.pi * i / number
        scene.render.filepath = os.path.abspath(f"{target}/{i:03}.png")
        bpy.ops.render.render(write_still=True)
print("feathers on the body:", count)
