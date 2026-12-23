//! what the spin does: handed on among four small foes; a big one is turned round instead

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const burrower = @import("burrower.zig");
const digger = @import("digger.zig");
const lance_chain = @import("lance_chain.zig");
const twist = @import("twist.zig");
const whirl = @import("whirl.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const frames = cyborg_ideas.frames;
const thrust = "dr_thrust";
const lunge = 10;

const spin_keys = [_]kit.Key{
    .{ .move = "idle", .hold = 3 },
    .{ .move = thrust, .frame = 0, .hold = 3, .go = -1 },
    .{ .move = thrust, .frame = 4, .hold = 4, .go = -1 },
    .{ .move = thrust, .frame = 1, .hold = 8, .go = 11, .out = .quart },
    // he springs back and lets them do the work
    .{ .move = thrust, .frame = 2, .hold = 7, .go = -13, .out = .cubic },
    .{ .move = "dr_brace", .frame = 3, .hold = 13, .go = -2 },
    .{ .move = thrust, .frame = 2, .hold = 52 },
    .{ .move = "idle", .hold = 42 },
};

// found by a search over the same steps the strip runs: each bump alone, nobody off the stage
const spread = [_][2]f64{
    .{ 56, 1 },
    .{ 88.5, -19.5 },
    .{ 111.5, -1 },
    .{ 150, -18.5 },
};
const sent = [2]f64{ 1.84, -0.72 };

pub fn hand_on(cast: kit.Cast, out: []Canvas) !void {
    const level = 2;
    const poses = cyborg_ideas.plan(25, &spin_keys);
    const layer = try kit.fresh(cast);
    var hows: [frames]digger.How = undefined;
    for (&hows, 0..) |*how, t| how.* = .{ .drill = .{
        .level = level,
        .turn = if (t < 26) float(t) * 0.9 else 23.4 + float(t - 26) * 0.35,
        .heat = if (t < 26) 1 else 0,
        .out = shown(t, 84) * bit.shot(t, lunge),
    } };
    const reel = whirl.run(4, .{
        .foes = &spread,
        .blows = &.{.{ .at = lunge + 1, .who = 0, .v = sent, .stacks = 3 }},
    });
    for (out, 0..) |c, t| {
        const foe = reel.at[lunge + 1][0];
        digger.scuff(c, &reel, t);
        if (since(t, lunge + 1)) |age| twist.pinwheel(c, layer, .{ foe.x, ground - 9 }, age, .{
            .size = 15,
            .ramp = twist.frost,
            .blades = 8,
        });
        try lance_chain.some(c, layer, cast, t, reel.at[t], .behind);
        digger.him(c, layer, cast, &poses, &hows, t);
        try lance_chain.some(c, layer, cast, t, reel.at[t], .front);
        if (since(t, lunge + 1)) |age| twist.chips(c, .{ foe.x, ground - 9 }, age, level, -120, 3);
        lance_chain.bumps(c, layer, reel.bumps[0..reel.count], t, level);
    }
}

const dive: burrower.Dive = .{ .from = 73, .under = 88, .out = 100, .high = 13 };
const bored = 23;
const pulled = 44;
const out_x = 104;
const big_x = 134;

const big_keys = [_]kit.Key{
    .{ .move = "idle", .hold = 4 },
    .{ .move = thrust, .frame = 0, .hold = 7, .go = -2 },
    .{ .move = thrust, .frame = 1, .hold = 5, .go = 11, .out = .quart },
    .{ .move = thrust, .frame = 4, .hold = 8, .go = -8, .out = .cubic },
    // he can not go through: the bit stands in its plate and turns it
    .{ .move = thrust, .frame = 5, .hold = 4, .go = 13 },
    .{ .move = thrust, .frame = 1, .hold = 16, .go = 2 },
    .{ .move = thrust, .frame = 6, .hold = 9, .go = -26, .out = .cubic },
    .{ .move = "idle", .hold = 20 },
} ++ burrower.dive_keys(12, 14, burrower.leap, burrower.knee) ++
    [_]kit.Key{.{ .move = "idle", .hold = 9 }};

fn below(age: usize) [2]f64 {
    return .{ 74 + (out_x - 74) * @min(1, float(age) / 12), 0 };
}

pub fn turned(cast: kit.Cast, out: []Canvas) !void {
    const level = 1;
    var poses = cyborg_ideas.plan(78, &big_keys);
    for (poses[dive.out..]) |*pose| pose.x = out_x;
    const layer = try kit.fresh(cast);
    var hows: [frames]digger.How = undefined;
    for (&hows, 0..) |*how, t| {
        how.* = burrower.how_at(&.{dive}, t, level);
        if (t >= dive.from) continue;
        how.free = false;
        how.drill.out = shown(t, 56) * bit.shot(t, 11) * bit.shot(t, 24);
    }
    const y = ground - 11;
    for (out, 0..) |c, t| {
        const arm = digger.arm_at(cast, &poses, &hows, t);
        var foe: digger.Big = .{
            .x = big_x,
            .flash = t == 12 or t == bored + 2 or t == dive.out + 1,
        };
        // two stacks, a quarter each; when they run out it turns back to him, stack by stack
        foe.quarters = quarter(t, bored + 3) + quarter(t, bored + 11) -
            quarter(t, 78) - quarter(t, 90) +
            quarter(t, dive.out + 1) + quarter(t, dive.out + 8);
        const first: u8 = if (t >= bored + 3 and t < 90) 1 else 0;
        const second: u8 = if (t >= bored + 11 and t < 78) 1 else 0;
        foe.stacks = if (t > dive.out) 2 else first + second;
        foe.coil = float(t) * 0.4;
        if (since(t, dive.out + 1)) |age| {
            foe.lean = 5 * @exp(-float(age) / 7) * @cos(float(age) * 0.5);
            foe.x += 7 * ease.out(.cubic, @min(1, float(age) / 9));
        }
        const bites = [_]usize{ 12, bored + 2, bored + 7, bored + 12, bored + 17 };
        for (bites, 0..) |at, k| if (since(t, at)) |age| {
            twist.pinwheel(c, layer, .{ big_x - 6, y }, age, .{
                .size = if (k == 0) 12 else 15,
                .ramp = twist.threads[k % 2],
                .seed = k,
                .blades = 7,
            });
        };
        burrower.trail(c, t, dive.under, dive.out, level, below);
        try burrower.burst(c, layer, out_x, since(t, dive.out), level, 0.8, .behind);
        try digger.big(c, layer, cast, t, foe);
        blast(c, layer, .{ big_x + 20, ground - 26 }, since(t, 62));
        burrower.dug(c, poses[dive.under - 1].x + 5, since(t, dive.under - 3), level);
        if (t >= dive.under and t < dive.out) {
            burrower.mound(c, layer, below(t - dive.under), t, level);
        }
        digger.him(c, layer, cast, &poses, &hows, t);
        if (t >= bored + 2 and t < pulled) {
            twist.chips(c, .{ big_x - 8, y }, (t - bored - 2) % 5, level, -140, t / 5);
        }
        if (since(t, 12)) |age| twist.chips(c, .{ big_x - 8, y }, age, level, -140, 2);
        if (since(t, pulled)) |age| {
            kit.clods(c, .{ arm.hand[0] - 8, ground }, @min(age, 40), 7, .{
                .n = 7,
                .up = 2,
                .lean = -1.6,
            });
        }
        try burrower.burst(c, layer, out_x, since(t, dive.out), level, 0.8, .front);
    }
}

fn shown(t: usize, away: usize) f64 {
    if (since(t, away)) |age| return @max(0, 1 - float(age) / 6);
    return if (since(t, 4)) |age| bit.grown(age) else 0;
}

fn quarter(t: usize, at: usize) f64 {
    const age = since(t, at) orelse return 0;
    return ease.out(.cubic, @min(1, float(age + 1) / 6));
}

// its own blow, blown the wrong way: three bent waves off the horn, away from him
fn blast(c: Canvas, layer: Canvas, at: [2]f64, age_or: ?usize) void {
    const age = age_or orelse return;
    if (age > 10) return;
    for (0..3) |k| if (since(age, k * 2)) |born| {
        if (born > 6) continue;
        const r = 4 + 3.4 * float(born);
        var a: f64 = -42;
        while (a <= 42) : (a += 3) {
            const p = kit.polar(at, a, r);
            const thick: f64 = if (@abs(a) < 26) 2 else 1;
            twist.blot(layer, p[0], p[1], thick, if (born < 3) .snow else .sand, 63);
        }
    };
    kit.lay(c, layer, .wine, 63);
}
