//! what the loose wheel leaves on the grass: its print, its rut, the fire in it, his sweat

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const wheel_rim = @import("rim.zig");
const flecks = @import("flecks.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// px of the rut a tongue of fire stands on; frames it burns, the rut stays
pub const step = 5;
const burns_for = 64;
const rut_lives = 60;
const print_lives = 46;

/// a px of the way: how many px along it, frames since the wheel was there
pub const Spot = struct { at: [2]f64, far: usize, age: f64 };

/// the thrown wheel's print, still bright where it is young; `upright`: it ran down or up
pub fn print(on: anytype, spot: Spot, upright: bool) void {
    const age = spot.age;
    if (age < 0 or age > print_lives * (0.7 + 0.3 * noise(spot.far, 4))) return;
    const pen = cyborg_ink.in_light(on, &.{ .sand, .orange });
    const column = spot.far;
    const x, const y = spot.at;
    const aside: [2]f64 = if (upright) .{ 1, 0 } else .{ 0, 1 };
    const cooled: Color = if (age < 7) .orange else .wine;
    const tone: Color = if (age < 3) .sand else cooled;
    if (column % 4 != 3) pen.put(x, y, tone);
    if (column % 4 < 2) pen.put(x + aside[0], y + aside[1], if (age < 5) .rust else .ink);
    if (column % 4 == 2 and age < print_lives * 0.6) {
        pen.put(x - aside[0], y - aside[1], if (age < 4) .orange else .wine);
    }
}

/// the driven wheel's: two dotted lines the teeth press, glowing at first
pub fn rut(on: anytype, spot: Spot, heat: f64, level: usize) void {
    if (spot.age > rut_lives * (0.6 + 0.4 * noise(spot.far, 4)) or spot.far % 4 == 3) return;
    const accent = wheel_rim.accents[level];
    const cooled: Color = if (spot.far % 4 == 0) .ink else .wine;
    const glows = heat >= 1 and spot.age < 9;
    const tone = if (glows) accent[if (spot.age < 4) 1 else 2] else cooled;
    const steel = cyborg_ink.in_light(on, &.{});
    if (glows) on.put(spot.at[0], spot.at[1], tone) else steel.put(spot.at[0], spot.at[1], tone);
    if (spot.far % 4 == 1) steel.put(spot.at[0] + 1, spot.at[1] + 1, .ink);
}

/// a tongue of fire in the rut, `at` its foot; `taken`: frames since the wheel took it in on its
/// way home, minus until then; `floor`: the grass that cuts off its smoke
pub const Tongue = struct { at: [2]f64, age: f64, taken: ?f64, k: usize, lean: f64, floor: f64 };

/// `held` lower, a share: he stands in it
pub fn lick(pen: anytype, tongue: Tongue, level: usize, t: usize, held: f64) void {
    const accent = wheel_rim.accents[level];
    const k = tongue.k;
    const x, const y = tongue.at;
    var lean = tongue.lean;
    var flare: f64 = 1;
    if (tongue.taken) |after| {
        if (after >= 0) {
            if (after >= 16 or k % 2 != 0) return;
            return cyborg_ink.puff(pen, x, y - 2, 2, @intFromFloat(after), 13, k, tongue.floor);
        }
        if (after > -5) {
            lean = 0.7;
            flare = 1.8 + 0.16 * after;
        }
    }
    const lives = burns_for * (0.75 + 0.35 * noise(k, 21));
    if (tongue.age > lives) return;
    const rise = @min(1, (tongue.age + 1) / 4);
    const flicker = 0.7 + 0.5 * noise(k + t / 2 * 7, 9);
    // every other one is a small one
    const own: f64 = if (k % 2 == 0) 1 + 0.4 * noise(k, 31) else 0.4;
    const left = 1 - tongue.age / lives;
    const high = @round((2 + 7 * left) * rise * flicker * own * flare * held);
    for (0..step) |i| {
        const charred = noise(k * 5 + i, 3) < 0.3;
        pen.put(x + float(i) - 2, y + 1, if (charred) .ink else accent[3]);
    }
    var up: f64 = 0;
    while (up <= high) : (up += 1) {
        const u = up / @max(1, high);
        const sway = trig.sin(up * 0.7 + float(t) * 0.5 + x) * u + lean * up;
        const half: f64 = if (u < 0.7 and high > 2) 1 else 0;
        const cool = u + 0.5 * (1 - left);
        pen.put(x + sway - half, y - up, accent[if (cool < 0.7) 2 else 3]);
        pen.put(x + sway + half, y - up, accent[if (cool < 0.7) 2 else 3]);
        const core: Color = if (level == 1) .sand else .snow;
        const bright = if (cool < 0.45) core else accent[1];
        pen.put(x + sway, y - up, if (cool < 0.85) bright else accent[2]);
    }
    if (level == 2 and (k + t / 2) % 13 == 0 and left > 0.4) {
        flecks.bolt(pen, .{ x, y - 3 }, .{ x + 11, y - 4 }, t / 2 + k, 1, tongue.floor - 1);
    }
}

/// sweat off his brow, a round drop
pub fn drop(pen: anytype, x: f64, y: f64) void {
    const edge = [_][2]f64{
        .{ 0, -1 }, .{ -1, 0 }, .{ -1, 1 }, .{ 2, 0 }, .{ 2, 1 }, .{ 0, 2 }, .{ 1, 2 },
    };
    for (edge) |p| pen.put(x + p[0], y + p[1], .navy);
    pen.put(x, y, .snow);
    pen.put(x + 1, y, .sky);
    pen.put(x, y + 1, .sky);
    pen.put(x + 1, y + 1, .sky);
}
