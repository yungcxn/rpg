//! the blade smeared along its own swing, from the fist to the tip; it hangs on as the moon

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const impact = @import("impact.zig");
const curve = @import("curve.zig");

const float = cyborg_ink.float;
const Color = palette.Color;

pub const Swing = struct {
    // his fist, the middle of the swing
    hand: [2]f64,
    // degrees, from where the blade came to where it is
    from: f64,
    to: f64,
    // px from the fist to the rim
    reach: f64,
    // px the moon is wide where it is fattest
    thick: f64,
    // before him on the grass a round swing is seen this flat
    flat: f64 = 0.3,
    // and this tall over him
    rise: f64 = 1,
    // and this wide: a wheel seen from the front or behind is a slim round
    slim: f64 = 1,
    // px from its middle the light begins: a swing round his body leaves him free
    root: f64 = 4,
    side: Side = .all,
    // 0: the blade still moves, one body from the fist to the tip
    age: usize,
    // the last bite has let it go: at 0 it is a moon already
    gone: bool = false,
    life: usize,
    // the share of the swing already gone at its tail
    tail: f64 = 0,
    // the blade is stuck and the light hangs on it: frames since the last bite
    held: ?usize = null,
    // only its first horn: too short a piece for more
    single: bool = false,
    // a wide one costs a row a sprite for each tone: fewer of them, or it is thinned to blocks
    // two horns, the second in one tone, once it is let go the first alone
    spare: bool = false,
    // each tone costs a row a sprite where a horn stands upright: there they run out
    tapers: bool = false,
    seed: usize = 1,
};

pub const Side = enum { all, front, back, left, right };

// one horn of it: how far out it runs (a share of the reach) at its tail and at the blade, where
// it starts along the swing, how wide it is
const Horn = struct { tail: f64, front: f64, starts: f64 = 0, wide: f64 = 1 };

// by level: one | a second one crosses it | a claw of three
const horns = [3][]const Horn{
    &.{.{ .tail = 1, .front = 1 }},
    &.{
        .{ .tail = 1, .front = 1 },
        .{ .tail = 1.26, .front = 0.84, .starts = 0.16, .wide = 0.5 },
    },
    &.{
        .{ .tail = 1.08, .front = 1 },
        .{ .tail = 0.82, .front = 0.86, .starts = 0.2, .wide = 0.62 },
        .{ .tail = 0.56, .front = 0.74, .starts = 0.38, .wide = 0.5 },
    },
};

const belly = 0.66;

const width_steps = 512;
const widths = made: {
    @setEvalBranchQuota(4_000_000);
    var out: [width_steps + 1]f64 = undefined;
    for (&out, 0..) |*to, i| {
        const share = @as(f64, i) / width_steps;
        const past = 0.5 + (share - belly) / (1 - belly) / 2;
        const u = if (share < belly) share / belly / 2 else past;
        to.* = std.math.pow(f64, @max(0, @sin(u * std.math.pi)), 1.1);
    }
    break :made out;
};

fn width(share: f64) f64 {
    const at = share * width_steps;
    const low: usize = @intFromFloat(@min(width_steps - 1, at));
    return widths[low] + (widths[low + 1] - widths[low]) * (at - float(low));
}

// the px of a row that are looked at together
const lanes = 4;

fn all(value: f64) @Vector(lanes, f64) {
    return @splat(value);
}

/// on a layer others draw on too: its edge comes when that one is laid; nothing under `lowest`
pub fn paint(layer: anytype, level: usize, swing: Swing, lowest: f64) void {
    if (swing.age >= swing.life) return;
    const light: Light = .of(level, swing);
    // no horn runs further out, none lies further in than this
    const outer = swing.reach * outermost + 1;
    const inner = hollow_of(level, swing);
    const sector: Sector = .of(swing);
    var y = @floor(@max(-outer, -outer * swing.rise) + swing.hand[1]);
    const low = @min(lowest, swing.hand[1] + outer * swing.flat);
    while (y <= low) : (y += 1) {
        const dy = y - swing.hand[1];
        switch (swing.side) {
            .all, .left, .right => {},
            .front => if (dy < 0) continue,
            .back => if (dy >= 0) continue,
        }
        const high = dy / if (dy > 0) swing.flat else swing.rise;
        const room = outer * outer - high * high;
        if (room <= 0) continue;
        const wide = @sqrt(room) * swing.slim;
        const hollow = @sqrt(@max(0, inner * inner - high * high)) * swing.slim;
        const left = @floor(swing.hand[0] - wide);
        const right = swing.hand[0] + wide;
        if (hollow < 2 * lanes) {
            light.row(layer, &sector, y, high, left, right);
        } else {
            light.row(layer, &sector, y, high, left, swing.hand[0] - hollow);
            const after = @floor(swing.hand[0] + hollow);
            light.row(layer, &sector, y, high, after, right);
        }
    }
}

const outermost = 1.26;

// what the swing passes over, without an angle: `wide` more than half a round
const Sector = struct {
    from: [2]f64,
    to: [2]f64,
    way: f64,
    wide: bool,

    // so near to its edge the angle says it
    const near = 0.01;

    fn of(swing: Swing) Sector {
        return .{
            .from = cyborg_ink.polar(.{ 0, 0 }, swing.from, 1),
            .to = cyborg_ink.polar(.{ 0, 0 }, swing.to, 1),
            .way = if (swing.to < swing.from) -1 else 1,
            .wide = @abs(swing.to - swing.from) > 180,
        };
    }

    fn over(
        sector: *const Sector,
        x: @Vector(lanes, f64),
        y: @Vector(lanes, f64),
    ) @Vector(lanes, bool) {
        const way = all(sector.way);
        const after = (all(sector.from[0]) * y - all(sector.from[1]) * x) * way;
        const before = (x * all(sector.to[1]) - y * all(sector.to[0])) * way;
        const begun = after >= all(-near);
        const left = before >= all(-near);
        return if (sector.wide) begun | left else begun & left;
    }
};

// nothing is lit nearer to his hand than this, 0: up to it
fn hollow_of(level: usize, swing: Swing) f64 {
    if (moves_on(swing)) return 0;
    var out = swing.reach;
    for (horns[level]) |horn| {
        out = @min(out, swing.reach * @min(horn.tail, horn.front) - swing.thick * horn.wide);
    }
    return @max(0, out - 0.01);
}

fn moves_on(swing: Swing) bool {
    return swing.age == 0 and swing.held == null and !swing.gone;
}

// atan2 in degrees, to a hundred thousandth of one
fn degrees(y: @Vector(lanes, f64), x: @Vector(lanes, f64)) @Vector(lanes, f64) {
    const flat = @abs(x);
    const tall = @abs(y);
    const long = @max(@max(flat, tall), all(1e-9));
    const part = @min(flat, tall) / long;
    const square = part * part;
    var sum = all(0.0028662257);
    for ([_]f64{
        -0.0161657367, 0.0429096138, -0.0752896400, 0.1065626393,
        -0.1420889944, 0.1999355085, -0.3333314528, 1,
    }) |by| sum = sum * square + all(by);
    var out = sum * part * all(std.math.deg_per_rad);
    out = @select(f64, tall > flat, all(90) - out, out);
    out = @select(f64, x < all(0), all(180) - out, out);
    return @select(f64, y < all(0), -out, out);
}

// what is the same for every px of a swing
const Light = struct {
    swing: Swing,
    ramp: [4]Color,
    old: f64,
    dimmed: f64,
    eaten: f64,
    moves: bool,
    // in one tone but for its rim
    bursts: bool,
    way: f64,
    // 1 over the degrees it goes
    per: f64,
    own: [3]Lane,
    count: usize,

    const Lane = struct { starts: f64, begins: f64, per: f64, tail: f64, goes: f64, thick: f64 };

    fn of(level: usize, swing: Swing) Light {
        const old = float(swing.age) / float(@max(1, swing.life - 1));
        const span = swing.to - swing.from;
        // it is eaten from the tail, slow at first
        const eaten = swing.tail + if (swing.age < 2) 0 else (1 - swing.tail) * old * old;
        const flies = swing.spare and swing.gone;
        const most = if (swing.spare) @min(2, horns[level].len) else horns[level].len;
        var out: Light = .{
            .swing = swing,
            .ramp = impact.ramps[level],
            .old = old,
            // each bite lights it again
            .dimmed = if (swing.held) |held| 0.2 * float(@min(held, 3)) else old,
            .eaten = eaten,
            .moves = moves_on(swing),
            .bursts = flies and swing.age < 2,
            .way = if (span < 0) -1 else 1,
            .per = 1 / @abs(span),
            .own = undefined,
            .count = if (swing.single or flies) 1 else most,
        };
        for (horns[level][0..out.count], out.own[0..out.count]) |horn, *own| own.* = .{
            .starts = horn.starts,
            .begins = @max(horn.starts, eaten),
            .per = 1 / (1 - horn.starts),
            .tail = swing.reach * horn.tail,
            .goes = swing.reach * (horn.front - horn.tail),
            .thick = swing.thick * horn.wide,
        };
        return out;
    }

    // the px of a row from `left` to `right`, `high` over the middle of the round
    fn row(
        light: *const Light,
        layer: anytype,
        sector: *const Sector,
        y: f64,
        high: f64,
        left: f64,
        right: f64,
    ) void {
        const swing = &light.swing;
        const slim = all(1 / swing.slim);
        var x = left;
        while (x <= right) : (x += lanes) {
            const at = all(x) + @Vector(lanes, f64){ 0, 1, 2, 3 };
            const off = at - all(swing.hand[0]);
            const seen: @Vector(lanes, bool) = switch (swing.side) {
                .all, .front, .back => @splat(true),
                .left => off < all(0),
                .right => off >= all(0),
            };
            const dx = off * slim;
            const lit = seen & sector.over(dx, all(high)) & (at <= all(right));
            if (!@reduce(.Or, lit)) continue;
            const far = @sqrt(dx * dx + all(high * high));
            const turned = (degrees(all(high), dx) - all(swing.from)) * all(light.way) + all(20);
            const along = turned - @floor(turned * all(1.0 / 360.0)) * all(360) - all(20);
            const shares: [lanes]f64 = along * all(light.per);
            const wide: [lanes]f64 = far;
            const shown: [lanes]bool = lit;
            const across: [lanes]f64 = dx;
            for (shares, wide, across, shown, 0..) |share, reach, aside, here, lane| {
                if (!here or share < 0 or share > 1) continue;
                const lean = if (swing.tapers) upright(aside, reach) else 0;
                layer.put(x + float(lane), y, light.tone(share, reach, lean) orelse continue);
            }
        }
    }

    fn tone(light: *const Light, share: f64, far: f64, lean: f64) ?Color {
        const swing = &light.swing;
        var found: ?Color = null;
        for (light.own[0..light.count], 0..) |*lane, nth| {
            if (share < lane.begins) continue;
            const own = (share - lane.starts) * lane.per;
            const rim = lane.tail + lane.goes * own;
            const deep = rim - far;
            if (deep < 0 or (!light.moves and deep > lane.thick)) continue;
            var wide = lane.thick * width(own);
            // the eaten end is a point again
            if (light.eaten > 0) wide = @min(wide, (share - light.eaten) * swing.reach * 1.1);
            if (light.moves) wide = @max(wide, (rim - swing.root) * curve.Of(1.8).of(own));
            if (wide < 0.8 or deep > wide) continue;
            const lit = if (light.moves)
                moving(light.ramp, swing, own, deep)
            else
                hung(light.ramp, light.dimmed, deep, wide, lean, nth > 0);
            const rims = deep < 1 or deep < wide * (0.62 - 0.3 * light.old);
            const white = if (nth > 0) light.moves else rims;
            const plain = light.ramp[@intFromBool(!white)];
            const shown = if (swing.spare and (nth > 0 or light.bursts)) plain else lit;
            if (shown == light.ramp[0]) return shown;
            found = found orelse shown;
        }
        return found;
    }
};

// 0: it lies as far as it stands, 1: it stands
fn upright(across: f64, far: f64) f64 {
    return std.math.clamp((@abs(across) / @max(1, far) - 0.55) / 0.3, 0, 1);
}

// streaks that lie along the swing, each fades out behind the blade at its own place
fn moving(ramp: [4]Color, swing: *const Swing, own: f64, deep: f64) Color {
    if (deep < 1.2) return ramp[0];
    const lane: usize = @intFromFloat(deep / 1.5);
    const reaches = 0.3 + 0.5 * cyborg_ink.noise(lane + swing.seed, 9);
    if (own > reaches + 0.25) return ramp[0];
    return if (own > reaches) ramp[1] else ramp[2];
}

// `lean`: how upright it stands, its tones run out there: two are left of the first horn, of one
// behind it the one it has most of
fn hung(ramp: [4]Color, old: f64, deep: f64, wide: f64, lean: f64, behind: bool) Color {
    const lit = @max(0, 0.62 - 0.8 * old);
    const rim = if (behind) 1 - lean else 1;
    if (deep < rim or deep < wide * lit * rim) return ramp[0];
    const cold = behind and lit < 0.36;
    const second = if (cold) (lit + 0.36) * (1 - lean) else lit + 0.36 + lean;
    return if (deep < wide * second) ramp[1] else ramp[2];
}
