// time: open=460 close=400
// Small squares that turn over one by one.
vec4 effect(vec2 at, vec2 size, float t) {
    float side = max(34.0, size.x / 16.0);
    vec2 cell = floor(at * size / side);
    vec2 middle = (cell + 0.5) * side / size;
    float wait = (middle.x + middle.y) * 0.28 + dice(cell) * 0.22;
    float own = clamp((t - wait * 0.72) / 0.42, 0.0, 1.0);
    float open = ease(own);
    vec2 from = middle + (at - middle) / vec2(max(open, 0.001), 1.0);
    vec2 local = abs((from - middle) * size / side);
    vec4 color = pixel(from) * step(max(local.x, local.y), 0.5) * step(0.001, open);
    color.rgb = mix(mix(color.rgb, WAX * color.a, 0.55), color.rgb, smoothstep(0.2, 0.9, own));
    return color;
}
