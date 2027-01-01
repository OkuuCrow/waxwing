// time: open=480 close=380
// Spreads out from the middle like a drop in water.
vec4 effect(vec2 at, vec2 size, float t) {
    vec2 p = (at - 0.5) * size;
    float far = length(p);
    float all = length(size) * 0.5;
    float front = ease(t) * (all + 90.0);
    float wave = sin((far - front) / 17.0) * exp(-abs(far - front) / 60.0) * (1.0 - t);
    vec2 from = at - (far > 0.0 ? p / far : vec2(0.0)) * wave * 22.0 / size;
    vec4 color = pixel(from) * (1.0 - smoothstep(front - 6.0, front, far));
    color.rgb += WAX * max(wave, 0.0) * 0.35 * color.a;
    return color;
}
