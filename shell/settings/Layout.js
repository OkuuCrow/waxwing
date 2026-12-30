// The maths for moving monitors around: how big they are, and where one can
// go so that it touches another without covering it.
.pragma library

// Turns niri's word for a rotation into the one its settings file uses.
// "Flipped90" -> "flipped-90", "Normal" -> "normal"
function turnName(transform) {
    return (transform ?? "Normal").toLowerCase().replace(/^_/, "").replace(/^flipped(\d+)$/, "flipped-$1");
}

// How much of the desktop a monitor covers. Turned on its side it swaps.
function size(monitor) {
    const parts = monitor.mode.split("@")[0].split("x").map(Number);
    let width = Math.round(parts[0] / monitor.scale);
    let height = Math.round(parts[1] / monitor.scale);
    if (monitor.transform.endsWith("90") || monitor.transform.endsWith("270"))
        [width, height] = [height, width];
    return { width: width, height: height };
}

function box(monitor) {
    const s = size(monitor);
    return { x: monitor.x, y: monitor.y, width: s.width, height: s.height };
}

function covers(a, b) {
    return a.x < b.x + b.width && b.x < a.x + a.width && a.y < b.y + b.height && b.y < a.y + a.height;
}

// Every good place for "moving" next to the others. Each place touches a
// side of another monitor. Along that side it lines up with an edge if
// it's close to one.
function places(moving, others) {
    const found = [];
    const near = 0.12;
    // Slide "at" so the monitors still touch, then line up the edges.
    function along(at, length, start, otherLength) {
        const least = start - length + Math.min(length, otherLength) * 0.2;
        const most = start + otherLength - Math.min(length, otherLength) * 0.2;
        at = Math.max(least, Math.min(most, at));
        for (const edge of [start, start + otherLength - length, start + (otherLength - length) / 2]) {
            if (Math.abs(at - edge) < Math.max(length, otherLength) * near)
                return Math.round(edge);
        }
        return Math.round(at);
    }
    for (const other of others) {
        const y = along(moving.y, moving.height, other.y, other.height);
        const x = along(moving.x, moving.width, other.x, other.width);
        found.push({ x: other.x - moving.width, y: y });
        found.push({ x: other.x + other.width, y: y });
        found.push({ x: x, y: other.y - moving.height });
        found.push({ x: x, y: other.y + other.height });
    }
    return found.filter(place => {
        const spot = { x: place.x, y: place.y, width: moving.width, height: moving.height };
        return !others.some(other => covers(spot, other));
    });
}

// The closest good place to where it is now.
function settle(moving, others) {
    if (others.length === 0)
        return { x: 0, y: 0 };
    const gap = place => Math.hypot(place.x - moving.x, place.y - moving.y);
    const sorted = places(moving, others).sort((a, b) => gap(a) - gap(b));
    return sorted[0] ?? { x: moving.x, y: moving.y };
}

// The next good place in a direction, for the arrow keys. These always line
// up with the monitor they touch.
function step(moving, others, right, down) {
    const neat = [];
    for (const other of others)
        neat.push(...places({ x: other.x, y: other.y, width: moving.width, height: moving.height }, others));
    const ahead = place => (place.x - moving.x) * right + (place.y - moving.y) * down;
    const aside = place => Math.abs((place.x - moving.x) * down) + Math.abs((place.y - moving.y) * right);
    const sorted = neat.filter(place => ahead(place) > 0).sort((a, b) => ahead(a) + aside(a) * 2 - ahead(b) - aside(b) * 2);
    return sorted[0] ?? null;
}

// Puts every monitor back in touch with the others after one changed size
// or moved, starting from "first". The top left corner becomes 0, 0.
function tidy(monitors, first) {
    const list = monitors.map(monitor => Object.assign({}, monitor));
    const on = list.filter(monitor => !monitor.off);
    if (on.length === 0)
        return list;
    on.sort((a, b) => (b.name === first) - (a.name === first) || a.x - b.x || a.y - b.y);
    const done = [on[0]];
    for (const monitor of on.slice(1)) {
        const place = settle(box(monitor), done.map(box));
        monitor.x = place.x;
        monitor.y = place.y;
        done.push(monitor);
    }
    const left = Math.min(...on.map(monitor => monitor.x));
    const top = Math.min(...on.map(monitor => monitor.y));
    for (const monitor of on) {
        monitor.x = Math.round(monitor.x - left);
        monitor.y = Math.round(monitor.y - top);
    }
    return list;
}
