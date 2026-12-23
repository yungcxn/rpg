//! a foe under the loose wheel: thrown it turns over, cut it keeps the scar, killed it falls in two

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const wheel_parts = @import("wheel_parts.zig");
const press_bite = @import("press_bite.zig");
const torn_guard = @import("torn_guard.zig");

const Color = kit.Color;
const float = kit.float;
const noise = kit.noise;
const ground = kit.ground;

const weight = 0.42;
// where it is drawn once, to be cut and turned from there
const desk = 88;
const half_box = 27;
const box = 2 * half_box + 1;

/// the rim on it, since when; it no longer bites while the foe still smarts
pub const Saw = struct { age: usize, bites: bool };

/// shoved `push`, thrown `up`; it only jolts, a high throw turns it over once
pub const Blow = struct {
    at: usize,
    push: f64 = 1,
    up: f64 = 0,
    turn: ?f64 = null,
    // it throws itself back onto its feet
    rights: bool = false,
};
/// a cut that stays, from and to in px off its middle and over its feet
pub const Scar = struct { at: usize, from: [2]f64, to: [2]f64, grow: f64 = 1 };
pub const Walk = struct { at: usize, end: usize, by: f64 };
pub const Death = struct {
    at: usize,
    cut: enum { level, upright } = .level,
    push: f64 = 10,
    up: f64 = 4,
    lies: f64 = 26,
};

pub const Foe = struct {
    x: f64,
    blows: []const Blow = &.{},
    scars: []const Scar = &.{},
    walk: ?Walk = null,
    dies: ?Death = null,
    heavy: bool = false,
    // px up the screen
    deep: f64 = 0,
    // the guard torn open: it stands bent and can not strike
    broken: ?usize = null,

    fn middle(foe: Foe) f64 {
        return if (foe.heavy) 13 else 7;
    }

    /// half its width and its height
    pub fn size(foe: Foe) [2]f64 {
        return if (foe.heavy) .{ 8, 24 } else .{ 11, 12 };
    }
};

fn flight(up: f64) f64 {
    return 2 * up / weight;
}

/// its middle on the ground and how high its feet are
pub fn place(foe: Foe, now: usize) [2]f64 {
    const t = if (foe.dies) |death| @min(now, death.at) else now;
    var at = [2]f64{ foe.x, 0 };
    if (foe.walk) |walk| if (kit.since(t, walk.at)) |age| {
        at[0] += walk.by * @min(1, float(age) / float(walk.end - walk.at));
    };
    for (foe.blows) |blow| if (kit.since(t, blow.at)) |age| {
        const span = if (blow.up > 0) flight(blow.up) else 8;
        const part = @min(1, float(age) / span);
        at[0] += blow.push * if (blow.up > 0) part else ease.out(.cubic, part);
        if (blow.up > 0) at[1] = kit.toss(float(age), blow.up, weight);
        if (blow.up == 0 and age < 5) at[0] += float(age % 2) * 1.4;
    };
    at[1] += foe.deep;
    return at;
}

fn turned(foe: Foe, t: usize) f64 {
    var whole: f64 = 0;
    for (foe.blows) |blow| if (kit.since(t, blow.at)) |age| {
        const once: f64 = if (blow.push < 0) -360 else 360;
        const turn = blow.turn orelse if (blow.up >= 3) once else 0;
        whole += turn * @min(1, float(age) / @max(1, flight(blow.up)));
    };
    return @mod(@round(whole / 45) * 45, 360);
}

const bite_beat = 4;
const jolts = [bite_beat][2]f64{ .{ 1, 1 }, .{ -1, 0 }, .{ 0, 0 }, .{ -1, 0 } };

pub fn show(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    foe: Foe,
    t: usize,
    saw: ?Saw,
    stamped: ?press_bite.Stamped,
) !void {
    const floor = ground - foe.deep;
    var at = place(foe, t);
    var hurt: ?usize = null;
    var flash = false;
    for (foe.blows, 0..) |blow, k| if (kit.since(t, blow.at)) |age| {
        flash = age < 1 and !blow.rights;
        const span = flight(blow.up);
        hurt = if (age < 9) age / 3 else null;
        if (blow.up == 0) continue;
        if (float(age) < span + 7) hurt = @min(1, age / 4);
        if (kit.since(age, @intFromFloat(span))) |landed| if (landed < 18) {
            wheel_parts.dust(c, at[0], floor, landed, k, 2, 0);
        };
    };
    if (foe.dies) |death| if (kit.since(t, death.at)) |age| {
        try draw(layer, cast, foe, t, .{ .hurt = 1 });
        return fall(c, layer, foe, death, at, age);
    };
    const walks = saw == null and
        if (foe.walk) |walk| t >= walk.at and t < walk.end else false;
    if (saw) |rim| {
        // bent double, its other hurt frames raise the claw as the idle one does
        hurt = 0;
        const jolt = jolts[rim.age % bite_beat];
        const wide: f64 = if (foe.heavy) 2 else 1;
        if (rim.bites and at[1] == foe.deep) at = .{ at[0] + wide * jolt[0], at[1] + jolt[1] };
    }
    if (foe.broken) |struck| if (kit.since(t, struck)) |age| {
        // it reels, its head hangs, and it can not find its feet
        hurt = if (age < 6) 1 else age / 9 % 2 * 2;
        at[0] += 2.4 * @sin(float(age) * 0.33) * @max(0.4, 1 - float(age) / 40);
        wheel_parts.wisp(c, .{ at[0] - 3, floor - 20 }, age % 16, age / 16);
    };
    if (stamped != null) hurt = 1;
    const angle = turned(foe, t);
    const kicks = angle == 180 and at[1] == foe.deep and saw == null;
    try draw(layer, cast, foe, t, .{
        .hurt = if (kicks) null else hurt,
        .flash = flash,
        .walks = walks or kicks,
    });
    const torn_for = if (foe.broken) |struck| kit.since(t, struck) else null;
    if (torn_for) |age| torn_guard.bend(layer, .{ desk, ground }, age);
    const printed = if (stamped) |blow| press_bite.print(layer, blow) else false;
    if (!printed) for (foe.scars) |scar| if (kit.since(t, scar.at)) |age| {
        // the big one is thick, it cools slower
        gash(layer, scar, float(age) * if (foe.heavy) @as(f64, 0.5) else 1);
    };
    form_fx.shade(c, at[0], floor + 1, @max(3, 7 - (at[1] - foe.deep) * 0.12));
    var piece = cut_out(layer, foe.middle(), angle, null);
    piece.lay(c, @round(at[0]), at[1], 0);
    @memset(layer.px, 0);
    if (torn_for) |age| torn_guard.plate(c, at[0], age);
}

const Look = struct { hurt: ?usize = null, flash: bool = false, walks: bool = false };

fn draw(layer: Canvas, cast: kit.Cast, foe: Foe, t: usize, how: Look) !void {
    @memset(layer.px, 0);
    if (foe.heavy) return kit.banger(layer, cast, t, desk, .{
        .flash = how.flash,
        .hurt = how.hurt,
        .walks = how.walks,
    });
    try kit.crab(layer, cast, t, desk, .{
        .hurt = how.hurt,
        .flash = how.flash,
        .walk = if (how.walks) t / 4 else null,
        .floor_shade = false,
    });
}

fn heat_tone(age: f64) Color {
    if (age < 5) return .snow;
    if (age < 12) return .sand;
    if (age < 24) return .orange;
    return if (age < 34) .rust else .ink;
}

/// the cut in the shell: a glowing line that cools to a black groove with a bright lip
fn gash(layer: Canvas, scar: Scar, age: f64) void {
    const grown = @min(1, (age + 1) / scar.grow);
    const long = std.math.hypot(scar.to[0] - scar.from[0], scar.to[1] - scar.from[1]);
    var d: f64 = 0;
    while (d <= long * grown) : (d += 0.5) {
        const p = kit.mix(scar.from, scar.to, d / long);
        const fresh_for = age - d / long * scar.grow;
        const x = desk + p[0];
        const y = ground - p[1];
        const jag: f64 = @floatFromInt(@as(i64, @intFromFloat(d / 2)) & 1);
        if ((layer.index_at(x, y) orelse 0) == 0) continue;
        layer.put(x, y, heat_tone(fresh_for));
        const steep = @abs(scar.to[1] - scar.from[1]) > @abs(scar.to[0] - scar.from[0]);
        const lip = [2]f64{ if (steep) x + 1 else x, if (steep) y else y + 1 };
        if ((layer.index_at(lip[0], lip[1]) orelse 0) == 0) continue;
        if (jag == 0 or fresh_for < 12) layer.put(lip[0], lip[1], heat_tone(fresh_for + 8));
    }
}

const Piece = struct {
    px: [box][box]u8,
    // its lowest row off the middle
    low: f64,

    /// its lowest px `lift` over the ground, more of it gone with `torn` 0 to 1
    fn lay(piece: *Piece, c: Canvas, x: f64, lift: f64, torn: f64) void {
        const shift = ground - @round(lift) - piece.low;
        for (piece.px, 0..) |row, j| for (row, 0..) |index, i| {
            if (index == 0 or noise(i / 3 + 9, j / 3) < torn) continue;
            c.put_raw(x + float(i) - half_box, shift + float(j) - half_box, index);
        };
    }
};

const Side = struct { cut: @FieldType(Death, "cut"), first: bool, age: f64 };

fn beyond(cut: @FieldType(Death, "cut"), x: f64, y: f64) f64 {
    return switch (cut) {
        // the lid is the first piece, the legs the second
        .level => y - 0.5 + 0.16 * x,
        .upright => x + 0.22 * y,
    };
}

/// the drawn foe, or one side of a cut through it, turned round its middle
fn cut_out(layer: Canvas, middle: f64, angle: f64, side: ?Side) Piece {
    var piece: Piece = .{ .px = @splat(@splat(0)), .low = -half_box };
    const a = std.math.degreesToRadians(-angle);
    for (&piece.px, 0..) |*row, j| for (row, 0..) |*index, i| {
        const dx = float(i) - half_box;
        const dy = float(j) - half_box;
        const x = @round(dx * @cos(a) - dy * @sin(a));
        const y = @round(dx * @sin(a) + dy * @cos(a));
        if (y > middle) continue;
        const found = layer.index_at(desk + x, ground - middle + y) orelse 0;
        if (found == 0) continue;
        if (side) |half| {
            const over = beyond(half.cut, x, y);
            if ((over < 0) != half.first) continue;
            index.* = found;
            const face = @abs(over);
            if (face < 2.1 and half.age < 26) index.* = @backingInt(heat_tone(half.age * 0.8 + 10));
            if (face < 1.1) index.* = @backingInt(heat_tone(half.age * 0.8));
        } else index.* = found;
        piece.low = @max(piece.low, dy);
    };
    return piece;
}

/// two halves with glowing faces: they part, turn over, land, rock and crumble
fn fall(c: Canvas, layer: Canvas, foe: Foe, death: Death, at: [2]f64, age: usize) void {
    const now = float(age);
    const floor = ground - foe.deep;
    for ([2]bool{ false, true }) |first| {
        const lid = first and death.cut == .level;
        const up = if (lid) death.up else death.up * 0.45;
        const start = at[1] - foe.deep + if (lid) foe.middle() else 0;
        const span = (up + @sqrt(up * up + 2 * weight * start)) / weight;
        const part = @min(1, now / span);
        const slide = 4 * ease.out(.cubic, @min(1, @max(0, now - span) / 10));
        const way: f64 = if (death.cut == .upright) (if (first) -1 else 1) else 1;
        const out = switch (death.cut) {
            .level => if (first) death.push else death.push * 0.3,
            .upright => way * (6 + @abs(death.push) * 0.5) + death.push * 0.5,
        };
        const heading: f64 = if (out < 0) -1 else 1;
        const rest: f64 = switch (death.cut) {
            .level => if (first) 180 else 0,
            .upright => 90,
        };
        const angle = @round(rest * part / 45) * 45 * heading;
        const lift = @max(0, start + up * now - weight * now * now / 2);
        const lain = now - span - death.lies;
        if (lain > 14) continue;
        const side: Side = .{ .cut = death.cut, .first = first, .age = now };
        var piece = cut_out(layer, foe.middle(), angle, side);
        const x = @round(at[0] + out * part + heading * slide);
        form_fx.shade(c, x, floor + 1, @max(2, 6 - lift * 0.12));
        if (now >= span and now < span + 16) {
            wheel_parts.dust(c, x, floor, @intFromFloat(now - span), 3, 2, 0);
        }
        // a lid on its back rocks out
        const rocks = lid and now > span and now < span + 9;
        const rock = if (rocks) @mod(@round(now / 2), 2) else 0;
        piece.lay(c, x, foe.deep + lift + rock, @max(0, lain / 14));
    }
    @memset(layer.px, 0);
}
