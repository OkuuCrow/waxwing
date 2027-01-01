#version 440
// Things that fall or glow in front of the wallpaper.
// kind: 1 snow, 2 rain, 3 leaves, 4 petals, 5 fireflies, 6 stars, 7 fireworks,
// 8 lanterns, 9 bubbles
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float time;      // in seconds
    float kind;
    float amount;    // 0 to 1
    vec4 waxColour;
    vec4 glowColour;
    vec2 size;
};

float dice(vec2 at) {
    vec3 p = fract(vec3(at.xyx) * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x + p.y) * p.z);
}
vec2 dice2(vec2 at) {
    return vec2(dice(at), dice(at + 57.3));
}
vec2 turn(vec2 at, float angle) {
    return vec2(at.x * cos(angle) - at.y * sin(angle), at.x * sin(angle) + at.y * cos(angle));
}
// A pointed oval, like a leaf. Under 0 is inside.
float leaf(vec2 p, float r) {
    p = abs(p);
    return length(p + vec2(r * 0.75, 0.0)) - r * 1.25;
}

vec4 snow(vec2 px) {
    float white = 0.0;
    // Far layers are small and slow, near ones big and fast.
    for (int i = 0; i < 4; i++) {
        float near = float(i) / 3.0;
        float cell = mix(70.0, 210.0, near);
        vec2 p = px + vec2(sin(time * 0.25 + float(i)) * 26.0 * (1.0 + near), -time * mix(16.0, 58.0, near));
        vec2 id = floor(p / cell);
        vec2 r = dice2(id + float(i) * 19.0);
        if (r.x > amount * 0.9 + 0.1)
            continue;
        vec2 middle = vec2(0.25 + 0.5 * r.y + 0.14 * sin(time * (0.5 + r.x) + r.y * 6.0), 0.25 + 0.5 * dice(id + 7.7));
        float far = length((fract(p / cell) - middle) * cell);
        float big = mix(1.3, 4.6, near) * (0.7 + r.y * 0.6);
        white += (1.0 - smoothstep(big * 0.35, big, far)) * mix(0.55, 0.85, 1.0 - near);
    }
    return vec4(min(white, 1.0));
}
vec4 rain(vec2 px) {
    float light = 0.0;
    for (int i = 0; i < 3; i++) {
        float near = float(i) / 2.0;
        vec2 cell = vec2(mix(26.0, 64.0, near), mix(190.0, 420.0, near));
        vec2 p = vec2(px.x + px.y * 0.12, px.y - time * mix(620.0, 1300.0, near));
        float column = floor(p.x / cell.x);
        p.y += dice(vec2(column, float(i))) * 900.0;
        vec2 id = vec2(column, floor(p.y / cell.y));
        if (dice(id + float(i) * 11.0) > amount * 0.8 + 0.05)
            continue;
        vec2 f = fract(p / cell);
        float line = 1.0 - smoothstep(0.0, 1.1, abs(f.x - 0.5) * cell.x);
        light += line * smoothstep(0.25, 0.9, f.y) * (1.0 - smoothstep(0.9, 0.92, f.y)) * mix(0.16, 0.34, near);
    }
    return vec4(0.82, 0.9, 1.0, 1.0) * light;
}
vec4 falling(vec2 px, bool petals) {
    vec4 color = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        float near = float(i) / 2.0;
        float cell = mix(190.0, 330.0, near);
        vec2 p = px + vec2(-time * mix(14.0, 34.0, near), -time * mix(24.0, 60.0, near));
        vec2 id = floor(p / cell);
        vec2 r = dice2(id + float(i) * 31.0);
        if (r.x > amount * 0.9 + 0.05)
            continue;
        float swing = sin(time * (0.8 + r.y) + r.x * 20.0);
        vec2 middle = vec2(0.3 + 0.4 * r.y + swing * 0.1, 0.3 + 0.4 * dice(id + 3.1));
        vec2 local = (fract(p / cell) - middle) * cell;
        local = turn(local, swing * 1.1 + r.x * 6.28 + time * 0.3);
        // It turns over while it falls, so it gets thin and wide again.
        local.y /= 0.35 + 0.65 * abs(cos(time * (0.7 + r.y * 0.9) + r.x * 9.0));
        float big = mix(5.0, 11.0, near) * (petals ? 0.75 : 1.0) * (0.8 + r.y * 0.4);
        float shape = 1.0 - smoothstep(-0.8, 0.8, leaf(local, big));
        vec3 hue = petals ? mix(vec3(1.0, 0.9, 0.93), vec3(0.98, 0.72, 0.8), r.y)
                          : mix(mix(waxColour.rgb, glowColour.rgb, r.y), vec3(0.55, 0.32, 0.16), dice(id + 9.0) * 0.55);
        // The line down the middle of a leaf.
        if (!petals)
            hue *= 1.0 - 0.3 * (1.0 - smoothstep(0.4, 1.0, abs(local.y)));
        float here = shape * mix(0.6, 0.95, near);
        color = color * (1.0 - here) + vec4(hue, 1.0) * here;
    }
    return color;
}
vec4 fireflies(vec2 px) {
    vec4 color = vec4(0.0);
    float cell = 230.0;
    // A firefly can fly out of its square, so look at the ones around it too.
    vec2 home = floor(px / cell);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            vec2 id = home + vec2(float(x), float(y));
            vec2 r = dice2(id);
            if (r.x > amount * 0.6 + 0.08)
                continue;
            vec2 path = vec2(sin(time * (0.21 + r.y * 0.2) + r.x * 40.0), cos(time * (0.17 + r.x * 0.2) + r.y * 40.0));
            vec2 spot = (id + 0.5 + path * 0.42) * cell;
            float far = length(px - spot);
            float lit = smoothstep(0.1, 0.9, 0.5 + 0.5 * sin(time * (0.7 + r.y) + r.x * 30.0));
            float glow = exp(-far / 13.0) * 0.5 + (1.0 - smoothstep(1.0, 2.6, far));
            color += vec4(mix(glowColour.rgb, vec3(1.0, 0.95, 0.6), 0.5), 0.6) * glow * lit;
        }
    }
    return color;
}
vec4 stars(vec2 px) {
    float light = 0.0;
    for (int i = 0; i < 2; i++) {
        float cell = i == 0 ? 58.0 : 120.0;
        vec2 id = floor(px / cell);
        vec2 r = dice2(id + float(i) * 13.0);
        if (r.x > amount * 0.8 + 0.1)
            continue;
        float far = length((fract(px / cell) - 0.2 - 0.6 * vec2(r.y, dice(id + 5.0))) * cell);
        float blink = 0.55 + 0.45 * sin(time * (0.6 + r.y * 1.6) + r.x * 40.0);
        light += (1.0 - smoothstep(0.3, i == 0 ? 1.2 : 2.0, far)) * blink;
    }
    // Fewer stars near the ground.
    light *= 1.0 - smoothstep(0.35, 0.8, px.y / size.y);
    // Now and then one falls.
    float turnNumber = floor(time / 9.0);
    float since = fract(time / 9.0) * 9.0;
    if (since < 0.9) {
        vec2 r = dice2(vec2(turnNumber, 4.0));
        vec2 head = vec2(0.1 + r.x * 0.6, 0.05 + r.y * 0.25) * size + vec2(0.86, 0.5) * since * 620.0;
        vec2 back = px - head;
        float along = dot(back, vec2(-0.86, -0.5));
        float across = abs(dot(back, vec2(0.5, -0.86)));
        light += step(0.0, along) * exp(-along / 80.0) * (1.0 - smoothstep(0.4, 1.8, across)) * (1.0 - since / 0.9);
    }
    return vec4(min(light, 1.0));
}

// Colours that go around the wheel.
vec3 rainbow(float at) {
    return clamp(abs(fract(at + vec3(0.0, 0.667, 0.333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}
vec4 fireworks(vec2 px) {
    vec3 color = vec3(0.0);
    // A few places that each send one up again and again.
    int most = 1 + int(amount * 4.0);
    for (int i = 0; i < 5; i++) {
        if (i >= most)
            break;
        float every = 4.2 + float(i) * 0.9;
        float clock = time / every + float(i) * 0.37;
        float shot = floor(clock);
        float since = fract(clock) * every;
        vec2 r = dice2(vec2(shot, float(i) * 7.0));
        vec2 top = vec2(0.12 + 0.76 * r.x, 0.12 + 0.30 * r.y) * size;
        vec3 hue = mix(rainbow(dice(vec2(shot, 3.0 + float(i)))), vec3(1.0, 0.85, 0.6), 0.35);
        if (since < 1.0) {
            // Going up, with a short tail
            float up = 1.0 - (1.0 - since) * (1.0 - since);
            vec2 head = vec2(top.x, mix(size.y * 1.02, top.y, up));
            vec2 back = px - head;
            color += vec3(1.0, 0.8, 0.5) * exp(-abs(back.x) * 0.7) * step(0.0, back.y) * exp(-back.y / 46.0) * (1.1 - since) * 1.6;
            continue;
        }
        float age = since - 1.0;
        float reach = size.y * (0.12 + 0.10 * r.x) * (1.0 - exp(-age * 2.4));
        vec2 at = px - top - vec2(0.0, age * age * 16.0);
        float far = length(at);
        if (far > reach + 60.0)
            continue;
        float glow = exp(-age * 1.05);
        // Three balls of sparks inside each other, so it looks round
        for (int k = 0; k < 3; k++) {
            float rays = 34.0 - float(k) * 9.0;
            float ray = floor(atan(at.y, at.x) / 6.2831853 * rays + 0.5);
            float wild = dice(vec2(ray + float(k) * 50.0, shot));
            float turned = (ray + (wild - 0.5) * 0.55) / rays * 6.2831853;
            vec2 way = vec2(cos(turned), sin(turned));
            float end = reach * (1.0 - float(k) * 0.29) * (0.74 + 0.26 * dice(vec2(ray, shot + float(k) * 9.0)));
            // Each spark is a dot at the end of its ray, with a line behind it.
            float along = dot(at, way);
            float across = length(at - way * along);
            float off = length(at - way * end);
            float spark = exp(-off / 2.0) * 2.2 + exp(-off / 8.0) * 0.55;
            float trail = smoothstep(end * 0.30, end, along) * step(along, end) * (exp(-across / 1.0) * 1.1 + exp(-across / 4.0) * 0.2);
            float blink = 0.7 + 0.3 * sin(time * 38.0 + wild * 60.0) * step(0.7, age);
            vec3 ink = k == 1 ? mix(hue, vec3(1.0, 0.9, 0.7), 0.6) : hue;
            color += ink * (spark + trail) * glow * blink;
        }
        // The flash, and the smoke it lights up
        color += vec3(1.0, 0.95, 0.85) * exp(-far / 16.0) * exp(-age * 7.0) * 1.5 + hue * pow(1.0 - far / (reach + 60.0), 2.0) * 0.3 * exp(-age * 1.8);
    }
    float light = clamp(max(color.r, max(color.g, color.b)), 0.0, 1.0);
    return vec4(min(color, vec3(1.0)), light);
}
vec4 lanterns(vec2 px) {
    vec4 color = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        float near = float(i) / 2.0;
        float cell = mix(210.0, 430.0, near);
        vec2 p = px + vec2(sin(time * 0.11 + float(i) * 2.0) * 40.0, time * mix(7.0, 19.0, near));
        vec2 id = floor(p / cell);
        vec2 r = dice2(id + float(i) * 23.0);
        if (r.x > amount * 0.55 + 0.05)
            continue;
        vec2 middle = vec2(0.3 + 0.4 * r.y + 0.05 * sin(time * 0.4 + r.x * 20.0), 0.3 + 0.4 * dice(id + 5.5));
        vec2 at = (fract(p / cell) - middle) * cell / mix(9.0, 22.0, near);
        // A paper bag: round at the top, a bit thinner at the bottom.
        float wide = 0.80 - 0.16 * smoothstep(-0.4, 1.0, at.y);
        float bag = max(abs(at.x) - wide, abs(at.y) - 1.0);
        bag = max(bag, length(at * vec2(0.9, 0.8) - vec2(0.0, 0.15)) - 1.0);
        float inside = 1.0 - smoothstep(-0.06, 0.06, bag);
        float flicker = 0.88 + 0.12 * sin(time * (3.0 + r.y * 2.0) + r.x * 30.0);
        vec3 paper = mix(vec3(1.0, 0.86, 0.5), waxColour.rgb, smoothstep(0.9, -1.1, at.y) * 0.75) * flicker;
        float glow = exp(-length(at) * 0.95) * 0.42 * flicker;
        float here = inside * mix(0.7, 0.95, near);
        color = color * (1.0 - here) + vec4(paper, 1.0) * here;
        color += vec4(glowColour.rgb, 0.5) * glow * (1.0 - inside);
    }
    return min(color, vec4(1.0));
}
vec4 bubbles(vec2 px) {
    vec4 color = vec4(0.0);
    for (int i = 0; i < 3; i++) {
        float near = float(i) / 2.0;
        float cell = mix(130.0, 300.0, near);
        vec2 p = px + vec2(sin(time * 0.3 + float(i)) * 18.0, time * mix(16.0, 42.0, near));
        vec2 id = floor(p / cell);
        vec2 r = dice2(id + float(i) * 41.0);
        if (r.x > amount * 0.7 + 0.08)
            continue;
        float big = mix(9.0, 34.0, near) * (0.6 + 0.6 * r.y);
        vec2 middle = vec2(0.3 + 0.4 * r.y + 0.07 * sin(time * (0.7 + r.x) + r.y * 20.0), 0.3 + 0.4 * dice(id + 2.2));
        vec2 at = (fract(p / cell) - middle) * cell / big;
        float far = length(at);
        if (far > 1.1)
            continue;
        // Thin and clear in the middle, with soap colours at the edge.
        float rim = smoothstep(0.55, 0.96, far) * (1.0 - smoothstep(0.96, 1.03, far));
        vec3 soap = mix(vec3(1.0), rainbow(atan(at.y, at.x) / 6.28 + far * 0.6 + time * 0.05 + r.x), 0.45);
        float shine = 1.0 - smoothstep(0.08, 0.2, length(at - vec2(-0.42, -0.45)));
        shine += (1.0 - smoothstep(0.03, 0.1, length(at - vec2(0.45, 0.5)))) * 0.6;
        float here = clamp(rim * 0.55 + shine * 0.9 + 0.05 * (1.0 - smoothstep(0.98, 1.02, far)), 0.0, 1.0);
        color = color * (1.0 - here) + vec4(soap, 1.0) * here;
    }
    return color;
}

void main() {
    vec2 px = qt_TexCoord0 * size;
    vec4 color;
    if (kind < 1.5) color = snow(px);
    else if (kind < 2.5) color = rain(px);
    else if (kind < 3.5) color = falling(px, false);
    else if (kind < 4.5) color = falling(px, true);
    else if (kind < 5.5) color = fireflies(px);
    else if (kind < 6.5) color = stars(px);
    else if (kind < 7.5) color = fireworks(px);
    else if (kind < 8.5) color = lanterns(px);
    else color = bubbles(px);
    fragColor = color * qt_Opacity;
}
