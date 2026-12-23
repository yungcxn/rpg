//! breath made visible: puffs, the gasp, the pull into the sleeve, the gust, the ram's waves

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");

const Color = kit.Color;
const float = kit.float;
const ground = kit.ground;

pub const air = [_]Color{ .navy, .blue, .sky, .snow };

/// a level's second ramp, in edge, trail and sparks
pub fn accent(level: usize) []const Color {
    return switch (level) {
        1 => &.{ .wine, .rust, .sand, .snow },
        2 => &.{ .wine, .red, .orange, .sand },
        else => &.{ .purple, .red, .pink, .snow },
    };
}

// breath in cold air: torn, bent, open to one side, never a ball
const first_wisp = [_][]const u8{
    ".nnn.",
    "nWWWn",
    ".nnWn",
    "..nyn",
    ".nyn.",
    ".nn..",
};
const wisps = [_][]const []const u8{ &.{
    "...nnnn.",
    "..nWWWWn",
    ".nWynnWn",
    ".nWn.nn.",
    ".nWyn...",
    "..nyWn..",
    "...nyn..",
    "..nyn...",
    "..nn....",
}, &.{
    ".nnn....",
    "nWWWn...",
    ".nnWWn..",
    "...nWWn.",
    "..nnWyn.",
    ".nWWyn..",
    ".nyyn...",
    "..nnyn..",
    "....n...",
}, &.{
    "....nn..",
    "..nnWWn.",
    ".nWWynn.",
    "nWynn...",
    "nWWyn...",
    ".nnWWnn.",
    "...nyyWn",
    "....nnn.",
} };
const torn_wisps = [_][]const []const u8{ &.{
    "...WW..",
    "..W..y.",
    ".......",
    ".y.....",
    "..yb...",
    ".......",
    "..b....",
}, &.{
    ".WW....",
    "...W...",
    ".......",
    "....y..",
    "..by...",
    ".b.....",
}, &.{
    "...WW..",
    ".y.....",
    "y......",
    "...by..",
    ".....b.",
} };

fn stamp(c: Canvas, rows: []const []const u8, at: [2]f64, flip: bool) void {
    const wide = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |letter, i| {
        const color: Color = switch (letter) {
            'W' => .snow,
            'y' => .sky,
            'b' => .blue,
            'n' => .navy,
            else => continue,
        };
        const x = if (flip) wide - 1 - float(i) else float(i);
        const y = @round(at[1] - float(rows.len) / 2) + float(j);
        if (y <= ground + 2) c.put(@round(at[0] - wide / 2) + x, y, color);
    };
}

/// one breath out of a mouth: a hook that climbs, bends over and tears
pub fn wisp(c: Canvas, from: [2]f64, age: usize, side: f64, seed: usize) void {
    if (age > 12) return;
    const u = float(age) / 12;
    const up = 13 * ease.out(.cubic, u);
    const at = [2]f64{ from[0] + side * (0.4 + 0.6 * u) + 1.5 * @sin(u * 5), from[1] - 2 - up };
    const shape = seed % wisps.len;
    const late = if (age < 9) wisps[shape] else torn_wisps[shape];
    const rows = if (age < 3) &first_wisp else late;
    stamp(c, rows, at, false);
}

const lobes_x = [_]f64{ -0.6, 0.65, 0 };
const lobes_y = [_]f64{ 0.25, 0.3, -0.35 };
const lobes_r = [_]f64{ 0.7, 0.62, 0.9 };

/// all of its breath at once, a cloud a second, driven up out of its mouth
pub fn gasp(c: Canvas, cast: kit.Cast, from: [2]f64, age: usize, count: usize) !void {
    const life = 20;
    if (age >= life) return;
    const layer = try kit.fresh(cast);
    const u = float(age) / life;
    const run = ease.out(.cubic, u);
    for (0..count) |k| {
        const aim = -78 - 27 * float(k) + 12 * float(count);
        const far = (17 + 5 * float((k + 1) % 2)) * run;
        const at = kit.polar(from, aim, far + 3);
        const r = (3 + 3 * @min(1, float(age + 1) / 4)) * (1 - 0.35 * u);
        // the neck it hangs on, gone once it has left
        if (age < 7) kit.bar(layer, from, at, 1.6, r * 1.1, &.{ .snow, .sky });
        for (lobes_x, lobes_y, lobes_r) |dx, dy, s| {
            layer.disc(at[0] + dx * r, at[1] + dy * r + 0.8, r * s, .sky, 1);
        }
        for (lobes_x, lobes_y, lobes_r) |dx, dy, s| {
            layer.disc(at[0] + dx * r - 0.7, at[1] + dy * r - 0.6, r * s * 0.72, .snow, 1);
        }
        // the curl in it
        const turn = float(age) * 14;
        for (0..7) |n| {
            const p = kit.polar(at, turn + 40 * float(n), r * (0.15 + 0.07 * float(n)));
            layer.put(p[0], p[1], .blue);
        }
    }
    if (u > 0.55) kit.tear(layer, (u - 0.55) * 2, 3);
    kit.lay(c, layer, .navy, ground + 2);
}

/// the air driven out of its back: a level's own debris rides on it
pub const Gust = struct { far: f64, tall: f64, level: usize, life: usize = 16 };

pub fn gust(
    c: Canvas,
    cast: kit.Cast,
    from: [2]f64,
    age: usize,
    how: Gust,
) !void {
    if (age >= how.life) return;
    const layer = try kit.fresh(cast);
    const u = float(age) / float(how.life);
    const run = ease.out(.cubic, @min(1, u * 1.5));
    // its own colours a level, the breath in it stays white
    const edge = ([_][2]Color{ .{ .blue, .sky }, .{ .orange, .sand }, .{ .red, .pink } })[
        how.level - 1
    ];
    // lanes stay apart, the grass shows between them
    const lanes: usize = @intFromFloat(@round(how.tall / 6) + 1);
    for (0..lanes) |k| {
        const side = float(k) / float(lanes - 1) * 2 - 1;
        const long = how.far * (1 - 0.35 * side * side) * (0.86 + 0.2 * kit.noise(k, 4));
        const tip = long * run;
        const tail = long * ease.out(.cubic, @max(0, u * 1.5 - 0.5)) * 0.95;
        var d = tail;
        while (d < tip) : (d += 0.5) {
            const v = (d - tail) / @max(1, tip - tail);
            const y = from[1] + side * how.tall / 2 * (0.25 + 0.75 * d / long) +
                1.4 * @sin(d * 0.16 + float(k) * 2);
            const wide = (0.8 + 2.4 * v) * (1 - 0.6 * u) * (1.2 - 0.5 * @abs(side));
            const rear = if (v > 0.25) Color.sky else edge[0];
            const tone = if (v > 0.6) Color.snow else rear;
            var e: f64 = 0;
            while (e < wide) : (e += 0.5) layer.put(from[0] + d, y + e - wide / 2, tone);
        }
        // the head of a lane rolls in
        if (tip > 12) for (0..9) |n| {
            const turn: f64 = if (side < 0) -1 else 1;
            const y = from[1] + side * how.tall / 2 * (0.25 + 0.75 * tip / long);
            const r = 3.4 * (1 - float(n) / 11) * (1.1 - 0.5 * u);
            const aim = (90 - 34 * float(n)) * turn;
            const p = kit.polar(.{ from[0] + tip, y - 2.6 * turn }, aim, r);
            layer.put(p[0], p[1], if (n < 5) .snow else edge[1]);
        };
    }
    if (u > 0.6) kit.tear(layer, (u - 0.6) * 1.8, how.level);
    kit.lay(c, layer, .navy, ground + 3);
    motes(c, .{ from[0] + 6, from[1] }, age, how.level, .{
        .aim = 0,
        .fan = 24,
        .n = 4 + 2 * how.level,
    });
}

pub const Motes = struct { aim: f64, fan: f64 = 50, n: usize = 6, speed: f64 = 5 };

/// a level's own debris: curls of breath, splinters of light, ribbons with torn grass
pub fn motes(c: Canvas, at: [2]f64, age: usize, level: usize, how: Motes) void {
    const ramp = accent(level);
    for (0..how.n) |k| {
        const life = 12 + 8 * kit.noise(k, level);
        const u = float(age) / life;
        if (u >= 1) continue;
        const aim = how.aim + how.fan * (float(k) / float(@max(1, how.n - 1)) * 2 - 1);
        const far = 7 + how.speed * (4 + 5 * kit.noise(k + 3, 8)) * ease.out(.cubic, u);
        const p = kit.polar(at, aim, far);
        const y = @min(ground, p[1] + 9 * u * u - 2);
        const turned = float(age) * 24 + float(k) * 70;
        switch (level) {
            1 => {
                const shape = k % wisps.len;
                const late = if (u < 0.75) wisps[shape] else torn_wisps[shape];
                stamp(c, if (u < 0.35) &first_wisp else late, .{ p[0], y }, k % 2 == 1);
            },
            2 => {
                const long = 5 * (1 - u) + 1;
                const tip = kit.polar(.{ p[0], y }, aim + turned * 0.2, long);
                kit.bar(c, .{ p[0], y + 1 }, .{ tip[0], tip[1] + 1 }, 2, 1, &.{ramp[0]});
                kit.bar(c, .{ p[0], y }, tip, 2, 1, &.{ramp[if (u < 0.35) 3 else 2]});
            },
            else => if (k % 3 == 2) {
                const leaf = kit.polar(.{ p[0], y }, turned, 3);
                c.line(p[0], y, leaf[0], leaf[1], &.{ .lime, .ink });
            } else {
                var d: f64 = 0;
                while (d < 11 * (1 - u * 0.7)) : (d += 0.5) {
                    const back = kit.polar(.{ p[0], y }, aim + 180, d);
                    const sway = 1.8 * @sin(d * 0.7 + float(age) * 0.8);
                    const rear: usize = if (d < 7) 2 else 1;
                    const tone = ramp[if (d < 3) 3 else rear];
                    c.put(back[0], back[1] + sway, tone);
                    if (d < 6) c.put(back[0], back[1] + sway + 1, ramp[1]);
                }
            },
        }
    }
}

pub const Stream = struct {
    t: usize,
    // 0 it starts, 1 the last of it is in
    u: f64,
    n: usize,
    arch: f64,
};

/// breath pulled out of a mouth into the palm: threads that swell, run and wind about each other
pub fn stream(c: Canvas, cast: kit.Cast, from: [2]f64, to: [2]f64, how: Stream) !void {
    const layer = try kit.fresh(cast);
    const time = float(how.t);
    const via = [2]f64{ from[0] * 0.6 + to[0] * 0.4, @min(from[1], to[1]) - how.arch };
    // it reaches him in three frames, and at the end its tail runs in
    const front = @min(1, how.u * 5 + 0.3);
    const tail = @max(0, how.u - 0.7) * 3.2;
    for (0..how.n) |k| {
        const turn = float(k) * std.math.tau / float(how.n);
        const wound: f64 = if (how.n == 1) 1 else 3.6;
        var d = tail;
        while (d <= front) : (d += 0.01) {
            const p = wind(from, via, to, d, wound, time, turn);
            const wide = 3 - 1.6 * d;
            kit.bar(layer, .{ p[0], p[1] + 1 }, p, wide, wide, &.{ .snow, .sky });
        }
        // the swells of it run down into the palm and thin out there
        for (0..4) |n| {
            const run = @mod(time * 0.085 + float(n) * 0.25 + float(k) * 0.12, 1);
            if (run < tail or run > front) continue;
            const p = wind(from, via, to, run, wound, time, turn);
            const r = 1.1 + 2.7 * @sin(std.math.pi * @min(1, 0.25 + run * 0.75));
            layer.disc(p[0], p[1] + 1, r, .sky, 1);
            layer.disc(p[0] - 0.7, p[1] - 0.4, r * 0.75, .snow, 1);
            const curl = kit.polar(p, time * 40 + 90 * float(n), r * 0.5);
            layer.put(curl[0], curl[1], .blue);
            layer.put(curl[0] + 1, curl[1], .blue);
        }
    }
    kit.lay(c, layer, .navy, ground + 2);
    // the air round the palm is drawn in with it
    for (0..5) |n| {
        const aim = -64 + 32 * float(n);
        const near = 11 - 1.5 * @mod(time + float(n) * 2.3, 6);
        const a = kit.polar(to, aim, near + 1);
        const b = kit.polar(to, aim, near + 4);
        c.line(a[0], a[1], b[0], b[1], &.{ .snow, .sky });
    }
}

fn wind(
    from: [2]f64,
    via: [2]f64,
    to: [2]f64,
    d: f64,
    wide: f64,
    time: f64,
    turn: f64,
) [2]f64 {
    const p = kit.bend(from, via, to, d);
    return .{ p[0], p[1] + wide * @sin(std.math.pi * d) * @sin(d * 6 - time * 0.55 + turn) };
}

/// the blow that goes in: long points back over the fist, none over the foe
pub fn splash(
    c: Canvas,
    cast: kit.Cast,
    at: [2]f64,
    age: usize,
    size: f64,
    ramp: []const Color,
) !void {
    if (age > 5) return;
    const layer = try kit.fresh(cast);
    const grown: f64 = ([_]f64{ 0.7, 1, 1.05, 1, 0.9, 0.8 })[age];
    for ([_]f64{ -112, 118, -146, 150 }, [_]f64{ 1, 0.7, 0.62, 0.55 }) |aim, share| {
        const root = kit.polar(at, aim, size * 0.17 * float(age));
        const tip = kit.polar(at, aim, size * share * grown);
        if (std.math.hypot(root[0] - at[0], root[1] - at[1]) > size * share * grown) continue;
        const wide = size * 0.26 * (1 - float(age) * 0.13);
        kit.bar(layer, root, tip, wide, 0.6, &.{ ramp[if (age < 3) 3 else 2], ramp[2], ramp[1] });
    }
    kit.lay(c, layer, .ink, ground + 3);
}

/// the grass pressed flat under the way of the air
pub fn furrow(c: Canvas, x: f64, age: usize, long: f64, wide: f64) void {
    if (age > 28) return;
    const run = long * ease.out(.cubic, @min(1, float(age + 1) / 8));
    const worn = @max(0, float(age) / 28 - 0.45) * 1.9;
    var d: f64 = 0;
    while (d < run) : (d += 1) {
        const column: usize = @intFromFloat(d);
        for ([_]f64{ -1, 1 }) |side| {
            if (kit.noise(column / 3, 7) < worn) continue;
            const y = ground + 1 + side * (1 + d / long * wide);
            c.put(x + d, y, if (column % 7 < 4) .rust else .wine);
            if (column % 5 == 0) c.put(x + d + 1, y + side, .lime);
        }
    }
}
