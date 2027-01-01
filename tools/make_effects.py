#!/usr/bin/env python3
"""Turns our shaders into files that Qt can load.

  data/effects/*.glsl    the window effects. niri uses the text itself, and
                         this makes the small previews in Settings from it
  shell/shaders/*.frag   the wallpaper changes and the weather

You only need this if you change one of them. It needs "qsb", which is in
qt6-shader-baker on Debian and qt6-shadertools on most others.
"""
import os, shutil, subprocess, sys, tempfile

here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
places = ["/usr/lib/qt6/bin/qsb", "/usr/lib64/qt6/bin/qsb", "/usr/lib/qt6/libexec/qsb"]
qsb = os.environ.get("QSB") or shutil.which("qsb") or shutil.which("qsb6") or next((p for p in places if os.path.exists(p)), None)
if not qsb:
    sys.exit("Can't find qsb. Install Qt's shader tools first.")

# The same words the effects use, but for Qt.
TOP = """#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float seed;
    float opening;
    vec4 waxColour;
    vec4 glowColour;
    vec2 size;
    float edge;
};
layout(binding = 1) uniform sampler2D source;
#define SEED seed
#define OPENING opening
#define WAX waxColour.rgb
#define GLOW glowColour.rgb
vec2 to_picture(vec2 at) { return at; }
vec4 picture(vec2 spot) { return texture(source, spot); }
"""
# The preview is bigger than the window in it, so effects can go outside.
BOTTOM = """
void main() {
    vec2 at = qt_TexCoord0 * (1.0 + 2.0 * edge) - edge;
    fragColor = effect(at, size, t) * qt_Opacity;
}
"""

def bake(code, out):
    with tempfile.NamedTemporaryFile("w", suffix=".frag", delete=False) as f:
        f.write(code)
    # OpenGL ES 2, desktop OpenGL, and Vulkan. That covers every machine.
    subprocess.run([qsb, "--glsl", "100 es,120,150", "-o", out, f.name], check=True)
    os.unlink(f.name)

out = os.path.join(here, "assets/shaders")
shutil.rmtree(out, ignore_errors=True)
os.makedirs(out)
folder = os.path.join(here, "data/effects")
common = open(os.path.join(folder, "common.glsl")).read()
names = sorted(n[:-5] for n in os.listdir(folder) if n.endswith(".glsl") and n != "common.glsl")
for name in names:
    bake(TOP + common + open(os.path.join(folder, name + ".glsl")).read() + BOTTOM, f"{out}/window-{name}.qsb")
folder = os.path.join(here, "shell/shaders")
others = sorted(n[:-5] for n in os.listdir(folder) if n.endswith(".frag")) if os.path.isdir(folder) else []
for name in others:
    bake(open(os.path.join(folder, name + ".frag")).read(), f"{out}/{name}.qsb")
print(len(names), "window effects and", len(others), "other shaders in assets/shaders")
