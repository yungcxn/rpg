//! look c, the loose thread: two lashes, then it is wound on and pulled, as a top is started

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const digger = @import("digger.zig");
const earth = @import("earth.zig");
const lance_chain = @import("lance_chain.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const frames = cyborg_ideas.frames;
const lash = "dr_lash";

const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 5 },
    .{ .move = lash, .frame = 0, .hold = 8, .go = -2 },
    .{ .move = lash, .frame = 1, .hold = 9, .go = 10, .out = .quart },
    .{ .move = lash, .frame = 2, .hold = 9, .go = 7, .out = .quart },
    .{ .move = lash, .frame = 3, .hold = 8, .go = -3, .out = .cubic },
    .{ .move = lash, .frame = 2, .hold = 6, .go = 4, .out = .quart },
    // held: he walks back and the thread winds itself on
    .{ .move = "dr_thrust", .frame = 7, .hold = 6, .go = -7 },
    .{ .move = "dr_thrust", .frame = 8, .hold = 6, .go = -7 },
    .{ .move = "dr_thrust", .frame = 7, .hold = 6, .go = -7 },
    .{ .move = "dr_thrust", .frame = 0, .hold = 6, .go = 2 },
    .{ .move = lash, .frame = 4, .hold = 14, .go = -13, .out = .quart },
    .{ .move = "idle", .hold = 50 },
};
const starts = blk: {
    var out: [keys.len]usize = undefined;
    for (&out, 0..) |*at, k| at.* = cyborg_ideas.start_of(&keys, k);
    break :blk out;
};
const caught = starts[5] + 3;
const pulled = starts[10] + 1;

// where they stand and how they are pulled off: searched over the same physics, every bump alone
const rows = [3][3][2]f64{
    .{ .{ 70, 0 }, .{ 121, -9 }, .{ whirl.away, 0 } },
    .{ .{ 70, 0 }, .{ 110, -9 }, .{ 143, -9 } },
    .{ .{ 70, 0 }, .{ 116, -5 }, .{ 149, -16 } },
};
const wild = [3][2]f64{ .{ 1.68, -0.57 }, .{ 0.42, -0.06 }, .{ 0.22, -0.04 } };

pub fn light(comptime level: usize) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            const poses = cyborg_ideas.plan(33, &keys);
            const layer = try kit.fresh(cast);
            var hows: [frames]digger.How = undefined;
            for (&hows, 0..) |*how, t| {
                const away = pulled + 20;
                const grown = if (since(t, starts[1])) |age| bit.grown(age) else 0;
                const off: f64 = if (t < caught) 0 else @min(1, float(t - caught + 1) / 8);
                const back: f64 = if (t < pulled) 0 else @min(1, float(t - pulled) / 7);
                const swung = t >= starts[2] and t < starts[4];
                const cast_out = t >= starts[5] and t < starts[6];
                how.* = .{ .aim = if (cast_out) -6 else null, .drill = .{
                    .look = .coil,
                    .level = level,
                    .turn = float(t) * (if (t >= caught and t < pulled) @as(f64, -0.7) else 0.45),
                    .out = if (t >= away) @max(0, 1 - float(t - away) / 6) else grown,
                    .apart = if (swung) 0.5 else off * (1 - back),
                } };
            }
            const reel = story(level);
            for (out, 0..) |c, t| try frame(c, layer, cast, &poses, &hows, &reel, t, level);
        }
    }.draw;
}

fn story(level: usize) whirl.Reel(3) {
    const n: u8 = @intCast(level + 1);
    const blows = [_]whirl.Blow{
        .{ .at = starts[2] + 2, .who = 0, .v = .{ 1.2, 0 } },
        .{ .at = starts[3] + 2, .who = 0, .v = .{ 1.2, 0 } },
        .{
            .at = pulled + 1,
            .who = 0,
            .v = wild[level],
            .stacks = n,
        },
        .{
            .at = if (level == 2) pulled + 1 else whirl.never,
            .who = 1,
            .v = .{ 0.97, -0.41 },
            .stacks = n,
        },
    };
    return whirl.run(3, .{ .foes = &rows[level], .blows = &blows });
}

fn frame(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    poses: []const kit.Pose,
    hows: []const digger.How,
    reel: *const whirl.Reel(3),
    t: usize,
    level: usize,
) !void {
    const y = ground - 9;
    const foes = reel.at[t];
    const arm = digger.arm_at(cast, poses, hows, t);
    const tied: usize = if (level == 2) 2 else 1;
    for ([_]usize{ starts[2], starts[3] }, 0..) |at, k| if (since(t, at + 2)) |age| {
        twist.pinwheel(c, layer, .{ reel.at[at + 2][0].x - 7, y - 2 }, age, .{
            .size = 12 + 2 * float(k),
            .seed = k,
            .way = if (k == 0) -1 else 1,
        });
    };
    if (since(t, pulled + 1)) |age| for (0..tied) |k| {
        twist.pinwheel(c, layer, .{ reel.at[pulled + 1][k].x, y }, age, .{
            .size = 14 + float(level),
            .ramp = twist.threads[level - k],
            .blades = 7,
            .seed = 6 + k,
            .way = if (k == 0) 1 else -1,
        });
    };
    winding(c, layer, foes, t, level, tied, .behind);
    try lance_chain.some(c, layer, cast, t, foes, .behind);
    if (t >= starts[5] and t < pulled + 5) {
        const fly = @min(1, float(t - starts[5] + 1) / 4);
        const spot = [2]f64{ foes[0].x - 9, y + 1 };
        const loose = t >= pulled;
        const end = if (loose)
            kit.mix(spot, arm.tip, @min(1, float(t - pulled + 1) / 5))
        else
            kit.mix(arm.tip, spot, fly);
        const tight = t + 6 >= pulled;
        twist.cord(layer, arm.tip, end, if (tight) 0 else 5 - 9 * (1 - fly), t, twist.amber);
        if (tied == 2 and !loose and t >= caught + 8) {
            const to = [2]f64{ foes[1].x - 8, y + foes[1].y };
            const way = @min(1, float(t - caught - 7) / 4);
            const from = [2]f64{ foes[0].x + 9, y };
            twist.cord(layer, from, kit.mix(from, to, way), if (tight) 0 else 3, t, twist.frost);
        }
        kit.lay(c, layer, .ink, 63);
    }
    for (0..2) |k| if (since(t, starts[2 + k])) |age| if (age > 0 and age < 8) {
        whip(c, layer, arm, poses[t].x + 5, age, k, level);
    };
    digger.him(c, layer, cast, poses, hows, t);
    try lance_chain.some(c, layer, cast, t, foes, .front);
    winding(c, layer, foes, t, level, tied, .front);
    for ([_]usize{ starts[2], starts[3] }, 0..) |at, k| if (since(t, at + 2)) |age| {
        twist.chips(c, .{ foes[0].x - 6, y - 2 }, age, level, if (k == 0) -70 else -20, k * 13);
        kit.clods(c, .{ poses[at].x - 5, ground }, age, k * 5, .{ .n = 4, .up = 1.8, .lean = -1 });
    };
    if (t >= caught and t < pulled) if (t % 6 < 3) {
        twist.chips(c, .{ foes[0].x + 6, y }, t % 6, @min(level, 1), -30, t / 6);
    };
    if (since(t, pulled + 1)) |age| {
        for (0..tied) |k| {
            const at = [2]f64{ reel.at[pulled + 1][k].x, y };
            twist.chips(c, at, age, if (k == 0) level else 1, -150, k * 23);
            if (level < 2) twist.chips(c, at, age, 0, -30, k * 29 + 5);
        }
        kit.clods(c, .{ poses[pulled].x, ground }, age, 40, .{ .n = 8, .up = 2.4, .lean = 1.6 });
        earth.dust(c, reel.at[pulled + 1][0].x, age, 2.8);
    }
    lance_chain.bumps(c, layer, reel.bumps[0..reel.count], t, level);
}

// while he holds, the thread lies on turn by turn: what is seen is what the foe will whirl
fn winding(
    c: Canvas,
    layer: Canvas,
    foes: [3]whirl.Body,
    t: usize,
    level: usize,
    tied: usize,
    side: twist.Side,
) void {
    if (t < caught or t > pulled) return;
    for (foes[0..tied], 0..) |foe, k| {
        const age = since(t, caught + k * 10) orelse continue;
        digger.wraps(layer, .{
            .x = foe.x,
            .y = foe.y,
            .turn = float(t) * 0.32,
            .struck = age,
            .stacks = @intCast(@min(level + 1, 1 + age / 7)),
        }, side);
    }
    kit.lay(c, layer, .ink, 63);
}

// the thread lashes out of the tip: up and over onto the foe, then down across it; at level 2 and 3
// its end is split into the other colours; it runs back into the tip
fn whip(
    c: Canvas,
    layer: Canvas,
    arm: digger.Arm,
    x: f64,
    age: usize,
    stroke: usize,
    level: usize,
) void {
    const now = float(age);
    const open = ([8]f64{ 0.35, 0.75, 1, 1, 1, 1, 1, 1 })[age];
    const kept = ([8]f64{ 1, 1, 1, 0.94, 0.8, 0.6, 0.38, 0.18 })[age];
    const middle = [2]f64{ x, ground - 10 };
    const from: f64 = if (stroke == 0) -150 else -80;
    const to: f64 = if (stroke == 0) 12 else 8;
    const aim = from + (to - from) * open;
    // it is drawn in while it is overhead, and longest as it cracks
    const long_way = (if (stroke == 0) @as(f64, 40) else 46) * (0.7 + 0.3 * open * open);
    const head = kit.polar(middle, aim, long_way);
    const bulge = [2]f64{ (arm.tip[0] + head[0]) / 2, (arm.tip[1] + head[1]) / 2 };
    const via = kit.polar(bulge, (if (stroke == 0) aim - 50 else aim - 70), 18 * open);
    var end = level;
    while (true) : (end -= 1) {
        // the odd ends leave the lash at two thirds and spread
        const spread = 6.5 * float(level - end) * (if (end % 2 == 0) @as(f64, 1) else -1);
        const root: f64 = if (end == level) 0 else 0.55;
        var u = root;
        while (u <= kept) : (u += 0.006) {
            const part = (u - root) / (1 - root);
            const p = kit.bend(arm.tip, via, head, u);
            const off = spread * part * part;
            const swell = @min(1, part * 2.2 + 0.3) * @min(1, (kept - u) * 5 + 0.15);
            const wide = (if (end == level) 5.2 - now * 0.4 else 2.6) * swell;
            const near = kit.bend(arm.tip, via, head, u + 0.01);
            const long = @max(0.001, std.math.hypot(near[0] - p[0], near[1] - p[1]));
            const nx = -(near[1] - p[1]) / long;
            const ny = (near[0] - p[0]) / long;
            var d: f64 = 0;
            while (d <= wide) : (d += 0.6) {
                const tone = twist.tier(d / @max(1, wide), &.{ 0.34, 0.7 });
                const e = off + d - wide / 2;
                const py = @min(ground + 1, p[1] + ny * e);
                layer.put(p[0] + nx * e, py, twist.threads[end][tone]);
            }
        }
        if (end == 0) break;
    }
    kit.lay(c, layer, .ink, 63);
    if (age >= 2 and age < 5) kit.click(c, head, age - 2, .snow);
}
