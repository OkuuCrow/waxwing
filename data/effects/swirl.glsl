// time: open=460 close=420
// Unwinds from the middle.
vec4 effect(vec2 at, vec2 size, float t) {
    float grown = ease(t);
    float left = 1.0 - grown;
    vec2 p = (at - 0.5) * size / max(mix(0.25, 1.0, grown), 0.001);
    float far = length(p) / (length(size) * 0.5);
    p = turn(p, left * 3.6 * (1.2 - min(far, 1.2)));
    return pixel(p / size + 0.5) * smoothstep(0.0, 0.4, t);
}
