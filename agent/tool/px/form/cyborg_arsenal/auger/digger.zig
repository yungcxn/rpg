//! the actors of the drill's strips: he with the drill, foes that whirl, the big one that is turned

const std = @import("std");
const art = @import("art");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const FormRig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const auger_bit = @import("bit.zig");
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
    drill: auger_bit.Drill = .{ .floor = 63 },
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
    return .{ .hand = hand, .aim = aim, .tip = auger_bit.tip(hand, drill) };
}

pub fn him(
    c: Canvas,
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
        const turned = arm.aim - arm_at(cast, poses, hows, t - 1).aim;
        cyborg_drawn.drill_bit.sickle(c, twist.apart(c), arm.hand, drill, turned, ground);
    }
    if (has and behind) auger_bit.draw(c, arm.hand, drill);
    var stand = how.stand;
    stand.lift -= how.y;
    kit.figure(c, cast, poses[t], stand);
    if (has and !behind) auger_bit.draw(c, arm.hand, drill);
}

/// the coils of a stack under a foe
fn coils(c: Canvas, foe: whirl.Body, root: f64, side: twist.Side) void {
    // in the air it only tumbles
    if (foe.lift > 0) return;
    cyborg_drawn.coil.coils(c, twist.apart(c), .{
        .at = .{ foe.x, ground + foe.y },
        .stacks = foe.stacks,
        .turn = foe.turn,
        .wound = foe.wound,
        .stack_age = foe.stack_age,
        .root = root,
        .floor = 63,
    }, side);
}

/// what a whirling foe scores into the grass
pub fn scuff(c: Canvas, reel: anytype, t: usize) void {
    for (t -| 34..t) |at| for (reel.at[at], reel.at[at + 1]) |foe, next| {
        if (foe.stacks == 0 or foe.lift > 0 or next.lift > 0) continue;
        const from = [2]f64{ foe.x, ground + foe.y };
        const to = [2]f64{ next.x, ground + next.y };
        cyborg_drawn.coil.groove(c, from, to, t - at, at, foe.stacks);
    };
}

pub fn small(c: Canvas, layer: Canvas, cast: kit.Cast, t: usize, how: whirl.Body) !void {
    form_fx.shade(c, how.x, ground + 1 + how.y, @max(3, 7 - how.lift * 0.12));
    coils(c, how, 7.5, .behind);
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
    coils(c, how, 7.5, .front);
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
pub fn big(c: Canvas, cast: kit.Cast, t: usize, how: Big) !void {
    const body: whirl.Body = .{
        .x = how.x,
        .y = -2,
        .turn = how.coil,
        .stacks = how.stacks,
    };
    coils(c, body, 13, .behind);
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
    coils(c, body, 13, .front);
}
