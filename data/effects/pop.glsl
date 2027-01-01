// time: open=300 close=190
// Jumps out, goes slightly too far and settles.
vec4 effect(vec2 at, vec2 size, float t) {
    float big = OPENING > 0.5 ? mix(0.72, 1.0, bounce(t)) : mix(0.6, 1.0, ease(t));
    float wide = OPENING > 0.5 ? 1.0 + 0.05 * sin(t * 6.28) * (1.0 - t) : 1.0;
    vec2 from = (at - 0.5) / vec2(big * wide, big / wide) + 0.5;
    return pixel(from) * smoothstep(0.0, 0.45, t);
}
