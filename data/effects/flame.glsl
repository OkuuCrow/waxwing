// time: open=520 close=560
// A burning edge with your wallpaper's colours.
vec4 effect(vec2 at, vec2 size, float t) {
    vec2 grid = at * size / vec2(38.0, 74.0);
    float fuel = cloud(grid) * 0.6 + cloud(grid * 2.7 + 4.0) * 0.3 + cloud(grid * 6.0) * 0.1;
    // It burns from the bottom up.
    fuel = fuel * 0.34 + at.y * 0.66;
    float heat = (OPENING > 0.5 ? ease(t) : t) * 1.24 - 0.12 - fuel;
    vec4 color = pixel(at) * smoothstep(0.0, 0.015, heat);
    float hot = (1.0 - smoothstep(0.0, 0.028, heat)) * color.a;
    float glow = (1.0 - smoothstep(0.015, 0.085, heat)) * color.a;
    color.rgb = mix(color.rgb, WAX * color.a, glow * 0.85);
    color.rgb = mix(color.rgb, GLOW * color.a, hot);
    return color;
}
