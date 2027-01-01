// time: open=170 close=130
// The plain one: it grows a little and fades in.
vec4 effect(vec2 at, vec2 size, float t) {
    float big = mix(0.86, 1.0, ease(t));
    return pixel((at - 0.5) / big + 0.5) * ease(t);
}
