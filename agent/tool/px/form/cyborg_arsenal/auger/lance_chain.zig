//! look a, the lance: two thrusts, held it bores the foe on, the last goes through whole

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const digger = @import("digger.zig");
const earth = @import("earth.zig");
const lance_skins = @import("lance_skins.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const frames = cyborg_ideas.frames;
const thrust = "dr_thrust";
const lunges = [2]usize{ 2, 4 };
const bore = 5;
const steps = 5;
const gather = bore + steps;
const through = gather + 1;

fn keys_of(comptime level: usize) [through + (if (level == 0) 4 else 3)]kit.Key {
    var walked: [steps]kit.Key = undefined;
    for (&walked, 0..) |*key, k| key.* = .{
        .move = thrust,
        .frame = 7 + k % 2,
        .hold = 5,
        .go = 4,
    };
    return [_]kit.Key{
        .{ .move = "idle", .hold = 5 },
        .{ .move = thrust, .frame = 0, .hold = 8 },
        .{ .move = thrust, .frame = 1, .hold = 6, .go = 16, .out = .quart },
        .{ .move = thrust, .frame = 2, .hold = 4, .go = -4 },
        .{ .move = thrust, .frame = 3, .hold = 5, .go = 9, .out = .quart },
    } ++ walked ++ [_]kit.Key{
        .{ .move = thrust, .frame = 4, .hold = 8, .go = -7, .out = .cubic },
    } ++ (if (level == 0) [_]kit.Key{
        // off the ground, long, and down on the other foot with the bit in the foe
        .{ .move = thrust, .frame = 5, .hold = 4, .go = 14 },
        .{ .move = thrust, .frame = 3, .hold = 10, .go = 9, .out = .cubic },
        .{ .move = thrust, .frame = 2, .hold = 8, .go = -7 },
        .{ .move = "idle", .hold = 45 },
    } else [_]kit.Key{
        .{ .move = thrust, .frame = 5, .hold = 10, .go = ([3]f64{ 0, 50, 72 })[level] },
        .{ .move = thrust, .frame = 6, .hold = 10, .go = 13, .out = .cubic },
        .{ .move = "idle", .hold = 45 },
    });
}

const starts = blk: {
    const keys = keys_of(1);
    var out: [keys.len]usize = undefined;
    for (&out, 0..) |*at, k| at.* = cyborg_ideas.start_of(&keys, k);
    break :blk out;
};

fn start(index: usize) usize {
    return starts[index];
}

const rows = [3][3][2]f64{
    .{ .{ 64, 0 }, .{ 157, -21 }, .{ whirl.away, 0 } },
    .{ .{ 68, 0 }, .{ 61, -20 }, .{ whirl.away, 0 } },
    .{ .{ 62, 0 }, .{ 114, -2 }, .{ 137, 1 } },
};

pub fn light(
    comptime level: usize,
    comptime skin: lance_skins.Skin,
) fn (kit.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: kit.Cast, out: []Canvas) !void {
            const keys = comptime keys_of(level);
            const poses = cyborg_ideas.plan(if (level == 1) 26 else 24, &keys);
            const layer = try kit.fresh(cast);
            var hows: [frames]digger.How = undefined;
            for (&hows, 0..) |*how, t| {
                how.* = how_at(t, level);
                how.drill.skin = skin;
            }
            var tips: [frames]f64 = undefined;
            for (&tips, 0..) |*x, t| x.* = digger.arm_at(cast, &poses, &hows, t).tip[0];
            const reel = story(&poses, &tips, level);
            for (out, 0..) |c, t| {
                try frame(c, layer, cast, &poses, &hows, &tips, &reel, t, level);
            }
        }
    }.draw;
}

fn how_at(t: usize, level: usize) digger.How {
    const work = t >= start(2) and t < start(through) + 13;
    const back = start(through + 1) + 12;
    const born = if (since(t, start(1))) |age| bit.grown(age) else 0;
    const out = if (since(t, back)) |age| @max(0, 1 - float(age) / 6) else born;
    const flying = level > 0 and t >= start(through) and t < start(through + 1);
    const leaping = level == 0 and t >= start(through) and t < start(through) + 4;
    const hop: f64 = if (leaping) 2 else 0;
    return .{
        .drill = .{
            .level = level,
            .turn = float(t) * (if (work) @as(f64, 0.95) else 0.4),
            .out = out * piston(t),
            .heat = if (work) 1 else 0,
        },
        .stand = .{
            .lift = if (flying) 3 else hop,
            .flip = level > 0 and t >= start(through + 2),
        },
    };
}

fn piston(t: usize) f64 {
    var out: f64 = 1;
    for ([_]usize{ start(2), start(4), start(through) }) |at| out *= bit.shot(t, at);
    return out;
}

const Tale = whirl.Reel(3);

fn hit_frame(foe: usize, poses: []const kit.Pose, x: f64) usize {
    _ = foe;
    for (start(through)..start(through + 1) + 4) |t| if (poses[t].x + 22 > x - 6) return t;
    return whirl.never;
}

fn story(poses: []const kit.Pose, tips: *const [frames]f64, level: usize) Tale {
    var shove: [frames]?f64 = @splat(null);
    for (start(4) + 1..start(gather)) |t| shove[t] = tips[t];
    // level 1: the last blow carries it on
    if (level == 0) for (start(through) + 1..start(through) + 11) |t| {
        shove[t] = tips[t];
    };
    const last = start(through) + 1;
    var blows = [_]whirl.Blow{
        .{ .at = start(2) + 1, .who = 0, .v = .{ 1.5, 0 } },
        .{ .at = start(4) + 1, .who = 0, .v = .{ 0.6, 0 } },
        .{ .at = last + 10, .who = 0, .v = .{ 1.1, -0.35 }, .stacks = 1 },
        .{ .at = whirl.never, .who = 1, .v = .{ -1.1, -1.25 }, .up = 3, .stacks = 3 },
        .{ .at = whirl.never, .who = 2, .v = .{ -1.3, 0.2 }, .up = 3.2, .stacks = 3 },
    };
    if (level == 0) return whirl.run(3, .{ .foes = &rows[0], .blows = &blows, .shove = &shove });
    const lies = whirl.run(3, .{ .foes = &rows[level], .blows = blows[0..2], .shove = &shove });
    const met = lies.at[last];
    blows[2] = .{
        .at = hit_frame(0, poses, met[0].x),
        .who = 0,
        .v = if (level == 1) .{ -0.95, -0.55 } else .{ -1.9, -0.1 },
        .up = 3.2,
        .stacks = @intCast(level + 1),
    };
    if (level == 2) for (1..3) |k| {
        blows[2 + k].at = hit_frame(k, poses, met[k].x);
    };
    var him: [frames]?f64 = @splat(null);
    for (start(through + 1) + 6..frames) |t| him[t] = poses[t].x;
    return whirl.run(3, .{
        .foes = &rows[level],
        .blows = &blows,
        .shove = &shove,
        .him = &him,
    });
}

/// who is farther off is drawn first
pub fn sorted(comptime n: usize, foes: [n]whirl.Body) [n]usize {
    var order: [n]usize = undefined;
    for (&order, 0..) |*at, k| at.* = k;
    for (1..n) |i| {
        var j = i;
        while (j > 0 and foes[order[j]].y < foes[order[j - 1]].y) : (j -= 1) {
            std.mem.swap(usize, &order[j], &order[j - 1]);
        }
    }
    return order;
}

/// the foes farther off than him, then those before him
pub fn some(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    t: usize,
    foes: anytype,
    side: twist.Side,
) !void {
    for (sorted(foes.len, foes)) |k| {
        const foe = foes[k];
        // who is thrown up flies behind him: his head stays clear
        const back = foe.y <= 0.5 or foe.lift > 0;
        if (back != (side == .behind) or foe.x >= whirl.away) continue;
        try digger.small(c, layer, cast, t, foe);
    }
}

/// two shells that touch: a short turned star between them in the colour of the coil that is lost,
/// and that coil flies open and breaks
pub fn bumps(c: Canvas, layer: Canvas, list: []const whirl.Bump, t: usize, level: usize) void {
    for (list, 0..) |bump, k| if (since(t, bump.at)) |age| {
        const at = [2]f64{ bump.x, ground - 9 + bump.y };
        if (bump.spent) {
            const lost = twist.threads[@min(2, bump.left)];
            twist.broken(c, layer, .{ at[0], at[1] + 6 }, age, lost, k);
            twist.pinwheel(c, layer, at, age, .{
                .size = 10,
                .ramp = lost,
                .blades = 5,
                .seed = k,
                .way = if (k % 2 == 0) 1 else -1,
            });
        }
        twist.chips(c, at, age, if (bump.spent) level else 0, -90, k * 7);
    };
}

fn frame(
    c: Canvas,
    layer: Canvas,
    cast: kit.Cast,
    poses: []const kit.Pose,
    hows: []const digger.How,
    tips: *const [frames]f64,
    reel: *const Tale,
    t: usize,
    level: usize,
) !void {
    const pose = poses[t];
    const last = start(through);
    const foes = reel.at[t];
    const arm = digger.arm_at(cast, poses, hows, t);
    if (level > 0) if (since(t, last)) |age| furrow(c, poses[last].x, pose.x, age, level);
    // the blows lie behind the foe they hit
    for (lunges, 0..) |key, k| if (since(t, start(key) + 1)) |age| {
        const at = [2]f64{ tips[start(key) + 1] + 1, arm_y };
        twist.pinwheel(c, layer, at, age, .{ .size = 13 + 2 * float(k), .seed = k });
    };
    if (level > 0) {
        wake(c, layer, poses, t, level, .behind);
        for (0..3) |k| for (t -| 6..t + 1) |at| {
            const foe = reel.at[at][k];
            if (at < last or foe.struck != 0) continue;
            twist.pinwheel(c, layer, .{ foe.x, ground - 9 }, t - at, .{
                .size = 14,
                .ramp = twist.threads[@min(level, k + level - 1)],
                .blades = 7,
                .seed = k + 4,
            });
        };
    } else for ([_]usize{ 0, 10 }, [_]f64{ 13, 18 }) |late, size| {
        const age = since(t, last + late) orelse continue;
        const at = [2]f64{ tips[last + late] + 3, arm_y };
        twist.pinwheel(c, layer, at, age, .{ .size = size, .blades = 7, .seed = 9 + late });
    }
    try some(c, layer, cast, t, foes, .behind);
    for (0..3) |k| for (t -| 20..t + 1) |at| {
        const foe = reel.at[at][k];
        if (at < last + 1 or foe.struck != 0) continue;
        twist.chips(c, .{ foe.x, ground - 9 }, t - at, @min(level, 1), -100, k * 23);
    };
    digger.him(c, layer, cast, poses, hows, t);
    if (level > 0) wake(c, layer, poses, t, level, .front);
    try some(c, layer, cast, t, foes, .front);

    for (lunges, 0..) |key, k| if (since(t, start(key))) |age| {
        if (age < 5) around(c, layer, arm, t, float(age) / 5, level);
        if (age > 0) twist.chips(c, .{ tips[start(key) + 1], arm_y }, age - 1, level, -140, k * 13);
        kit.clods(c, .{ poses[start(key)].x - 4, ground }, age, k * 5, .{
            .n = 5,
            .up = 2,
            .lean = -1.4,
        });
    };
    // held: a bite every five frames, the earth goes out behind him
    if (t >= start(bore)) for (0..steps) |k| if (since(t, start(bore + k))) |age| {
        const at = start(bore + k);
        const spot = [2]f64{ tips[at] - 1, arm_y };
        twist.pinwheel(c, layer, .{ spot[0], spot[1] - 1 }, age, .{
            .size = 8,
            .blades = 5,
            .seed = k,
        });
        // forks only on the blows of his arm, here they would hide the foe
        twist.chips(c, spot, age, @min(level, 1), -128, k * 17 + 3);
        kit.clods(c, .{ poses[at].x + 4, ground }, age, k * 3, .{
            .n = 4,
            .up = 2.2,
            .lean = -1.8,
        });
        if (t < start(gather) and age < 5) around(c, layer, arm, t, 0.2, level);
    };
    if (since(t, last)) |age| {
        kit.clods(c, .{ poses[last].x - 6, ground }, age, 71, .{
            .n = 8,
            .up = 3,
            .lean = -1.8,
            .grass = true,
        });
        earth.dust(c, poses[last].x - 4, age, 2.6);
        if (level == 0) {
            if (age < 8) around(c, layer, arm, t, float(age) / 9, level);
            for (0..3) |k| if (since(age, 1 + k * 3)) |bite| {
                twist.chips(c, .{ tips[last + 2], arm_y }, bite, level, -130, k * 19);
            };
        }
    }
    if (level > 0) if (since(t, start(through + 1))) |age| {
        kit.clods(c, .{ poses[start(through + 1)].x + 8, ground }, age, 33, .{
            .n = 8,
            .up = 2.6,
            .lean = 1.4,
        });
        if (age < 12) earth.dust(c, pose.x + 4, age, 2.4);
        // the light he gathered on the way jumps off the tip as he brakes
        if (level == 2 and age > 2) twist.forks(c, arm.tip, age - 3, 3, 0, 5);
    };
    bumps(c, layer, reel.bumps[0..reel.count], t, level);
}

const arm_y = ground - 8;

// the thread leaves the metal and runs ahead of it
fn around(c: Canvas, layer: Canvas, arm: digger.Arm, t: usize, gone: f64, level: usize) void {
    const from = kit.polar(arm.hand, arm.aim, 6);
    const to = kit.polar(arm.tip, arm.aim, 7);
    for ([_]twist.Side{ .behind, .front }) |side| twist.helix(layer, .{
        .a = from,
        .b = to,
        .r0 = 8.5,
        .r1 = 2.5,
        .turns = 1.3,
        .phase = -float(t) * 1.2,
        .from = gone * 0.8,
        .thick = 2,
        .ramp = twist.threads[level],
    }, side);
    kit.lay(c, layer, .ink, 63);
}

// he is the drill: one thread wound round the way he flew, behind him only, eaten from its tail
fn wake(
    c: Canvas,
    layer: Canvas,
    poses: []const kit.Pose,
    t: usize,
    level: usize,
    side: twist.Side,
) void {
    const last = start(through);
    const age = since(t, last) orelse return;
    const life = 13;
    if (age > life) return;
    const from = poses[last].x - 12;
    const head = poses[@min(t, last + 10)].x - 5;
    const eaten = from + (head - from) * std.math.pow(f64, float(age) / life, 2);
    const tail = @max(eaten, head - 44);
    if (head < tail + 5) return;
    twist.helix(layer, .{
        .a = .{ from, ground - 10 },
        .b = .{ head, ground - 9 },
        .r0 = 9,
        .r1 = 6,
        .turns = (head - from) / 21,
        .phase = -float(t) * 0.7,
        .open = 0.55,
        .from = (tail - from) / (head - from),
        .thick = 3 - float(age) * 0.08,
        .ramp = twist.threads[level],
    }, side);
    kit.lay(c, layer, .ink, 63);
}

// the grass he flew over: pressed, scorched, and it cools
fn furrow(c: Canvas, from: f64, to: f64, age: usize, level: usize) void {
    if (age > 44) return;
    var x = from;
    while (x < to + 10) : (x += 1) {
        const n: usize = @intFromFloat(@max(0, x));
        const own = kit.noise(n / 3, 6);
        if (own * 44 < float(age) - 14) continue;
        const cool = float(age) - (x - from) / 8;
        const ramp = twist.threads[level];
        const tone = ([_]kit.Color{ ramp[0], ramp[1], .wine })[twist.tier(cool, &.{ 5, 9 })];
        c.put(x, ground + 1, if (own > 0.75 and cool > 9) .rust else tone);
        if (own > 0.4) c.put(x, ground + 2, .wine);
        if (own > 0.8) c.put(x, ground, .lime);
    }
}
