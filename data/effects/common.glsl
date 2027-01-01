// Small helpers that every effect can use. niri gets this text in front of
// the effect, and so do the previews in Settings.
//
// An effect is one function:  vec4 effect(vec2 at, vec2 size, float t)
//   at    where we are in the window. 0,0 is the top left, 1,1 the bottom right
//   size  the window's size in pixels
//   t     0 is gone, 1 is completely there
// OPENING is 1.0 while a window opens and 0.0 while it closes.
// WAX and GLOW are your two accent colours. SEED is a random number.

// The window's own picture at this spot.
vec4 pixel(vec2 at) {
    vec2 spot = to_picture(at);
    if (spot.x < 0.0 || spot.y < 0.0 || spot.x > 1.0 || spot.y > 1.0)
        return vec4(0.0);
    return picture(spot);
}
// A random-looking number from 0 to 1. The same place gives the same number.
float dice(vec2 at) {
    return fract(sin(dot(at, vec2(12.99, 78.23)) + SEED * 7.0) * 43758.55);
}
// Like dice, but it changes smoothly. Good for clouds and flames.
float cloud(vec2 at) {
    vec2 cell = floor(at);
    vec2 f = fract(at);
    f = f * f * (3.0 - 2.0 * f);
    float top = mix(dice(cell), dice(cell + vec2(1.0, 0.0)), f.x);
    float bottom = mix(dice(cell + vec2(0.0, 1.0)), dice(cell + vec2(1.0, 1.0)), f.x);
    return mix(top, bottom, f.y);
}
// Starts fast and ends slowly.
float ease(float t) {
    float left = 1.0 - t;
    return 1.0 - left * left * left;
}
// Goes a bit too far and comes back.
float bounce(float t) {
    float left = t - 1.0;
    return 1.0 + 2.6 * left * left * left + 1.6 * left * left;
}
// 1 inside the window, 0 outside.
float inside(vec2 at) {
    return step(0.0, at.x) * step(at.x, 1.0) * step(0.0, at.y) * step(at.y, 1.0);
}
vec2 turn(vec2 at, float angle) {
    return vec2(at.x * cos(angle) - at.y * sin(angle), at.x * sin(angle) + at.y * cos(angle));
}
