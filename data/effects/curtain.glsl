// time: open=360 close=300
// Two halves that slide open like a curtain, with folds in it.
vec4 effect(vec2 at, vec2 size, float t) {
    float wide = max(OPENING > 0.5 ? bounce(t) : ease(t), 0.001);
    float x = (at.x - 0.5) / wide + 0.5;
    vec4 color = pixel(vec2(x, at.y));
    float fold = sin(x * 26.0) * (1.0 - t) * 0.22;
    color.rgb *= 1.0 - max(fold, 0.0) - (1.0 - t) * 0.12;
    return color * smoothstep(0.0, 0.18, t);
}
