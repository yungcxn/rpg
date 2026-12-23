//! the glass on a big foe: a plate on its front, a bubble burst on it, one more batted at it

const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const bubbles = @import("bubbles.zig");
const blower_glass = @import("glass.zig");
const glass_foe = @import("glass_foe.zig");
const hot_cold = @import("hot_cold.zig");
const pipe_bat = @import("pipe_bat.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const Scene = blower_glass.Scene;

const keys = hot_cold.chain ++ [_]kit.Key{
    .{ .move = "gl_blow", .frame = 0, .hold = 8, .go = -9, .out = .cubic },
    .{ .move = "gl_blow", .frame = 4, .hold = 10, .go = 6, .out = .quart },
    .{ .move = "gl_blow", .frame = 5, .hold = 4, .go = -3 },
    .{ .move = "gl_far", .frame = 4, .hold = 5, .go = -17, .out = .cubic },
    .{ .move = "gl_far", .frame = 5, .hold = 4, .go = -4, .out = .cubic },
    .{ .move = "gl_bat", .frame = 1, .hold = 6, .go = 2 },
    .{ .move = "gl_bat", .frame = 2, .hold = 5, .go = -2 },
    .{ .move = "gl_bat", .frame = 3, .hold = 5, .go = 11, .out = .quart },
    .{ .move = "gl_bat", .frame = 4, .hold = 8, .go = 1 },
    .{ .move = "gl_lash", .frame = 0, .hold = 6, .go = -6, .out = .cubic },
    .{ .move = "idle", .hold = 12, .go = -2 },
};
const first = hot_cold.chain.len;
const bursts = cyborg_ideas.start_of(&keys, first + 1) + bubbles.meets_after;
const blown = cyborg_ideas.start_of(&keys, first + 5);
const free = cyborg_ideas.start_of(&keys, first + 6);
const strike = cyborg_ideas.start_of(&keys, first + 7);
const lands = strike + 6;

const plated = hot_cold.lash_at + 2;
const thicker = hot_cold.back_at + 2;
const struck = [_]glass_foe.Bang{
    .{ .at = plated, .soft = true },
    .{ .at = thicker, .soft = true },
    .{ .at = hot_cold.stab_at, .kneels = false },
    .{ .at = bursts },
    .{ .at = lands, .bows = true },
};

// it never stops coming: where it goes, from when to when
const Walk = struct { from: usize, to: usize, by: f64 };
const walks = [_]Walk{
    .{ .from = 0, .to = plated, .by = -18 },
    .{ .from = plated + 5, .to = thicker, .by = -9 },
    .{ .from = thicker + 5, .to = hot_cold.stab_at - 2, .by = -7 },
    .{ .from = bursts + 23, .to = lands, .by = -9 },
};
const blows = [_]Walk{
    .{ .from = plated, .to = plated + 5, .by = 2 },
    .{ .from = thicker, .to = thicker + 5, .by = 2 },
    .{ .from = hot_cold.stab_at, .to = hot_cold.stab_at + 8, .by = 13 },
    .{ .from = bursts, .to = bursts + 7, .by = 6 },
    .{ .from = lands, .to = lands + 7, .by = 6 },
};

fn stands(t: usize) struct { x: f64, walks: bool } {
    var x: f64 = 118;
    var on = false;
    for (walks) |walk| if (since(t, walk.from)) |age| {
        x += walk.by * @min(1, float(age) / float(walk.to - walk.from));
        on = on or t < walk.to;
    };
    for (blows) |blow| if (since(t, blow.from)) |age| {
        x += blow.by * ease.out(.cubic, @min(1, float(age + 1) / float(blow.to - blow.from)));
    };
    return .{ .x = x, .walks = on };
}

pub fn draw(cast: kit.Cast, out: []Canvas) anyerror!void {
    const poses = cyborg_ideas.plan(38, &keys);
    const take: hot_cold.Take = .of(2, &poses);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        var s = Scene.at(cast, c, layer, t, poses[t]);
        s.level = 2;
        try frame(s, take);
    }
}

fn frame(s: Scene, take: hot_cold.Take) !void {
    const t = s.t;
    const foe = stands(t);
    const x = @round(foe.x);
    const again = t >= thicker;
    const plate: ?glass_foe.Coat = if (t < plated or t >= hot_cold.stab_at) null else .{
        .layers = if (again) 2 else 1,
        .heat = blower_glass.cooling(t, if (again) thicker else plated, 14),
        .cracked = float(t -| (hot_cold.stab_at - 3)) / 3,
    };
    if (since(t, lands + 8)) |age| {
        // its horn comes down
        const horn = [2]f64{ x - 20, ground };
        kit.puff(s.c, horn[0] - 3, ground - 2, 4, age, 12, 3);
        kit.clods(s.c, horn, age, 4, .{
            .n = 5,
            .up = 2.4,
            .out = 1.3,
            .lean = -0.5,
            .grass = true,
        });
    }
    try glass_foe.heavy_stands(s, x, &struck, foe.walks, plate);
    if (since(t, hot_cold.back_at)) |age| if (age < 17) {
        hot_cold.second_lash(s, take, age, &.{stands(thicker).x - 8});
    };
    if (since(t, hot_cold.lash_at)) |age| if (age < 17) {
        hot_cold.first_lash(s, take, age, stands(plated).x - 6);
    };
    if (since(t, hot_cold.stab_at)) |age| if (age < 9) hot_cold.spike(s, age);
    if (t >= blown and t < lands) small_one(s, take.poses);
    const breathes = cyborg_ideas.is(s.pose.move, "gl_blow") and s.pose.frame == 0;
    if (breathes) s.breath();
    s.him(if (breathes) 2.7 + 0.17 * float(s.pose.age) else on_pipe(t), 1);
    s.drip(hot_cold.show_at, hot_cold.lash_at);
    if (since(t, hot_cold.stab_at)) |age| {
        const at = [2]f64{ stands(hot_cold.stab_at).x - 9, ground - 13 };
        hot_cold.struck_open(s, at, age, 4);
        blower_glass.shards(s, age, .{
            .at = at,
            .wall = 6,
            .n = 11,
            .aim = -78,
            .fan = 62,
            .force = 1.3,
            .seed = 2,
        });
    }
    bubbles.shell_burst(s, bursts, stands(@min(t, bursts)).x - 8);
    if (since(t, strike)) |age| {
        pipe_bat.swing(s, age);
        pipe_bat.touch(s, .{ s.tip[0] - 2, ground - 12 }, age, 1);
    }
    if (since(t, lands)) |age| on_shin(s, .{ stands(lands).x - 9, ground - 6 }, age);
}

// low, against its shin: the glass goes along the grass and it loses its footing
fn on_shin(s: Scene, spot: [2]f64, age: usize) void {
    bubbles.hot_burst(s, spot, age, 9, 12);
    blower_glass.shards(s, age, .{
        .at = spot,
        .wall = 5,
        .n = 9,
        .aim = -150,
        .fan = 42,
        .force = 1.5,
        .seed = 33,
        .hot = 7,
    });
}

fn on_pipe(t: usize) f64 {
    if (t < hot_cold.show_at + 2) return 0;
    if (t < hot_cold.lash_at) return 2.7;
    return if (t > hot_cold.unlash_at and t < hot_cold.back_at) 2 else 0;
}

fn small_one(s: Scene, poses: []const kit.Pose) void {
    const r = 7;
    if (s.t < free) {
        const now = 2 + (r - 2) * @min(1, float(s.t - blown + 1) / 6);
        const at = [2]f64{ s.tip[0] + now, s.tip[1] };
        return pipe_bat.ball(s, .{ .at = at, .r = now }, 1, s.tip);
    }
    const tip = Scene.at(s.cast, s.c, s.layer, free - 1, poses[free - 1]).tip;
    const spot = [2]f64{ tip[0] + r, @min(tip[1] + 1, ground - r) };
    const heat = blower_glass.cooling(s.t, free, 40);
    if (s.t <= strike) {
        const flat: f64 = if (s.t == strike) 0.78 else 1;
        return pipe_bat.ball(s, .{ .at = spot, .r = r, .flat = flat }, heat, null);
    }
    const u = float(s.t - strike) / float(lands - strike);
    const at = kit.mix(spot, .{ stands(lands).x - 13, ground - 8 }, u);
    pipe_bat.wake(s, at, r, at[0] - spot[0], heat);
    pipe_bat.ball(s, .{ .at = at, .r = r, .flat = 1.14 }, heat, null);
}
