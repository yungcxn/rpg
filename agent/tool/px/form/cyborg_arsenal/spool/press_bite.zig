//! the driven wheel's blow, the saber's press: for a frame foe and spikes stand in two hard tones

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const wheel_flecks = @import("wheel_flecks.zig");

const float = kit.float;

pub const Bite = struct {
    at: usize,
    foe: usize,
    // the count in its row: each one a little bigger
    nth: usize = 0,
    // the one that lets go
    last: bool = false,
    // the way the wheel runs
    lean: f64 = 1,
    high: f64 = 0,
    // the grass under it
    floor: f64 = kit.ground,
};

/// a bite as its foe shows it now
pub const Stamped = struct { bite: Bite, age: usize, level: usize, heavy: bool = false };

const lives = 7;

pub fn on(bites: []const Bite, foe: usize, t: usize, level: usize) ?Stamped {
    var found: ?Stamped = null;
    for (bites) |bite| {
        const age = kit.since(t, bite.at) orelse continue;
        if (bite.foe == foe and age < lives) found = .{ .bite = bite, .age = age, .level = level };
    }
    return found;
}

const Spikes = struct {
    n: usize,
    long: f64,
    // the longest two lie along this
    aim: f64,
    wide: f64,
    short: f64,
    seed: usize,
    // hollow up to here, a share of each spike
    from: f64 = 0,
};

fn spikes(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color) void {
    const reach = s.long + 2;
    var y = @floor(at[1] - reach);
    while (y <= @min(kit.ground + 2, at[1] + reach)) : (y += 1) {
        var x = @floor(at[0] - reach);
        while (x <= at[0] + reach) : (x += 1) {
            if (inside(.{ x - at[0], y - at[1] }, s)) c.put(x, y, color);
        }
    }
}

fn inside(p: [2]f64, s: Spikes) bool {
    if (s.from == 0 and std.math.hypot(p[0], p[1]) < s.wide * 1.3) return true;
    for (0..s.n) |k| {
        const main = k == 0 or k == s.n / 2;
        const wander = if (main) 0 else (kit.noise(k * 5 + s.seed, 3) - 0.5) * 130 / float(s.n);
        const unit = kit.polar(.{ 0, 0 }, s.aim + float(k) * 360 / float(s.n) + wander, 1);
        const longer: f64 = if (k == 0) 1 else 0.8;
        const share = if (main) longer else s.short + 0.34 * kit.noise(k * 3 + s.seed, 8);
        const long = s.long * share;
        const along = p[0] * unit[0] + p[1] * unit[1];
        const across = @abs(p[1] * unit[0] - p[0] * unit[1]);
        if (along < long * s.from or along > long) continue;
        const rest = 1 - along / long;
        const lead = @min(1, (along - long * s.from) / 3 + 0.35);
        if (across <= s.wide * rest * (if (s.from > 0) lead else 1) + 0.25) return true;
    }
    return false;
}

fn stamp(c: Canvas, at: [2]f64, s: Spikes, color: kit.Color, edge: kit.Color) void {
    var wide = s;
    wide.wide += 1.3;
    wide.long += 2;
    spikes(c, at, wide, edge);
    spikes(c, at, s, color);
}

pub fn behind(c: Canvas, blow: Stamped, met: [2]f64) void {
    const bite = blow.bite;
    // it must stand out from behind the big one, on his side
    const at: [2]f64 = if (blow.heavy) .{ met[0] - 3 * bite.lean, met[1] - 3 } else met;
    const ramp = wheel_parts.accents[blow.level];
    const grown = float(blow.level);
    var s: Spikes = .{
        .n = if (bite.last) 8 + blow.level * 2 else 6 + blow.level,
        .long = if (bite.last) 25 + 3 * grown else @min(23, 17 + grown + float(bite.nth)),
        .aim = if (bite.lean > 0) -38 else 218,
        .wide = if (bite.last) 4.4 + grown * 0.5 else 3,
        .short = if (bite.last) 0.62 else 0.42,
        .seed = bite.at * 3,
    };
    if (blow.heavy) {
        s.long += 6;
        s.n += 2;
        s.short = 0.6;
        s.aim = if (bite.lean > 0) -112 else -68;
    }
    if (!bite.last) return switch (blow.age) {
        0 => stamp(c, at, s, .snow, .ink),
        1 => {
            s.from = 0.45;
            stamp(c, at, s, ramp[1], ramp[3]);
        },
        2 => {
            s.from = 0.72;
            s.long += 1;
            spikes(c, at, s, ramp[2]);
        },
        else => {},
    };
    switch (blow.age) {
        0 => stamp(c, at, s, .snow, .ink),
        1 => stamp(c, at, s, .ink, ramp[1]),
        2 => {
            s.from = 0.16;
            stamp(c, at, s, ramp[1], ramp[3]);
            s.wide *= 0.45;
            spikes(c, at, s, .snow);
        },
        else => {
            const open = float(blow.age - 2);
            s.from = 0.3 + 0.15 * open;
            s.long += open * 1.5;
            s.wide *= 1 - 0.17 * open;
            stamp(c, at, s, ramp[if (blow.age < 5) 1 else 2], ramp[3]);
        },
    }
}

/// the foe in two tones: dark in the light, a last blow turns it over once more
pub fn print(layer: Canvas, blow: Stamped) bool {
    if (blow.age > 1 or (blow.age == 1 and !blow.bite.last)) return false;
    const dark = blow.age == 0;
    for (layer.px, 0..) |index, i| {
        if (index == 0) continue;
        const line = index == @backingInt(kit.Color.ink) or index == @backingInt(kit.Color.snow);
        layer.set(i % layer.w, i / layer.w, if (line == dark) .snow else .ink);
    }
    return true;
}

/// what the teeth throw out of it, up and back over the wheel
pub fn front(c: Canvas, bite: Bite, at: [2]f64, age: usize, level: usize) void {
    if (age == 0) return;
    const plain: usize = if (bite.floor == kit.ground) 3 else 2;
    const n = if (bite.last) 5 + level else plain;
    wheel_flecks.throw(c, at, age - 1, bite.at * 7, .{
        .level = level,
        .n = n,
        .aim = if (bite.lean > 0) -115 else -65,
        .fan = 42,
        .speed = if (bite.last) 6 else 4.4,
        .floor = bite.floor,
    });
    if (level > 0) return;
    const curls: usize = if (bite.last) 5 else 2;
    wheel_parts.shavings(c, at, age - 1, bite.at * 11, curls, -bite.lean * 1.4);
}
