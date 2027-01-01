// time: open=520 close=460
// Sinks into place while it rocks from side to side, and floats off again.
vec4 effect(vec2 at, vec2 size, float t) {
    float left = 1.0 - ease(t);
    float side = SEED < 0.5 ? -1.0 : 1.0;
    vec2 p = (at - vec2(0.5, 0.0)) * size;
    p.y += left * min(size.y * 0.35, 190.0);
    p.x -= side * sin(left * 5.5) * 46.0 * left;
    p = turn(p, side * sin(left * 5.5 + 0.6) * 0.13 * left);
    return pixel(p / size + vec2(0.5, 0.0)) * smoothstep(0.0, 0.5, t);
}
