//! the drop hammer: a tall head on a thin arm; its heavy goes straight up and comes down ahead

const Canvas = @import("../../Canvas.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const dead_arm = @import("dead_arm.zig");
const iron_fire = @import("iron_fire.zig");
const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const Fx = kicked.Fx;
const float = hot_iron.float;
const ground = hot_iron.ground;

const shank: hot_iron.Stamp = .{ .pivot = .{ 4, 5 }, .rows = &.{
    ".......yyo.",
    ".......kpn.",
    ".......kpn.",
    "..kkk..kpn.",
    "kkpppkkppn.",
    "ypppppppnn.",
    "onnnnnnpnn.",
    "..nnn..pnn.",
    ".......pnn.",
    ".......nnn.",
    ".......yoo.",
} };

// two straps of iron across it: a block, never a ball
const block: hot_iron.Stamp = .{ .pivot = .{ 3.5, 3 }, .rows = &.{
    "22222222",
    "nnpnnnnn",
    "21111110",
    "21111110",
    "nnpnnnnn",
    "11111000",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = block,
    .muzzle = .{ 11, 0 },
    .flare = flare,
    .strike = strike,
};

/// the head snaps back at a shot; the block stands a px farther out for each step of heat
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    const slam: f64 = if (how.shot < 8) ([8]f64{ 4, 4, 3, 3, 2, 2, 1, 1 })[how.shot] else 0;
    const at = hot_iron.local(hand.at, hand.deg, -slam, 0);
    if (how.heat != null) {
        const out = 2 + float(heat) + how.load * 2;
        var v: f64 = -3;
        while (v <= 3) : (v += 1) {
            var u: f64 = 0;
            while (u < out) : (u += 1) {
                const p = hot_iron.local(at, hand.deg, 6 + u, v);
                const inside: usize = if (v > 1) 0 else 1;
                pen.layer.put(p[0], p[1], ramp[if (u + 1 >= out) 2 else inside]);
            }
        }
        kit.lay(pen.c, pen.layer, if (heat == 3) .red else .ink, ground + 2);
    }
    shank.put(pen, at, hand.deg, ramp, .ink);
    // slits in the head: one glows for each step
    for (0..3) |k| {
        const p = hot_iron.local(at, hand.deg, 4, ([3]f64{ 0, -3, 3 })[k]);
        const lit = how.heat != null and k < heat;
        pen.layer.put(p[0], p[1], if (lit) ramp[2] else .ink);
    }
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
    if (heat > 1) hot_iron.smoke(pen.c, hot_iron.local(at, hand.deg, 6, -5), pen.t, 0.5);
}

/// pressed out flat along the face of the head, up and down, and a short push ahead
fn flare(pen: Pen, fx: Fx) void {
    const s = 10 + 5 * float(fx.heat);
    if (fx.age < 5) kit.glow(pen.c, fx.at[0] + 4, s * 1.5, hot_iron.light(fx.heat));
    iron_fire.tongue(pen, fx.at, fx.aim - 78, fx.age, s * 0.95, fx.heat, fx.seed + 3);
    iron_fire.tongue(pen, fx.at, fx.aim + 78, fx.age, s * 0.8, fx.heat, fx.seed + 5);
    iron_fire.tongue(pen, fx.at, fx.aim, fx.age, s, fx.heat, fx.seed);
}

/// a flat blow: the fire is pressed up and down against the foe, tall and thin
fn strike(pen: Pen, fx: Fx) void {
    const s = fx.size * (0.8 + 0.28 * float(fx.heat));
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.7, hot_iron.light(fx.heat));
    iron_fire.boom(pen, fx.at, fx.age, .{
        .size = s,
        .heat = fx.heat,
        .seed = fx.seed,
        .aim = -90,
        .flat = 1,
    });
    kit.sparks(pen.c, fx.at, fx.age, fx.seed, .{
        .n = 6 + 3 * fx.heat,
        .aim = if (fx.seed % 2 == 0) -80 else -110,
        .fan = 30,
        .speed = 4 + float(fx.heat),
    });
}

const first = [3]f64{ 42, 36, 32 };
const each = 29;

/// up with it, he is driven into the earth; then it falls ahead, once a step of heat, each time a
/// step farther on
pub fn falls(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    var s: kicked.Scene = .init(cast, machine, level, 36, level);
    for (0..level) |k| _ = s.foe(36 + first[level - 1] + each * float(k) + 14, false);
    const t = goes_up(&s, level);
    for (0..level) |k| if (k == 0) s.foes[k].hits.add(t + 3);
    // held, its shadow comes out from under him as far as he steers it
    const held: usize = if (level == 1) 0 else 14;
    const down = t + 20 + held;
    const x = s.x + first[level - 1];
    s.add(.{
        .t = t + 4,
        .at = .{ if (held > 0) s.x + 8 else x, x },
        .heat = level,
        .aim = float(held),
        .size = float(down - t - 4),
        .life = down - t - 4,
        .under = true,
        .draw = steered,
    });
    var hit = down;
    // they come on while it hangs over them
    for (0..level) |k| s.foes[k].goes(t + 12, down - 1, x + each * float(k) + 4);
    for (0..level) |k| {
        const at = x + each * float(k);
        lands(&s, hit, at, level, k, 0);
        s.foes[k].thrown(hit, 14, 34 - 4 * float(k), 26);
        const next = hit + 12 - k;
        if (k + 1 < level) hops(&s, hit, next, at, at + each, level);
        if (k + 1 < level) hit = next;
    }
    waits(&s, t, hit);
    return s.play(out);
}

/// a big one stops the stone: every blow of it comes down on the same horn
pub fn falls_big(cast: cyborg_ideas.Cast, out: []Canvas, level: usize) !void {
    var s: kicked.Scene = .init(cast, machine, level, 44, level);
    const it = s.foe(84, true);
    const t = goes_up(&s, level);
    const down = t + 24;
    s.add(.{
        .t = t + 4,
        .at = .{ 80, 80 },
        .heat = level,
        .size = float(down - t - 4),
        .life = down - t - 4,
        .under = true,
        .draw = steered,
    });
    s.foes[it].blows.add(down + 5);
    const top: f64 = 22;
    lands(&s, down, 81, level, 0, top);
    s.foes[it].hits.add(down);
    hops(&s, down, down + 15, 81, 81, level);
    s.foes[it].blows.add(down + 19);
    lands(&s, down + 15, 81, level, 1, top);
    s.foes[it].hits.add(down + 15);
    s.foes[it].lies = .{ down + 18, 126 };
    s.add(.{ .t = down + 19, .at = .{ 84, ground }, .size = 20, .under = true, .draw = dusts });
    waits(&s, t, down + 15);
    return s.play(out);
}

fn goes_up(s: *kicked.Scene, level: usize) usize {
    s.wait(4);
    s.loads = s.now;
    s.pose("ht_sky", 0, 4, 40);
    s.pose("ht_sky", 1, 4, -90);
    const t = s.now;
    s.add(.{ .t = t, .at = s.lips(t - 1), .heat = level, .aim = -90, .draw = flare });
    s.add(.{ .t = t, .at = s.lips(t - 1), .heat = level, .life = 5, .draw = leaves });
    s.add(.{
        .t = t + 1,
        .at = .{ s.x, ground },
        .size = 22 + 4 * float(level),
        .under = true,
        .draw = dusts,
    });
    s.add(.{
        .t = t + 1,
        .at = .{ s.x, ground },
        .size = 11,
        .life = 90,
        .under = true,
        .draw = crater,
    });
    s.add(.{ .t = t + 1, .at = .{ s.x, ground }, .draw = clods });
    s.spent = t;
    s.pose("ht_sky", 2, 5, -90);
    s.pose("ht_sky", 3, 7, -70);
    return t;
}

/// he kneels in his hollow and watches it; up and the new core comes
fn waits(s: *kicked.Scene, t: usize, last: usize) void {
    // his free hand leads the shadow out, then comes down with the first blow
    var n: usize = 0;
    while (s.now + 6 <= last - 4 or n == 0) : (n += 1) {
        s.pose("ht_sky", if (n % 2 == 0) 5 else 4, 6, 50);
    }
    s.pose("ht_sky", 6, @max(6, last + 8 -| s.now), 50);
    const ready = @max(t + 60, s.now + 6);
    s.beats.add(.{ .t = s.now, .move = "ht_dud", .frame = 3, .aim = 50 });
    s.now += 6;
    s.beats.add(.{ .t = s.now, .move = "ht_drag", .count = 6, .pace = 4, .aim = 50 });
    s.slides(s.x - 6, ready - s.now, 0, .even);
    s.now = ready;
    dead_arm.wakes(s);
    s.walks(s.x + 6, 6, "ht_stride", 0);
    s.stand();
}

/// one blow of the stone at x, `high` over the grass where a big one is under it
fn lands(s: *kicked.Scene, t: usize, x: f64, level: usize, k: usize, high: f64) void {
    if (k == 0) s.add(.{
        .t = t - 3,
        .at = .{ x, ground - high },
        .heat = level,
        .life = 3,
        .draw = drops,
    });
    s.add(.{ .t = t, .at = .{ x, ground - high }, .heat = level, .life = 3, .draw = stands });
    s.add(.{
        .t = t,
        .at = .{ x, ground - high - 4 },
        .heat = level,
        .size = 13 + 2 * float(k),
        .draw = bursts,
    });
    s.add(.{
        .t = t,
        .at = .{ x, ground },
        .size = 22 + 5 * float(k),
        .under = true,
        .draw = dusts,
    });
    if (high > 0) return;
    s.add(.{
        .t = t,
        .at = .{ x, ground },
        .size = 10 + float(k),
        .life = 44,
        .under = true,
        .draw = crater,
    });
    s.add(.{ .t = t, .at = .{ x, ground }, .draw = clods });
}

fn hops(s: *kicked.Scene, t: usize, to: usize, x: f64, next: f64, level: usize) void {
    s.add(.{
        .t = t + 3,
        .at = .{ x, next },
        .size = float(to - t - 3),
        .aim = if (x == next) 22 else 0,
        .heat = level,
        .life = to - t - 3,
        .draw = bounds,
    });
    s.add(.{
        .t = t + 3,
        .at = .{ next, next },
        .size = float(to - t - 3),
        .heat = level,
        .life = to - t - 3,
        .under = true,
        .draw = steered,
    });
}

fn stone(pen: Pen, at: [2]f64, heat: usize) void {
    block.put(pen, .{ @round(at[0]), @round(at[1]) - 3 }, 0, hot_iron.heats[heat], .ink);
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
}

fn leaves(pen: Pen, fx: Fx) void {
    const y = fx.at[1] - 4 - 12 * float(fx.age);
    hot_iron.comb(pen, .{ fx.at[0], y + 3 }, -90, 26, 2, hot_iron.heats[fx.heat]);
    stone(pen, .{ fx.at[0], y }, fx.heat);
}

fn drops(pen: Pen, fx: Fx) void {
    const y = fx.at[1] - 16 * float(3 - fx.age) + 4;
    hot_iron.comb(pen, .{ fx.at[0], y - 6 }, 90, 44, 3, hot_iron.heats[fx.heat]);
    stone(pen, .{ fx.at[0], y }, fx.heat);
}

fn stands(pen: Pen, fx: Fx) void {
    stone(pen, .{ fx.at[0], fx.at[1] + 1 }, fx.heat);
}

fn bounds(pen: Pen, fx: Fx) void {
    const u = float(fx.age) / fx.size;
    const x = fx.at[0] + (fx.at[1] - fx.at[0]) * u;
    const y = ground - fx.aim - 116 * u * (1 - u);
    var way: [7][2]f64 = undefined;
    for (&way, 0..) |*one, k| {
        const v = @max(0, u - 0.05 * float(k));
        const back = fx.at[0] + (fx.at[1] - fx.at[0]) * v;
        one.* = .{ back, ground - fx.aim - 116 * v * (1 - v) - 3 };
    }
    iron_fire.tail(pen.c, &way, 5, fx.heat);
    kit.glow(pen.c, x, 10, hot_iron.light(fx.heat));
    stone(pen, .{ x, y }, fx.heat);
}

/// the shadow of what will fall; while he steers it slides out along the grass
fn steered(pen: Pen, fx: Fx) void {
    const u = float(fx.age) / fx.size;
    const slid = if (fx.aim > 0) @min(1, float(fx.age) / fx.aim) else 1;
    const x = fx.at[0] + (fx.at[1] - fx.at[0]) * slid * slid * (3 - 2 * slid);
    iron_fire.shadow(pen.c, x, u, 9 + 3 * u, fx.heat);
}

fn bursts(pen: Pen, fx: Fx) void {
    const s = fx.size * (0.9 + 0.12 * float(fx.heat));
    if (fx.age < 8) kit.glow(pen.c, fx.at[0], s * 2, hot_iron.light(fx.heat));
    iron_fire.boom(pen, fx.at, fx.age, .{
        .size = s,
        .heat = fx.heat,
        .seed = fx.seed,
        .life = 14,
        .rise = 10,
        .flat = 0.7,
    });
    iron_fire.star(pen.c, fx.at, fx.age, s * 1.05, 0, hot_iron.light(fx.heat));
    iron_fire.shards(pen, fx.at, fx.age, 3 + 2 * fx.heat, 3, fx.heat, fx.seed);
    if (fx.age > 3) hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{ .n = 7, .fan = 80, .speed = 4 });
}

fn clods(pen: Pen, fx: Fx) void {
    // seen only once they are out of the fire
    if (fx.age < 5) return;
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{
        .n = 9,
        .up = 3.4,
        .out = 2.6,
        .grass = true,
        .rest = 20,
    });
}

fn dusts(pen: Pen, fx: Fx) void {
    iron_fire.ring(pen.c, fx.at[0], fx.age, fx.size, hot_iron.dust, fx.seed);
}

/// the hollow it leaves: dark earth, a lit lip, it closes slowly
fn crater(pen: Pen, fx: Fx) void {
    const left = 1 - float(fx.age) / float(fx.life);
    const half = fx.size * @min(1, left * 2.4);
    for (0..4) |row| {
        const dy = float(row) - 1;
        const reach = @round(half * @sqrt(@max(0, 1 - dy * dy / 6.5)));
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const lip = @abs(dx) > reach - 2 or row == 3;
            const deep: Color = if (row == 0) .ink else .wine;
            pen.c.put(fx.at[0] + dx, ground + dy, if (lip) .rust else deep);
        }
    }
}
