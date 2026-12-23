//! the actors of the drill's strips: he with the drill, foes that whirl, the big one that is turned

const std = @import("std");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");
const foe_views = @import("foe_views.zig");

const float = kit.float;
const ground = kit.ground;

// where the forearm points in each pose of auger.py
fn aim_of(pose: kit.Pose) f64 {
    const Table = struct { move: []const u8, aims: []const f64 };
    const tables = [_]Table{
        .{ .move = "dr_thrust", .aims = &.{ 162, 0, 6, -4, 168, 0, 0, 0, 0 } },
        .{ .move = "dr_brace", .aims = &.{ 0, 0, -14, 0 } },
        .{ .move = "dr_lash", .aims = &.{ 160, -62, 34, -120, -12 } },
        .{ .move = "dr_dive", .aims = &.{ -168, -75, 80, -86, -50, 4 } },
    };
    for (tables) |table| if (cyborg_ideas.is(pose.move, table.move)) return table.aims[pose.frame];
    return 20;
}

pub const How = struct {
    drill: bit.Drill = .{},
    stand: kit.Stand = .{},
    aim: ?f64 = null,
    // it goes back into the sleeve and out ahead, no turn between two poses
    snap: bool = false,
    gone: bool = false,
    // the bit may go into the ground
    free: bool = false,
    // toward the viewer on the ground plane
    y: f64 = 0,
};

pub const Arm = struct { hand: [2]f64, aim: f64, tip: [2]f64 };

fn aim_at(pose: kit.Pose, how: How) f64 {
    const aim = how.aim orelse aim_of(pose);
    return if (how.stand.flip) 180 - aim else aim;
}

/// where the drill sits: the ask of three frames in one, so that no turn is a jump
pub fn arm_at(cast: kit.Cast, poses: []const kit.Pose, hows: []const How, t: usize) Arm {
    var aim: f64 = 0;
    var n: f64 = 0;
    for (t -| 1..@min(poses.len, t + 2)) |at| {
        if (hows[at].gone or hows[at].stand.flip != hows[t].stand.flip) continue;
        // a thrust is no turn: the bit goes back into the sleeve and out ahead
        const thrust = hows[t].snap or cyborg_ideas.is(poses[t].move, "dr_thrust");
        if (thrust and @abs(aim_at(poses[at], hows[at]) - aim_at(poses[t], hows[t])) > 90) continue;
        aim += aim_at(poses[at], hows[at]);
        n += 1;
    }
    aim = if (n > 0) aim / n else aim_at(poses[t], hows[t]);
    var fist = kit.hand_of(cast, poses[t], hows[t].stand);
    // drawn back at the hip the fist hangs low, the bit is held clear of the grass
    if (!hows[t].free) fist[1] = @min(fist[1], ground - 9);
    fist[1] += hows[t].y;
    const hand = kit.polar(fist, aim, 5);
    var drill = hows[t].drill;
    drill.aim = aim;
    return .{ .hand = hand, .aim = aim, .tip = bit.tip(hand, drill) };
}

pub fn him(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    poses: []const kit.Pose,
    hows: []const How,
    t: usize,
) void {
    const how = hows[t];
    if (how.gone) return;
    const arm = arm_at(cast, poses, hows, t);
    var drill = how.drill;
    drill.aim = arm.aim;
    drill.floor = @min(drill.floor, how.stand.floor);
    const has = drill.out > 0.05;
    const behind = @cos(std.math.degreesToRadians(arm.aim)) < -0.2 and !how.stand.flip;
    if (has and t > 0 and !hows[t - 1].gone and hows[t - 1].drill.out > 0.5 and
        hows[t - 1].stand.flip == how.stand.flip)
    {
        sickle(c, layer, arm, arm_at(cast, poses, hows, t - 1).aim, drill);
    }
    if (has and behind) bit.draw(c, layer, arm.hand, drill);
    var stand = how.stand;
    stand.lift -= how.y;
    kit.figure(c, cast, poses[t], stand);
    if (has and !behind) bit.draw(c, layer, arm.hand, drill);
}

// a fast turn leaves the way of the tip: a sickle that opens toward the bit
fn sickle(c: Canvas, layer: Canvas, arm: Arm, before: f64, held: bit.Drill) void {
    const turned = arm.aim - before;
    if (@abs(turned) < 18) return;
    const long = bit.length(held.look) * held.out;
    const ramp = twist.threads[held.level];
    var u: f64 = 0;
    while (u <= 1) : (u += 0.015) {
        const wide = 1 + 8 * u;
        var r: f64 = long - wide;
        while (r <= long) : (r += 0.7) {
            const p = kit.polar(arm.hand, before + turned * u, r);
            const in = (long - r) / wide;
            const tone = twist.tier(in, &.{ 0.35, 0.7 });
            if (p[1] < ground) layer.put(p[0], p[1], ramp[tone]);
        }
    }
    kit.lay(c, layer, ramp[3], held.floor);
}

/// the coils of a stack, one flat above the other: a small foe stands on them as on a top and sinks
/// with each that is lost; the lowest is the last
pub fn coils(layer: Canvas, foe: whirl.Body, root: f64, side: twist.Side) void {
    // in the air it only tumbles
    if (foe.lift > 0) return;
    const foot = ground + 1 + foe.y;
    for (0..foe.stacks) |k| {
        const born = float(foe.wound -| k * 2);
        if (foe.wound < k * 2) continue;
        const old = std.math.clamp((float(foe.stack_age) - 40) / 20, 0, 1);
        const worn = if (k + 1 == foe.stacks) old else 0;
        const r = (root + 2.6 * float(k)) * (1 + 0.5 * @max(0, 1 - born / 4));
        const span = 5.7 * (1 - worn) * @min(1, (born + 1) / 4);
        const way = foe.turn * 1.35 + float(k) * 2.2;
        const x = foe.x + 0.4 * float(k) * @sin(foe.turn * 0.5);
        var s: f64 = 0;
        while (s < span) : (s += 0.04) {
            const a = way - s;
            if ((@sin(a) < 0) != (side == .behind)) continue;
            const part = s / span;
            const tone = twist.tier(part, &.{ 0.28, 0.7 });
            const y = foot - 2 - whirl.step * float(k) + @sin(a) * r * 0.26;
            const thick: f64 = if (part < 0.75 and side == .front) 2 else 1;
            twist.blot(layer, x + @cos(a) * r, y, thick, twist.threads[k][tone], 63);
        }
    }
}

/// thread wound round a foe that stands: a turn a stack, each its own height and colour
pub fn wraps(layer: Canvas, foe: whirl.Body, side: twist.Side) void {
    const foot = ground + foe.y - foe.lift;
    for (0..foe.stacks) |k| {
        const born = @min(1, float(foe.struck + 2) / 6);
        const old = std.math.clamp((float(foe.stack_age) - 44) / 16, 0, 1);
        const worn = if (k + 1 == foe.stacks) old else 0;
        const r = (15 - 2 * float(k)) * born;
        const span = (4.4 - 0.4 * float(k)) * (1 - worn);
        const way = foe.turn * 1.35 + float(k) * 2.2;
        var s: f64 = 0;
        while (s < span) : (s += 0.05) {
            const a = way - s;
            if ((@sin(a) < 0) != (side == .behind)) continue;
            const x = foe.x + @cos(a) * r;
            const y = foot - 3 - 6 * float(k) + @sin(a) * r * 0.3;
            const thin = 1 - s / span;
            const tone: usize = @intFromFloat(@min(3, (1 - thin) * 4.6));
            twist.blot(layer, x, y, 0.8 + 1.8 * thin, twist.threads[k][tone], 63);
        }
    }
}

/// what a whirling foe scores into the grass
pub fn scuff(c: Canvas, reel: anytype, t: usize) void {
    for (t -| 34..t) |at| for (reel.at[at], reel.at[at + 1]) |foe, next| {
        if (foe.stacks == 0 or foe.lift > 0 or next.lift > 0) continue;
        const age = t - at;
        const n: usize = @intFromFloat(@max(0, foe.x));
        if (kit.noise(n, at) * 34 < float(age) - 12) continue;
        const tone: kit.Color = if (age < 4) twist.threads[foe.stacks - 1][1] else .wine;
        const y = ground + 1;
        c.line(foe.x, y + foe.y, next.x, y + next.y, &.{tone});
        if (kit.noise(at, 3) > 0.7 and age > 5) c.put(foe.x, y - 1 + foe.y, .lime);
    };
}

pub fn small(c: Canvas, layer: Canvas, cast: kit.Cast, t: usize, how: whirl.Body) !void {
    form_fx.shade(c, how.x, ground + 1 + how.y, @max(3, 7 - how.lift * 0.12));
    coils(layer, how, 7.5, .behind);
    kit.lay(c, layer, .ink, 63);
    const flash = how.struck < 1;
    const high = how.lift + @round(how.perch);
    const dizzy: ?usize = if (how.dizzy > 0) 1 else null;
    if (how.lift > 0 and how.tumble != 0) {
        tumbled(c, layer, cast, how);
    } else if (how.rate > 0 or how.dizzy > 14) {
        const quarter: u2 = @intFromFloat(@mod(@round(how.turn / (kit.tau / 4.0)), 4));
        const lean = @round(1.4 * @sin(how.turn * 0.5)) * @min(1, how.rate * 2);
        switch (quarter) {
            0, 2 => try kit.crab(c, cast, t, how.x + lean, .{
                .lift = high - how.y,
                .hurt = if (how.rate > 0.3) 0 else null,
                .flip = quarter == 2,
                .flash = flash,
                .floor_shade = false,
            }),
            1, 3 => view(c, foe_views.crab[quarter / 2], how.x + lean, how.y - high, .{
                .flash = flash,
            }),
        }
    } else try kit.crab(c, cast, t, how.x, .{
        .lift = high - how.y,
        .hurt = if (how.struck < 8) how.struck / 4 else dizzy,
        .walk = if (how.walks) t / 4 else null,
        .flash = flash,
        .floor_shade = false,
    });
    coils(layer, how, 7.5, .front);
    kit.lay(c, layer, .ink, 63);
}

const Seen = struct { flash: bool = false, flip: bool = false, lean: f64 = 0 };

fn view(c: Canvas, rows: foe_views.View, x: f64, y: f64, how: Seen) void {
    for (rows, 0..) |row, j| for (0..row.len) |i| {
        const index = art.Grid.glyph_index(row[if (how.flip) row.len - 1 - i else i]) orelse 0;
        if (index == 0 or index == art.Grid.hole) continue;
        const high = float(rows.len - 1 - j);
        const at = @round(x) - 16 + float(i) + @round(how.lean * high / 24);
        const white = how.flash and index != @backingInt(kit.Color.ink);
        const tone = if (white) @backingInt(kit.Color.snow) else index;
        c.put_raw(at, @round(ground + y) - high, tone);
    };
}

// end over end in the air, turned by eighths so that its pixels stay whole
fn tumbled(c: Canvas, layer: Canvas, cast: kit.Cast, how: whirl.Body) void {
    const rows = cast.crab_hurt.frames[1];
    const middle = 8;
    const mid = @round(ground + how.y - how.lift - how.perch) - middle;
    const a = std.math.degreesToRadians(@round(how.tumble / 45) * 45);
    var dy: f64 = -20;
    while (dy <= 20) : (dy += 1) {
        var dx: f64 = -20;
        while (dx <= 20) : (dx += 1) {
            const i = 33 - @round(dx * @cos(a) + dy * @sin(a));
            const j = 27 - middle + @round(dy * @cos(a) - dx * @sin(a));
            if (i < 0 or i > 63 or j < 0 or j >= float(rows.len)) continue;
            const index = rows[@intFromFloat(j)][@intFromFloat(i)];
            if (index == 0 or index == art.Grid.hole) continue;
            const white = how.struck < 1 and index != @backingInt(kit.Color.ink);
            layer.put_raw(@round(how.x) + dx, mid + dy, if (white) 15 else index);
        }
    }
    kit.lay(c, layer, .ink, 63);
}

pub const Big = struct {
    x: f64,
    // quarters it has been turned from facing him
    quarters: f64 = 0,
    lean: f64 = 0,
    flash: bool = false,
    stacks: u8 = 0,
    coil: f64 = 0,
};

/// the big foe seen from any of its sides: left, before, right, and what lies between
pub fn big(c: Canvas, layer: Canvas, cast: kit.Cast, t: usize, how: Big) !void {
    const body: whirl.Body = .{
        .x = how.x,
        .y = -2,
        .turn = how.coil,
        .stacks = how.stacks,
    };
    coils(layer, body, 13, .behind);
    kit.lay(c, layer, .ink, 63);
    const eighth: usize = @intFromFloat(@round(@mod(how.quarters, 4) * 4));
    form_fx.shade(c, how.x, ground + 1, 9);
    const seen: Seen = .{ .flash = how.flash, .lean = how.lean };
    var turned = seen;
    turned.flip = true;
    const views = foe_views.banger;
    switch (eighth) {
        0, 16 => if (how.lean == 0) {
            try kit.banger(c, cast, t, how.x, .{ .flash = how.flash });
        } else view(c, views[3], how.x, 0, turned),
        1...3 => |k| view(c, views[4 - k], how.x, 0, turned),
        4 => view(c, views[0], how.x, 0, seen),
        5...7 => |k| view(c, views[k - 4], how.x, 0, seen),
        8...11 => |k| view(c, views[@max(3, k - 5)], how.x, 0, seen),
        12 => view(c, views[7], how.x, 0, seen),
        else => |k| view(c, views[18 - k + 1], how.x, 0, turned),
    }
    coils(layer, body, 13, .front);
    kit.lay(c, layer, .ink, 63);
}
