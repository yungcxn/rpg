//! the zombie's candelabra by the pen: iron or black wax, its candles, what hangs and flies off it

// the rule: Lamp.draw and streak of agent/workfiles/art/zombie/candlelights.py, flame of tallow.py
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const lampstand = @import("lampstand.zig");
const pen = @import("hanged/pen.zig");

const Color = palette.Color;
const Stands = lampstand.Stands;
const Turned = lampstand.Turned;
const levels = zombie_pack.levels;

const iron = [levels][3]Color{ pen.colors("ouw"), pen.colors("wnk"), pen.colors("uwk") };
const wax = [levels][3]Color{ pen.colors("sso"), pen.colors("Wsu"), pen.colors("nkk") };
/// up the shaft its arms begin
const hubs = [levels]f64{ 17, 20, 30 };
const wax_wide = [levels]f64{ 4.4, 3.2, 3.4 };

/// what it does as it is drawn, a frame: how far its foot goes, how fast it tips
pub const Goes = struct { foot: f64 = 0, tips: f64 = 0 };

/// what is behind its shaft, all of it, the chains before it
pub const Parts = struct {
    back: ZombieShape,
    front: ZombieShape,
    top: ZombieShape,

    pub fn clear(parts: *Parts) void {
        parts.back.clear();
        parts.front.clear();
        parts.top.clear();
    }

    pub fn outline(parts: *Parts) void {
        parts.back.outline(.ink);
        parts.front.outline(.ink);
        parts.top.outline(.ink);
    }
};

fn flat(at: [3]f64) [2]f64 {
    return .{ at[0], at[1] };
}

const Drawing = struct {
    stands: *const Stands,
    turn: Turned,
    /// how far toward us the top of its shaft is
    middle: f64,
    parts: *Parts,

    fn line(
        own: *Drawing,
        out: *ZombieShape,
        a: [3]f64,
        b: [3]f64,
        wide: f64,
        tones: []const Color,
    ) void {
        pen.line(out, flat(own.turn.at(a)), flat(own.turn.at(b)), wide, tones);
    }

    // behind the shaft or before it
    fn side(own: *Drawing, seen: [3]f64) *ZombieShape {
        const behind = -2.5;
        return if (seen[2] - own.middle < behind) &own.parts.back else &own.parts.front;
    }
};

/// `loose`: its wheel is off its trunk (level 3)
pub fn draw(parts: *Parts, stands: *const Stands, goes: Goes, loose: bool) void {
    parts.clear();
    var own: Drawing = .{
        .stands = stands,
        .turn = stands.turned(),
        .middle = stands.top()[2],
        .parts = parts,
    };
    draw_claws(&own);
    if (stands.level == 3) draw_trunk(&own) else draw_shaft(&own);
    if (stands.level < 3) draw_arms(&own) else if (loose) draw_peg(&own) else draw_wheel(&own);
    if (!loose) draw_candles(&own, goes);
    if (stands.level == 1) rust(&parts.front);
    parts.outline();
}

fn draw_claws(own: *Drawing) void {
    const tones = &iron[own.stands.level - 1];
    const out = &own.parts.front;
    const foot = lampstand.claw[own.stands.level - 1];
    for ([_][2]f64{ .{ -foot, 0 }, .{ foot, 0 }, .{ 1, 9 } }) |to| {
        const knee = [3]f64{ to[0] * 0.75, 0, 4 };
        own.line(out, .{ 0, 0, 8 }, knee, 2.4, tones);
        own.line(out, knee, .{ to[0], to[1], 0 }, 2.4, tones);
        const paw = own.turn.at(.{ to[0], to[1], 0 });
        for ([_]f64{ -2, 0, 2 }) |nail| {
            const x = number.half_even(paw[0]) + nail;
            out.put_at(x, paw[1], if (nail < 0) tones[0] else tones[1]);
        }
    }
}

fn draw_shaft(own: *Drawing) void {
    const level = own.stands.level;
    const tones = &iron[level - 1];
    const out = &own.parts.front;
    const wide: f64 = if (level == 1) 2.6 else 3.2;
    own.line(out, .{ 0, 0, 5 }, .{ 0, 0, lampstand.high[level - 1] - 2 }, wide, tones);
    const hub = hubs[level - 1];
    for ([_]f64{ 11, hub, hub + 7 }) |up| {
        own.line(out, .{ -2, 0, up }, .{ 2, 0, up }, 1.6, tones);
    }
}

// black wax that runs into the grass as roots
fn draw_trunk(own: *Drawing) void {
    const out = &own.parts.front;
    for (0..7) |nth| {
        const i = @as(f64, @floatFromInt(nth)) - 3;
        // its lit side, else every other one a little lighter
        const shaded: []const Color = if (nth % 2 == 0) &pen.colors("nk") else &pen.colors("k");
        const tones = if (i * own.stands.faces < -1) &pen.colors("wnk") else shaded;
        const ends = 31 + number.past(i * 5, 4);
        own.line(out, .{ i * 1.1, 0, 2 }, .{ i * 0.55, 0, ends }, 1.8, tones);
    }
    for ([_]f64{ -13, -8, 6, 12 }) |to| {
        const from = flat(own.turn.at(.{ 0, 0, 3 }));
        const upright = 20;
        const ends = flat(own.turn.at(.{ to, 0, if (own.stands.tilt < upright) 0 else 2 }));
        const bend = pen.mixed(from, ends, 0.5);
        way(out, &.{ from, .{ bend[0], bend[1] - 2 }, ends }, 3, 2.2, &pen.colors("nk"));
    }
    for (0..3) |nth| {
        const i: f64 = @floatFromInt(nth);
        const from = [3]f64{ -3 + 3 * i, 0, 8 + 7 * i };
        own.line(out, from, .{ -2.4 + 2.6 * i, 0, 14 + 7 * i }, 1, &pen.colors("w"));
    }
}

// a smooth way through `points`, `steps` places from one to the next
fn way(
    out: *ZombieShape,
    points: []const [2]f64,
    steps: usize,
    wide: f64,
    tones: []const Color,
) void {
    var each: pen.Curve = .{ .points = points, .steps = steps };
    var last = each.next().?;
    while (each.next()) |at| {
        pen.line(out, last, at, wide, tones);
        last = at;
    }
}

fn draw_arms(own: *Drawing) void {
    const level = own.stands.level;
    const hub = hubs[level - 1];
    for (lampstand.spots(level), 0..) |spot, nth| {
        const out = spot[0];
        if (out == 0) continue;
        const kink = if (level == 2) kinks[nth] else 0;
        const near = 9;
        const lifts: f64 = if (@abs(out) < near) 5 else 0;
        way(own.side(own.turn.at(spot)), &.{
            flat(own.turn.at(.{ 0, 0, hub - 2 + lifts })),
            flat(own.turn.at(.{ out * 0.55, 0, hub - 5 + kink + lifts })),
            flat(own.turn.at(.{ out, 0, spot[2] - 5 })),
            flat(own.turn.at(.{ out, 0, spot[2] })),
        }, 5, 2, iron[level - 1][0..2]);
    }
}

// how crooked each arm of the second one is
const kinks = blk: {
    const spots = lampstand.spots(2);
    var out: [spots.len]f64 = undefined;
    for (&out, spots) |*kink, spot| kink.* = 3 * @sin(spot[0] * 1.7);
    break :blk out;
};

const rim_steps = 24;
const rim = blk: {
    var out: [rim_steps + 1][2]f64 = undefined;
    for (&out, 0..) |*at, nth| {
        const angle = @as(f64, @floatFromInt(nth)) * std.math.tau / rim_steps;
        at.* = .{ @cos(angle), @sin(angle) };
    }
    break :blk out;
};

fn draw_wheel(own: *Drawing) void {
    const px = lampstand.wheel_px;
    const up = lampstand.wheel_up;
    for (rim[0..rim_steps], rim[1..]) |from, to| {
        const a = own.turn.at(.{ px * from[0], -px * from[1], up });
        const b = own.turn.at(.{ px * to[0], -px * to[1], up });
        const behind = (a[2] + b[2]) / 2 < own.middle;
        const out = if (behind) &own.parts.back else &own.parts.front;
        pen.line(out, flat(a), flat(b), 2.4, &pen.colors("uwk"));
    }
    const crown = [3]f64{ 0, 0, lampstand.high[2] + 3 };
    const from = flat(own.turn.at(crown));
    for ([_][3]f64{ .{ -17, 3, up }, .{ 17, 3, up }, .{ 4, 18, up } }) |spot| {
        chain(&own.parts.top, from, flat(own.turn.at(spot)), 2, .rust, .ink, 1);
    }
    own.line(&own.parts.front, .{ 0, 0, 30 }, crown, 2.4, &iron[2]);
}

// what is left of the trunk as its wheel rolls
fn draw_peg(own: *Drawing) void {
    const crown = [3]f64{ 0, 0, lampstand.high[2] };
    own.line(&own.parts.front, .{ 0, 0, 28 }, crown, 2.4, &iron[2]);
}

/// links two by two, hanging `sag` px through
pub fn chain(
    out: *ZombieShape,
    from: [2]f64,
    to: [2]f64,
    sag: f64,
    lit: Color,
    dark: Color,
    wide: usize,
) void {
    const count = @max(1, number.count_of(pen.far_of(from, to)));
    for (0..count) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / @as(f64, @floatFromInt(count));
        const at = pen.mixed(from, to, share);
        const x = number.half_even(at[0]);
        const y = at[1] + sag * trig.sin(share * std.math.pi);
        const color = if (nth / 2 % 2 == 1) lit else dark;
        for (0..wide) |aside| out.put_at(x + @as(f64, @floatFromInt(aside)), y, color);
    }
}

fn draw_candles(own: *Drawing, goes: Goes) void {
    const level = own.stands.level;
    const spots = lampstand.spots(level);
    // the far ones first
    var order: [lampstand.candles_most]u8 = undefined;
    var keys: [lampstand.candles_most]f64 = undefined;
    for (spots, 0..) |spot, nth| {
        const at = own.turn.at(spot);
        const key = at[2] * 9 - spot[2];
        var place = nth;
        while (place > 0 and keys[place - 1] > key) : (place -= 1) {
            keys[place] = keys[place - 1];
            order[place] = order[place - 1];
        }
        keys[place] = key;
        order[place] = @intCast(nth);
    }
    const wide = wax_wide[level - 1];
    const long = own.stands.wax_px();
    for (order[0..spots.len]) |nth| {
        const spot = spots[nth];
        const out = own.side(own.turn.at(spot));
        own.line(out, spot, .{ spot[0], spot[1], spot[2] + long }, wide, &wax[level - 1]);
        const half = wide / 2 + 0.6;
        const left = [3]f64{ spot[0] - half, spot[1], spot[2] };
        const right = [3]f64{ spot[0] + half, spot[1], spot[2] };
        own.line(out, left, right, 1.8, &iron[level - 1]);
        switch (level) {
            0, 1 => draw_drip(own, out, nth),
            2 => draw_curtain(own, out, nth, goes),
            3 => {},
        }
    }
}

fn draw_drip(own: *Drawing, out: *ZombieShape, nth: usize) void {
    const spot = lampstand.spots(1)[nth];
    const from = own.turn.at(.{ spot[0] + 1.5, spot[1], spot[2] });
    for (0..drips[nth]) |j| {
        const y = from[1] + @as(f64, @floatFromInt(j));
        out.put_at(from[0], y, if (j < 4) .sand else .orange);
    }
}

const drips = blk: {
    const spots = lampstand.spots(1);
    var out: [spots.len]usize = undefined;
    for (&out, spots) |*long, spot| {
        long.* = 2 + @as(usize, @intFromFloat(5 * number.noise(@intFromFloat(spot[0]), 6, 0)));
    }
    break :blk out;
};

const strands = [_]f64{ -1.6, 0, 1.8 };

// wax down to the grass, it swings after it
fn draw_curtain(own: *Drawing, out: *ZombieShape, nth: usize, goes: Goes) void {
    const spot = lampstand.spots(2)[nth];
    const ground = own.turn.at(spot)[2] * 0.45 + 1;
    const sways = -goes.foot * 1.5 - goes.tips * 0.25 * own.stands.faces;
    for (strands, curtains[nth]) |aside, long| {
        const from = own.turn.at(.{ spot[0] + aside, spot[1], spot[2] });
        const whole: f64 = @floatFromInt(long);
        for (0..long) |j| {
            const down: f64 = @floatFromInt(j);
            const y = from[1] + down;
            if (y >= ground) break;
            const share = down / whole;
            const x = from[0] + sways * share * share * 3 +
                0.9 * trig.sin(down * 0.35 + spot[0] + aside);
            const lit = aside < 0 and down < whole * 0.7;
            const plain: Color = if (down < whole - 2) .sand else .rust;
            out.put_at(x, y, if (lit) .snow else plain);
        }
    }
}

// px each strand is long
const curtains = blk: {
    @setEvalBranchQuota(100_000);
    const spots = lampstand.spots(2);
    var out: [spots.len][strands.len]usize = undefined;
    for (&out, spots) |*own, spot| for (own, strands) |*long, aside| {
        const at: i32 = @intFromFloat(@trunc(spot[0] * 3 + aside * 5));
        const share = 0.18 + 0.78 * std.math.pow(f64, number.noise(at, 4, 0), 1.3);
        long.* = @max(1, @as(usize, @intFromFloat(@round((spot[2] - 1) * share))));
    };
    break :blk out;
};

fn rust(out: *ZombieShape) void {
    var each = out.drawn();
    while (each.next()) |px| {
        const down = @divFloor(px.y, 2);
        const eaten = number.noise(@divFloor(px.x, 2), down, 7) > 0.84;
        const stained = px.color == .orange and number.noise(px.x, down, 9) > 0.5;
        if (eaten) out.put(px.x, px.y, .wine) else if (stained) out.put(px.x, px.y, .rust);
    }
}

/// where its wicks were in one frame, px of the world
pub const Trace = [lampstand.candles_most][2]f64;
pub const traces_most = 6;
const traces_drawn = 5;
const trace_steps = 22;

const flown = [levels][3]Color{ pen.colors("sor"), pen.colors("sor"), pen.colors("Wor") };

/// where its flames went: bands of fire torn at the tail, round `foot`; `trail`: oldest first
pub fn draw_streak(out: *ZombieShape, level: u2, trail: []const Trace, foot: [2]f64) void {
    const last = trail[trail.len -| traces_drawn..];
    if (last.len < 2) return;
    const tones = &flown[level - 1];
    // of the wheel every other one: its bands lie side by side
    const apart: usize = if (level == 3) 2 else 1;
    const wide: f64 = if (level == 1) 1.1 else 1.6;
    const count: f64 = @floatFromInt(trace_steps * (last.len - 1) + 1);
    var nth: usize = 0;
    while (nth < lampstand.spots(level).len) : (nth += apart) {
        var points: [traces_drawn][2]f64 = undefined;
        for (points[0..last.len], last) |*to, *trace| to.* = trace[nth];
        if (pen.far_of(points[0], points[last.len - 1]) < 6) continue;
        const torn = @as(f64, @floatFromInt(nth)) * 5;
        var each: pen.Curve = .{ .points = points[0..last.len], .steps = trace_steps };
        var gone: f64 = 0;
        while (each.next()) |at| {
            gone += 1;
            const share = gone / count;
            const half = wide * number.power(0.7, share);
            const x: i32 = @intFromFloat(number.half_even(at[0] - foot[0]));
            const y: i32 = @intFromFloat(number.half_even(at[1] - foot[1]));
            var aside: i32 = -1;
            while (aside <= 1) : (aside += 1) {
                const off = @as(f64, @floatFromInt(aside));
                if (@abs(off) > half) continue;
                const whole = share > 0.5 or
                    number.soft_noise_at(at[0] + torn, at[1] + off, 3) < share * 1.5;
                if (!whole) continue;
                const hot = share > 0.7 and @abs(off) < half * 0.5;
                const cooler = if (share > 0.35) tones[1] else tones[2];
                out.put(x, y + aside, if (hot) tones[0] else cooler);
            }
        }
    }
    out.outline(.ink);
}

/// its flames: long candles burn cool, short ones hot; a lump of its wax, lit and dark side
pub const cool_tones = [levels][3]Color{ pen.colors("sou"), pen.colors("sow"), pen.colors("sor") };
pub const hot_tones = [levels][3]Color{ pen.colors("sor"), pen.colors("Wsr"), pen.colors("Wsr") };
pub const lump_tones = [levels][2]Color{ pen.colors("so"), pen.colors("Wu"), pen.colors("nk") };

/// a drop of its wax, as wide as `reach` each way, flatter or taller by `slant`
pub fn draw_drop(out: *ZombieShape, level: u2, reach: f64, slant: f64) void {
    const tones = &lump_tones[level - 1];
    var y: i32 = -3;
    while (y <= 3) : (y += 1) {
        var x: i32 = -3;
        while (x <= 3) : (x += 1) {
            const down = @as(f64, @floatFromInt(y)) * slant;
            if (trig.hypot(@floatFromInt(x), down) >= reach) continue;
            out.put(x, y, if (x + y < 0) tones[0] else tones[1]);
        }
    }
}

/// a tongue of fire, its foot at 0, 0
pub const Tongue = struct {
    high: f64,
    wide: f64,
    /// how far its tip goes aside, of its height
    leans: f64 = 0,
    /// frames it has burnt
    frame: u32,
    /// no two burn alike
    seed: u8 = 0,
    tones: *const [3]Color,
};

/// a belly, a neck that wanders, a lick that tears off its tip
pub fn draw_tongue(out: *ZombieShape, own: Tongue, at: [2]i32) void {
    const now: f64 = @floatFromInt(own.frame % 0x10000);
    const seed: f64 = @floatFromInt(own.seed);
    const flickers = 1 + 0.14 * trig.sin(now * 0.9 + seed) + 0.08 * trig.sin(now * 2.3 + seed * 3);
    const high = @max(2, own.high * flickers);
    const licks = high > 6 and (own.frame % 9 + own.seed * @as(u32, 5)) % 9 < 5;
    const torn = high * (0.74 + 0.08 * trig.sin(now * 0.7 + seed));
    const rows: usize = @intFromFloat(@ceil(high));
    for (0..rows) |row| {
        const y = at[1] - @as(i32, @intCast(row));
        const j: f64 = @floatFromInt(row);
        if (licks and j > torn and j < torn + 1.6) continue;
        const up = j / high;
        const half = own.wide * if (up < 0.3)
            trig.sin(@min(1, up * 2.6 + 0.35) * std.math.pi / 2.0)
        else
            number.power(0.75, 1 - (up - 0.3) / 0.7);
        const middle = own.leans * number.power(1.5, up) * high +
            trig.sin(now * 0.75 + up * 4.5 + seed) * up * own.wide * 0.55;
        var x = @floor(middle - half);
        while (x <= @ceil(middle + half)) : (x += 1) {
            const off = @abs(x - middle) / @max(0.4, half);
            if (off > 1.05) continue;
            const hottest = off < 0.55 and up < 0.5 and row > 0;
            const cooler = if (off < 0.8 and up < 0.8) own.tones[1] else own.tones[2];
            const column = at[0] + @as(i32, @intFromFloat(x));
            out.put(column, y, if (hottest) own.tones[0] else cooler);
        }
    }
}
