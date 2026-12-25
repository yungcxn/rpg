//! each arm as he carries it at rest, small: drawn through a pen at one point and one angle

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("Scratch.zig");
const arm_band = @import("arm_band.zig");
const cyborg_ink = @import("ink.zig");
const fork_brass = @import("fork/brass.zig");
const shaft = @import("staff/shaft.zig");
const teeth = @import("fangs/teeth.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const polar = cyborg_ink.polar;
const bar = cyborg_ink.bar;

pub const Held = struct {
    at: [2]f64,
    // 0 ahead, -90 up the screen
    deg: f64,
    // from 0
    level: usize,
    // the iron's core: its heat from 0, null none; dead: spent, the arm has no life
    core: ?u2 = 0,
    dead: bool = false,
    // frames of the strips, two ticks each: what breathes or turns at rest
    t: usize,
    // 1 whole, less: drawn into the arm
    grown: f64 = 1,
    // seen along its side 1, from its edge 0
    broad: f64 = 1,
    floor: f64,
};

/// `glow`: a pen for what burns on it, whatever the hour
pub fn draw(pen: anytype, glow: anytype, scratch: *Scratch, arm: arm_band.Arm, held: Held) void {
    switch (arm) {
        .saber => saber(pen, glow, scratch, held),
        .buster => buster(pen, glow, scratch, held),
        .punch => punch(pen, scratch, held),
        .staff => staff(pen, scratch, held),
        .fangs => fang(pen, scratch, held),
        .iron => iron(pen, glow, scratch, held),
        .wheel => wheel(pen, scratch, held),
        .umbrella => umbrella(pen, scratch, held),
        .thrower => palm(pen, glow, scratch, held),
        .pipe => pipe(pen, glow, scratch, held),
        .drill => drill(pen, scratch, held),
        .fork => fork_brass.fork(pen, held.at, held.deg, .{
            .grown = held.grown,
            .floor = held.floor,
            .level = held.level + 1,
        }),
    }
}

const lights = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .pink, .red, .wine },
    .{ .snow, .lime, .navy, .ink },
};

fn saber(pen: anytype, glow: anytype, scratch: *Scratch, held: Held) void {
    const ramp = lights[held.level];
    const long = 17 * held.grown;
    const root = polar(held.at, held.deg, 3);
    shaft.blade(scratch, root, held.deg, .{
        .len = long,
        .half = &.{ 1.5 + 0.4 * float(held.level), 2 + 0.4 * float(held.level), 1.6, 0.5 },
        .ramp = &.{ ramp[1], ramp[0] },
    });
    scratch.lay(glow, ramp[3], held.floor);
    const back = polar(held.at, held.deg, -2);
    bar(pen, back, polar(held.at, held.deg, 2), 2, 2, &.{ .navy, .ink });
    const rim = polar(held.at, held.deg, 3);
    bar(pen, rim, rim, 3, 3, &.{ .sand, .orange });
}

const shell = [3]Color{ .peach, .pink, .purple };
const brass = [3]Color{ .sand, .orange, .rust };
const sparks = [3]Color{ .sky, .sand, .lime };

/// the mouth of the buster, a load stands before it
pub fn mouth_of(held: Held) [2]f64 {
    return polar(held.at, held.deg, 4 + 4 * held.grown);
}

fn buster(pen: anytype, glow: anytype, scratch: *Scratch, held: Held) void {
    const long = 4 + 4 * held.grown;
    const mouth = mouth_of(held);
    bar(scratch, polar(held.at, held.deg, -3), polar(held.at, held.deg, long - 2), 5, 6, &shell);
    bar(scratch, polar(held.at, held.deg, long - 2), mouth, 7, 7, &brass);
    scratch.lay(pen, .ink, held.floor);
    // the bore, a spark asleep in it
    const bore = polar(held.at, held.deg, long - 0.5);
    cyborg_ink.disc(pen, bore[0], bore[1], 1.6, .ink, 1);
    if (held.t % 48 < 24) glow.put(bore[0], bore[1], sparks[held.level]);
    const seam = polar(held.at, held.deg, 1);
    bar(glow, seam, polar(held.at, held.deg, 3), 1, 1, &.{sparks[held.level]});
}

fn punch(pen: anytype, scratch: *Scratch, held: Held) void {
    const size = 0.75 + 0.35 * held.grown;
    bar(scratch, polar(held.at, held.deg, -5), polar(held.at, held.deg, 0), 5, 7 * size, &shell);
    scratch.lay(pen, .ink, held.floor);
    const face = polar(held.at, held.deg, 6 * size);
    const steel: []const Color = &.{ .snow, .sky, .purple };
    bar(scratch, polar(held.at, held.deg, 1), face, 7 * size, 6.4 * size, steel);
    scratch.lay(pen, .ink, held.floor);
    for ([_]f64{ -1.6, 1.4 }) |lane| {
        const p = polar(face, held.deg + 90, lane * size);
        pen.put(p[0], p[1], .ink);
        const q = polar(p, held.deg, -1);
        pen.put(q[0], q[1], .purple);
    }
}

fn staff(pen: anytype, scratch: *Scratch, held: Held) void {
    const look: shaft.Look = .{ .level = held.level, .floor = held.floor };
    if (held.grown >= 1) {
        // his hand under its middle, so that its foot stands on the ground
        _ = shaft.locked(pen, scratch, held.at, held.deg, -7, look);
        return;
    }
    // the three pieces pushed into one
    const at = shaft.snap(held.deg);
    const a = shaft.tip(held.at, at, -4);
    const b = shaft.tip(held.at, at, 6);
    shaft.leaf(scratch, b, at, look, false);
    shaft.rod(scratch, a, b);
    for ([_]f64{ -4, 1, 6 }) |u| shaft.collar(scratch, shaft.tip(held.at, at, u), at, look);
    scratch.lay(pen, .ink, held.floor);
}

fn fang(pen: anytype, scratch: *Scratch, held: Held) void {
    const hook: f64 = if (trig.cos(std.math.degreesToRadians(held.deg)) < 0) -1 else 1;
    const look = teeth.looks[held.level];
    teeth.fang(scratch, held.at, held.deg, 0.85 * held.grown, hook, false, look);
    scratch.lay(pen, .ink, held.floor);
}

const heats = [4][3]Color{
    .{ .navy, .purple, .purple },
    .{ .wine, .red, .pink },
    .{ .red, .orange, .sand },
    .{ .orange, .sand, .snow },
};

fn iron(pen: anytype, glow: anytype, scratch: *Scratch, held: Held) void {
    const heat = heats[held.core orelse 0];
    const steel: []const Color = if (held.dead)
        &.{ .purple, .navy, .navy }
    else
        &.{ .pink, .purple, .navy };
    const long = 5 + 8 * held.grown;
    const lip = polar(held.at, held.deg, long);
    bar(scratch, polar(held.at, held.deg, 2), lip, 4, 4, steel);
    const plates = if (held.dead) steel else &shell;
    bar(scratch, polar(held.at, held.deg, -5), polar(held.at, held.deg, 5), 7, 6, plates);
    bar(scratch, polar(held.at, held.deg, long - 1), lip, 6, 6, &.{ .purple, .navy });
    scratch.lay(pen, .ink, held.floor);
    // the breech's window: the iron in it breathes
    const lit: usize = if (held.t % 60 < 34) 1 else 2;
    const window = [2][2]f64{ polar(held.at, held.deg, -2), polar(held.at, held.deg, 3) };
    bar(pen, window[0], window[1], 3, 3, &.{.ink});
    const core = held.core orelse return;
    bar(glow, window[0], polar(held.at, held.deg, float(core)), 1, 1, &.{heat[lit]});
    bar(glow, lip, lip, 2, 2, &.{heat[0]});
}

const teeth_tones = [3][2]Color{ .{ .sand, .orange }, .{ .pink, .red }, .{ .sky, .blue } };

// at rest it stands still in its fork, a notch a breath
fn wheel(pen: anytype, scratch: *Scratch, held: Held) void {
    const r = 3.4 + 2.2 * held.grown;
    const rx = @max(1.6, r * held.broad);
    const hub = polar(held.at, held.deg, 2 + 2 * held.broad);
    const count: f64 = ([3]f64{ 9, 8, 6 })[held.level];
    const each = std.math.tau / count;
    const turn = float(held.t / 24 % 9) * each / 3;
    const wide = @ceil(r + 3);
    var dy = -wide;
    while (dy <= wide) : (dy += 1) {
        var dx = -wide;
        while (dx <= wide) : (dx += 1) {
            const u = dx * r / rx;
            const d = trig.hypot(u, dy);
            const a = cyborg_ink.wrap(trig.atan2(dy, u) - turn, std.math.tau);
            const tooth = cyborg_ink.wrap(a, each) / each < 0.5;
            if (d > r + @as(f64, if (tooth) 1.9 else 0)) continue;
            const dark = dx + dy > r * 0.3;
            const spoke = cyborg_ink.wrap(a, std.math.tau / 5.0) * d < 1.5;
            const tone: Color = pick: {
                if (d > r) break :pick teeth_tones[held.level][@intFromBool(dark)];
                if (d > r - 1.7 and dx + dy < -r) break :pick .snow;
                if (d > r - 1.7) break :pick if (dark) .blue else .sky;
                if (d < 1.3) break :pick .sand;
                break :pick if (spoke) .sky else .navy;
            };
            scratch.put(@round(hub[0]) + dx, @round(hub[1]) + dy, tone);
        }
    }
    scratch.lay(pen, .ink, held.floor);
    bar(pen, held.at, hub, 2, 2, &.{ .sky, .navy });
    pen.put(hub[0], hub[1], .sand);
}

const hems = [3]Color{ .sky, .orange, .red };

fn umbrella(pen: anytype, scratch: *Scratch, held: Held) void {
    const long = 9 + 10 * held.grown;
    const hem = polar(held.at, held.deg, 4);
    bar(scratch, polar(held.at, held.deg, -3), hem, 1, 1, &.{.sand});
    bar(scratch, polar(held.at, held.deg, long - 1), polar(held.at, held.deg, long + 3), 1, 1, &.{
        .snow,
    });
    bar(scratch, hem, polar(held.at, held.deg, long), 5, 1, &.{ .peach, .pink, .purple });
    bar(scratch, hem, polar(held.at, held.deg, 5), 5, 5, &.{hems[held.level]});
    scratch.lay(pen, .ink, held.floor);
}

// its fingers down, open to the left; o: the light in its palm
const open_palm = [_][]const u8{
    "..ippp....",
    ".iipppk...",
    "ssiipppk..",
    "ssiooippk.",
    "sioooopkss",
    "ssioopkkps",
    "sskppkkk.s",
    "s.ss.ss..s",
    "s.is.is..i",
    "s..s..s...",
    "i..s..s...",
    "...i..i...",
};

fn palm(pen: anytype, glow: anytype, scratch: *Scratch, held: Held) void {
    const closed = held.t % 96 > 80;
    var light: [32][2]f64 = undefined;
    var light_count: usize = 0;
    const rows = if (held.grown < 1) open_palm[0..7] else open_palm[0..];
    const turned = std.math.degreesToRadians(held.deg - 90);
    const cos = trig.cos(turned);
    const sin = trig.sin(turned);
    var dy: f64 = -11;
    while (dy <= 11) : (dy += 1) {
        var dx: f64 = -11;
        while (dx <= 11) : (dx += 1) {
            const u = @round(dx * cos + dy * sin + 4.5);
            const v = @round(dy * cos - dx * sin + 4);
            if (u < 0 or v < 0 or u >= 10 or v >= float(rows.len)) continue;
            if (closed and v == float(rows.len - 1)) continue;
            const drawn = rows[@intFromFloat(v)][@intFromFloat(u)];
            const tone: Color = switch (drawn) {
                's' => .sand,
                'i' => .pink,
                'p' => .purple,
                'k' => .navy,
                'o' => sparks[held.level],
                else => continue,
            };
            const x = @round(held.at[0]) + dx;
            const y = @round(held.at[1]) + dy;
            scratch.put(x, y, tone);
            if (drawn != 'o' or light_count == light.len) continue;
            light[light_count] = .{ x, y };
            light_count += 1;
        }
    }
    scratch.lay(pen, .ink, held.floor);
    for (light[0..light_count]) |at| {
        if (at[1] <= held.floor) glow.put(at[0], at[1], sparks[held.level]);
    }
}

fn pipe(pen: anytype, glow: anytype, scratch: *Scratch, held: Held) void {
    const long = 8 + 11 * held.grown;
    const mouth = polar(held.at, held.deg, long);
    for (0..3) |k| {
        const from = polar(held.at, held.deg, -4 + (long + 4) / 3 * float(k));
        const to = polar(held.at, held.deg, -4 + (long + 4) / 3 * float(k + 1));
        const wide = 2 + 0.5 * float(k);
        bar(scratch, from, to, wide, wide + 0.4, &.{ .sky, .purple });
        bar(scratch, from, from, wide + 1, wide + 1, &.{.sand});
    }
    // the last of the melt, breathing in its mouth
    const warm = held.t % 72 < 40;
    const heat = heats[@min(2, held.level + 1)];
    const r = 2 + 0.4 * float(held.level);
    cyborg_ink.disc(scratch, mouth[0], mouth[1], r, heat[0], 1);
    scratch.lay(pen, .ink, held.floor);
    cyborg_ink.disc(glow, mouth[0], mouth[1], r, heat[0], 1);
    cyborg_ink.disc(glow, mouth[0], mouth[1], r - 1, if (warm) heat[1] else heat[2], 1);
}

const threads = [3][3]Color{
    .{ .snow, .sand, .orange },
    .{ .snow, .peach, .pink },
    .{ .snow, .sky, .blue },
};

fn drill(pen: anytype, scratch: *Scratch, held: Held) void {
    const long = 6 + 10 * held.grown;
    const a = std.math.degreesToRadians(held.deg);
    const cos = trig.cos(a);
    const sin = trig.sin(a);
    const wide = @ceil(long) + 6;
    const thread = threads[held.level];
    const turn = float(held.t % 96) / 96 * std.math.tau;
    const at = [2]f64{ @round(held.at[0]), @round(held.at[1]) };
    const lit_side: f64 = if (cos - sin > 0) -1 else 1;
    var dy = -wide;
    while (dy <= wide) : (dy += 1) {
        var dx = -wide;
        while (dx <= wide) : (dx += 1) {
            const u = dx * cos + dy * sin;
            const v = (dy * cos - dx * sin) * lit_side;
            if (u < -4 or u > long) continue;
            const tone: Color = pick: {
                if (u < 1) {
                    if (@abs(v) > 3) continue;
                    const lane = @as(usize, @intFromBool(v >= -1)) + @intFromBool(v >= 1.5);
                    break :pick if (u < -2) shell[lane] else brass[lane];
                }
                const part = (u - 1) / (long - 1);
                const half = 4.3 * @sqrt(1 - part) + 0.3;
                if (@abs(v) > half) continue;
                if (part > 0.88) break :pick .snow;
                const round = std.math.clamp(v / (half + 0.6), -1, 1);
                const phase = cyborg_ink.wrap(part * 9.5 - turn - round * 1.3, std.math.tau);
                if (phase < 1.7) break :pick thread[@intFromFloat(phase / 0.6)];
                break :pick if (v < -half * 0.3) .blue else .navy;
            };
            scratch.put(at[0] + dx, at[1] + dy, tone);
        }
    }
    scratch.lay(pen, .ink, held.floor);
}

test "at rest: every arm draws at every level, whole and drawn in, nothing under the floor" {
    const t = std.testing;
    const Tally = struct {
        count: usize = 0,
        low: f64 = 0,
        pub fn put(tally: *@This(), _: f64, y: f64, _: Color) void {
            tally.count += 1;
            tally.low = @max(tally.low, @round(y));
        }
        pub fn kept(_: *@This(), _: f64, _: f64, _: f64) bool {
            return true;
        }
    };
    for (std.enums.values(arm_band.Arm)) |arm| for (0..3) |level| {
        for ([_]f64{ 0.1, 1 }) |grown| for ([_]f64{ -140, -76, 20, 90 }) |deg| {
            var scratch: Scratch = undefined;
            scratch.begin(.{ 0, 0 }, .{ 112, 96 });
            var tally: Tally = .{};
            const held: Held = .{
                .at = .{ 56, 50 },
                .deg = deg,
                .level = level,
                .t = 40,
                .grown = grown,
                .floor = 54,
            };
            draw(&tally, &tally, &scratch, arm, held);
            try t.expect(tally.count > 0 or arm == .fangs or arm == .fork);
            if (deg < 0) try t.expect(tally.low <= 56);
        };
    };
}
