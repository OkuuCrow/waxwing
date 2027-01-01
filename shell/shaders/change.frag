#version 440
// Changes one wallpaper into another. "t" goes from 0 to 1.
// kind: 0 fade, 1 wax, 2 circle, 3 wave, 4 wipe, 5 blinds, 6 tiles
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;
    float kind;
    float seed;
    vec4 waxColour;
    vec2 size;
    vec2 start;     // where the circle begins, 0 to 1
};
layout(binding = 1) uniform sampler2D before;
layout(binding = 2) uniform sampler2D after;

float dice(vec2 at) {
    return fract(sin(dot(at, vec2(12.99, 78.23)) + seed * 7.0) * 43758.55);
}
float smooth_dice(float x, float row) {
    float f = fract(x);
    return mix(dice(vec2(floor(x), row)), dice(vec2(floor(x) + 1.0, row)), f * f * (3.0 - 2.0 * f));
}

void main() {
    vec2 at = qt_TexCoord0;
    vec2 px = at * size;
    vec4 old = texture(before, at);
    vec4 new = texture(after, at);
    // How far this spot is behind the moving edge, in pixels. Above 0 shows
    // the new picture.
    float behind;
    float edge = 2.0;       // how soft the edge is
    float shine = 0.0;      // how much of our colour is on it

    if (kind < 0.5) {
        fragColor = mix(old, new, t) * qt_Opacity;
        return;
    } else if (kind < 1.5) {
        float wide = 74.0;
        float f = fract(px.x / wide) * 2.0 - 1.0;
        float drop = dice(vec2(floor(px.x / wide), 1.0)) * sqrt(max(1.0 - f * f, 0.0));
        float lengths = smooth_dice(px.x / 260.0, 2.0) * 0.5 + drop * 0.5;
        behind = (t * 1.45 - 0.05 - (1.0 - lengths) * 0.38) * size.y - px.y;
        // The new picture is a bit bent behind the edge, like thick glass.
        float bent = exp(-max(behind, 0.0) / 50.0);
        new = texture(after, at - vec2(0.0, bent * 0.03));
        shine = exp(-max(behind, 0.0) / 14.0) * 0.9;
    } else if (kind < 2.5) {
        vec2 from = (at - start) * size;
        float far = length(max(start, 1.0 - start) * size);
        behind = t * (far + 60.0) - length(from);
        shine = exp(-max(behind, 0.0) / 10.0) * 0.6;
    } else if (kind < 3.5) {
        float curve = sin(at.y * 9.0 + seed * 6.0 + t * 4.0) * 46.0 + sin(at.y * 23.0 - t * 6.0) * 14.0;
        behind = t * (size.x + 160.0) - 80.0 - px.x + curve;
        shine = exp(-max(behind, 0.0) / 22.0) * 0.5;
    } else if (kind < 4.5) {
        behind = t * (size.x + size.y * 0.4) - px.x - px.y * 0.4;
        edge = 40.0;
    } else if (kind < 5.5) {
        float tall = size.y / 12.0;
        float own = clamp(t * 1.9 - floor(px.y / tall) / 12.0 * 0.9, 0.0, 1.0);
        behind = own * tall * 1.02 - fract(px.y / tall) * tall;
    } else {
        float side = size.x / 18.0;
        vec2 cell = floor(px / side);
        float wait = (cell.x / 18.0 + cell.y * side / size.y) * 0.32 + dice(cell) * 0.3;
        float own = clamp((t - wait) / 0.38, 0.0, 1.0);
        vec2 local = abs(fract(px / side) - 0.5) * side;
        behind = own * side * 0.52 - max(local.x, local.y);
    }
    float show = smoothstep(0.0, edge, behind);
    vec4 color = mix(old, new, show);
    color.rgb = mix(color.rgb, waxColour.rgb, shine * show * (1.0 - t));
    fragColor = color * qt_Opacity;
}
