//! the driven wheel's blow: spikes behind the foe for a few frames, bigger ones as it lets go

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const wheel_rim = @import("rim.zig");
const flecks = @import("flecks.zig");
const sawn = @import("sawn.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// frames it shows
pub const lives = 7;

pub const Blow = struct {
    age: usize,
    level: usize,
    seed: usize,
    // the count in its row: each one a little bigger
    nth: usize = 0,
    // the one that lets go
    last: bool = false,
    // the way the wheel runs, 0 down or up the screen
    lean: f64 = 1,
    // a big one: they must stand out from behind it
    heavy: bool = false,
    // the grass under it
    floor: f64,
};

const Spikes = struct {
    n: usize,
    long: f64,
    // the longest two lie along this
    aim: f64,
    wide: f64,
    short: f64,
    seed: usize,
    floor: f64,
    // hollow up to here, a share of each spike
    from: f64 = 0,
};

fn spikes(pen: anytype, at: [2]f64, s: Spikes, color: Color) void {
    const reach = s.long + 2;
    var units: [most]Unit = undefined;
    for (units[0..s.n], 0..) |*unit, k| unit.* = unit_of(s, k);
    var y = @floor(at[1] - reach);
    while (y <= @min(s.floor + 2, at[1] + reach)) : (y += 1) {
        var x = @floor(at[0] - reach);
        while (x <= at[0] + reach) : (x += 1) {
            if (inside(.{ x - at[0], y - at[1] }, s, units[0..s.n])) pen.put(x, y, color);
        }
    }
}

const most = 16;
const Unit = struct { way: [2]f64, long: f64 };

fn unit_of(s: Spikes, k: usize) Unit {
    const main = k == 0 or k == s.n / 2;
    const noise = cyborg_ink.noise;
    const wander = if (main) 0 else (noise(k * 5 + s.seed, 3) - 0.5) * 130 / float(s.n);
    const longer: f64 = if (k == 0) 1 else 0.8;
    const share = if (main) longer else s.short + 0.34 * noise(k * 3 + s.seed, 8);
    const deg = s.aim + float(k) * 360 / float(s.n) + wander;
    return .{ .way = cyborg_ink.polar(.{ 0, 0 }, deg, 1), .long = s.long * share };
}

fn inside(p: [2]f64, s: Spikes, units: []const Unit) bool {
    if (s.from == 0 and trig.hypot(p[0], p[1]) < s.wide * 1.3) return true;
    for (units) |unit| {
        const long = unit.long;
        const along = p[0] * unit.way[0] + p[1] * unit.way[1];
        const across = @abs(p[1] * unit.way[0] - p[0] * unit.way[1]);
        if (along < long * s.from or along > long) continue;
        const rest = 1 - along / long;
        const lead = @min(1, (along - long * s.from) / 3 + 0.35);
        if (across <= s.wide * rest * (if (s.from > 0) lead else 1) + 0.25) return true;
    }
    return false;
}

fn stamp(pen: anytype, at: [2]f64, s: Spikes, color: Color, edge: Color) void {
    var wide = s;
    wide.wide += 1.3;
    wide.long += 2;
    spikes(pen, at, wide, edge);
    spikes(pen, at, s, color);
}

// an angle by the way the wheel runs, straight up where it runs down or up the screen
fn leaning(lean: f64, right: f64, left: f64) f64 {
    if (lean == 0) return -90;
    return if (lean > 0) right else left;
}

/// `met`: where the rim is in the foe
pub fn behind(pen: anytype, met: [2]f64, bite: Blow) void {
    const at: [2]f64 = if (bite.heavy) .{ met[0] - 3 * bite.lean, met[1] - 3 } else met;
    const ramp = wheel_rim.accents[bite.level];
    const grown = float(bite.level);
    var s: Spikes = .{
        .n = if (bite.last) 8 + bite.level * 2 else 6 + bite.level,
        .long = if (bite.last) 25 + 3 * grown else @min(23, 17 + grown + float(bite.nth)),
        .aim = leaning(bite.lean, -38, 218),
        .wide = if (bite.last) 4.4 + grown * 0.5 else 3,
        .short = if (bite.last) 0.62 else 0.42,
        .seed = bite.seed * 3,
        .floor = bite.floor,
    };
    if (bite.heavy) {
        s.long += 6;
        s.n += 2;
        s.short = 0.6;
        s.aim = leaning(bite.lean, -112, -68);
    }
    if (!bite.last) return switch (bite.age) {
        0 => stamp(pen, at, s, .snow, .ink),
        1 => {
            s.from = 0.45;
            stamp(pen, at, s, ramp[1], ramp[3]);
        },
        2 => {
            s.from = 0.72;
            s.long += 1;
            spikes(pen, at, s, ramp[2]);
        },
        else => {},
    };
    switch (bite.age) {
        0 => stamp(pen, at, s, .snow, .ink),
        1 => stamp(pen, at, s, .ink, ramp[1]),
        2 => {
            s.from = 0.16;
            stamp(pen, at, s, ramp[1], ramp[3]);
            s.wide *= 0.45;
            spikes(pen, at, s, .snow);
        },
        3...lives - 1 => {
            const open = float(bite.age - 2);
            s.from = 0.3 + 0.15 * open;
            s.long += open * 1.5;
            s.wide *= 1 - 0.17 * open;
            stamp(pen, at, s, ramp[if (bite.age < 5) 1 else 2], ramp[3]);
        },
        else => {},
    }
}

/// what the teeth throw out of it, up and back over the wheel; `n` flecks of a plain bite
pub fn front(pen: anytype, at: [2]f64, bite: Blow, n: usize) void {
    if (bite.age == 0) return;
    flecks.throw(pen, at, bite.age - 1, bite.seed * 7, .{
        .level = bite.level,
        .n = if (bite.last) 5 + bite.level else n,
        .aim = leaning(bite.lean, -115, -65),
        .fan = 42,
        .speed = if (bite.last) 6 else 4.4,
        .floor = bite.floor,
    });
    if (bite.level > 0) return;
    sawn.shavings(pen, at, bite.age - 1, bite.seed * 11, .{
        .n = if (bite.last) 5 else 2,
        .lean = -bite.lean * 1.4,
        .floor = bite.floor,
    });
}

/// the plate off a big one's breast, thrown up and over it, then it lies there; `at` its ground
pub fn plate(on: anytype, at: [2]f64, age: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const shapes = [_][]const []const u8{
        &.{ ".kkkk.", "kooouk", "kouuwk", ".kkkk." },
        &.{ ".kk.", "kouk", "kouk", "kouk", "kuwk", ".kk." },
    };
    const up = 1.4;
    const fall = 0.42;
    const start = 13;
    const span = (up + @sqrt(up * up + 2 * fall * @as(f64, start))) / fall;
    const now = @min(float(age), span);
    const shape = shapes[if (float(age) < span) age / 2 % 2 else 0];
    const low = at[1] - @max(0, start + up * now - fall * now * now / 2);
    const left = at[0] + 4 + now * 1.6;
    for (shape, 0..) |row, j| for (row, 0..) |tone, i| {
        if (tone == '.') continue;
        pen.put(left + float(i), low - float(shape.len - 1 - j), switch (tone) {
            'k' => .ink,
            'o' => .orange,
            'u' => .rust,
            else => .wine,
        });
    };
}
