// time: open=560 close=620
// Runs down like wax when it opens, and melts away when it closes.
float drop_length(float x) {
    // Round drops of different lengths, side by side.
    float wide = 46.0;
    float cell = floor(x / wide);
    float f = fract(x / wide) * 2.0 - 1.0;
    float here = dice(vec2(cell, 3.0));
    float round_end = sqrt(max(1.0 - f * f, 0.0));
    float slow = cloud(vec2(x * 0.007, 9.0));
    return slow * 0.55 + here * round_end * 0.45;
}
vec4 effect(vec2 at, vec2 size, float t) {
    float lengths = drop_length(at.x * size.x);
    if (OPENING > 0.5) {
        // The edge of the wax. Some drops are ahead of the others.
        float edge = ease(t) * 1.5 - 0.34 * (1.0 - t) * (1.0 - lengths) - 0.08;
        float ahead = (edge - at.y) * size.y;
        vec4 color = pixel(at) * step(0.0, ahead);
        // Wet wax right behind the edge.
        float wet = (1.0 - smoothstep(0.0, 26.0, ahead)) * step(0.0, ahead) * color.a;
        color.rgb = mix(color.rgb, WAX * color.a, wet * (1.0 - t * 0.6));
        return color;
    }
    float gone = 1.0 - t;
    // Every column slides down at its own speed.
    float slid = gone * gone * (0.55 + lengths * 0.75) * 1.25;
    vec4 color = pixel(vec2(at.x, at.y - slid));
    float depth = (at.y - slid) * size.y;
    float skin = (1.0 - smoothstep(0.0, 22.0, depth)) * smoothstep(0.0, 0.12, gone) * color.a;
    color.rgb = mix(color.rgb, WAX * color.a, skin);
    return color * inside(vec2(at.x, min(at.y, 1.0))) * (1.0 - smoothstep(0.75, 1.0, gone));
}
