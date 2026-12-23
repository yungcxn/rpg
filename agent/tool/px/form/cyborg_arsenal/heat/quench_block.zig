//! the finned arm: a plug that stays in the foe and stews there until the arm tears it out

const std = @import("std");
const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const float = hot_iron.float;
const ground = hot_iron.ground;

// one wide gap, the plug lies in it for all to see
const block: hot_iron.Stamp = .{ .pivot = .{ 2, 4 }, .rows = &.{
    "...nnnnnn...",
    ".nbbbbbbbyy.",
    "nbs......nyy",
    "nb.......nee",
    "np.......nee",
    "npp......noo",
    ".npppppppoo.",
    "...nnnnnn...",
} };

const plug: hot_iron.Stamp = .{ .pivot = .{ 3, 2 }, .rows = &.{
    "22..222",
    "2122111",
    "1111110",
    "1011000",
    "00..000",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = plug,
    .muzzle = .{ 9, 0 },
    .flare = flare,
    .strike = strike,
    .stew = stew,
    .shows_foe = true,
};

/// hot steam is lit by the fire under it, never blue
const vapour = [4][3]Color{
    .{ .snow, .snow, .peach },
    .{ .snow, .snow, .peach },
    .{ .snow, .snow, .peach },
    .{ .snow, .snow, .sand },
};

/// a fin glows for each step of heat; they lean away from him and spread as it draws, and lie
/// down flat when it is dead
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    const trim = hot_iron.trims[pen.level - 1];
    for (0..3) |fin| {
        const lit = how.heat != null and fin < heat;
        const own = if (lit) [2]Color{ ramp[2], ramp[1] } else trim;
        const lean: f64 = if (how.dead) 70 else 22 + 22 * how.open;
        const long: f64 = 3 + 3.5 * how.open + float(fin % 2);
        for ([_]f64{ -1, 1 }) |side| {
            const root = hot_iron.local(hand.at, hand.deg, 1 + float(fin) * 3.5, side * 3.5 - 0.5);
            const tip = kit.polar(root, hand.deg + side * (90 - lean), long);
            pen.layer.line(root[0], root[1], tip[0], tip[1], &.{ own[0], own[1] });
        }
    }
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
    block.put(pen, hand.at, hand.deg, ramp, if (how.heat == null) .ink else ramp[1]);
    for (0..6) |i| for (0..4) |down| {
        const p = hot_iron.local(hand.at, hand.deg, 1 + float(i), float(down) - 2);
        const bright = [4]Color{ ramp[2], ramp[2], ramp[1], ramp[0] };
        const cut = (i == 0 or i == 5) and (down == 0 or down == 3);
        pen.layer.put(p[0], p[1], if (how.heat == null or cut) .ink else bright[down]);
    };
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
}

/// steam shoots out of the fins above and below, a stub of fire in front
fn flare(pen: Pen, fx: kicked.Fx) void {
    const ramp = hot_iron.blast(fx.heat);
    const s = 6 + 4 * float(fx.heat);
    const edge: Color = hot_iron.rim(fx.heat);
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.6, hot_iron.light(fx.heat));
    const fins = [2]f64{ fx.at[0] - 5, fx.at[1] };
    if (fx.age > 0) for ([_]f64{ -112, 100 }) |side|
        hot_iron.roll(pen.c, fins, fx.age - 1, fx.seed, .{
            .n = 3 + fx.heat,
            .aim = side,
            .fan = 20,
            .far = s * 2.2,
            .r = 2.2 + 0.6 * float(fx.heat),
            .life = 16,
            .colors = vapour[fx.heat],
        });
    hot_iron.spikes(pen, fx.at, fx.age, &.{
        .{ 0, s * 1.2, s * 0.6 }, .{ -52, s * 0.7, s * 0.3 }, .{ 52, s * 0.6, s * 0.3 },
    }, ramp, edge);
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 2 + 2 * fx.heat,
        .aim = -40,
        .fan = 60,
        .speed = 2 + float(fx.heat) * 0.5,
    });
}

/// it goes in like a nail: hard short rays all round, uneven, then it hisses
fn strike(pen: Pen, fx: kicked.Fx) void {
    const next = @min(pen.level, fx.heat + 1);
    const ramp = hot_iron.heats[next];
    const s = fx.size * (0.7 + 0.3 * float(fx.heat));
    if (fx.age < 5) kit.glow(pen.c, fx.at[0], s * 1.4, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, fx.at, fx.age, &.{
        .{ fx.aim + 180, s * 1.3, s * 0.24 },
        .{ fx.aim + 128, s * 0.8, s * 0.24 },
        .{ fx.aim - 128, s * 1.1, s * 0.24 },
        .{ fx.aim + 78, s * 1.2, s * 0.24 },
        .{ fx.aim - 74, s * 0.8, s * 0.24 },
        .{ fx.aim - 30, s * 1.2, s * 0.24 },
        .{ fx.aim + 28, s * 0.7, s * 0.24 },
    }, ramp, hot_iron.rim(next));
    if (fx.age > 2) hot_iron.roll(pen.c, fx.at, fx.age - 3, fx.seed, .{
        .n = 2 + fx.heat,
        .aim = -90,
        .fan = 40,
        .far = 12,
        .r = 2.4,
        .life = 16,
        .rise = 0.3,
        .colors = vapour[fx.heat],
    });
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = fx.aim + 180,
        .fan = 70,
        .speed = 2.4 + float(fx.heat) * 0.5,
    });
}

/// the foe that carries it burns: tongues off its back, blown against its way, smoke behind it
fn stew(pen: Pen, way: *const kicked.Path, age: usize, heat: usize) void {
    const now = float(pen.t);
    const at = way.at(now);
    const speed = at[0] - way.at(now - 3)[0];
    for (1..6) |k| {
        if (k * 4 > age) break;
        const was = way.at(now - float(k) * 4);
        const r = 2.2 - 0.32 * float(k);
        const x = was[0] + 1.5 * @sin(float(k) * 1.9 + now * 0.15);
        pen.c.disc(x, ground - was[1] - 17 - 3.4 * float(k), r, .wine, 1);
    }
    const ramp = ([4][2]Color{
        .{ .red, .orange }, .{ .red, .orange }, .{ .orange, .sand }, .{ .sand, .snow },
    })[heat];
    const grown = @min(1, float(age) / 6);
    for ([_]f64{ -6, 5, 1 }, [_]f64{ 5, 3.5, 7.5 }, 0..) |off, tall, k| {
        const lick = noise_at(pen.t / 2 + k * 5);
        const high = (tall + float(heat) + 4 * lick) * grown;
        const root = [2]f64{ at[0] + off, ground - at[1] - 12 };
        const bent = std.math.clamp(speed * 0.7, -6, 6) - 1.5 + 3 * noise_at(pen.t / 3 + k * 9);
        const belly = [2]f64{ root[0] - bent * 0.2, root[1] - high * 0.3 };
        const tip = [2]f64{ root[0] - bent, root[1] - high };
        kit.bar(pen.layer, root, belly, 2, 3.4, &.{ramp[0]});
        kit.bar(pen.layer, belly, tip, 3.4, 0.6, &.{ramp[0]});
        kit.bar(pen.layer, root, kit.mix(root, tip, 0.45), 1.4, 0.8, &.{ramp[1]});
    }
    kit.lay(pen.c, pen.layer, hot_iron.rim(heat), ground);
}

fn noise_at(step: usize) f64 {
    return hot_iron.noise(step, 12);
}

/// round heads of cloud: all their shadows first, then the light side of each, a curl in it
fn billow(pen: Pen, heads: []const [3]f64, heat: usize, torn: f64, seed: usize) void {
    const tone = vapour[heat];
    for (heads) |head| pen.layer.disc(head[0], head[1], head[2], tone[2], 1);
    for (heads) |head| {
        const r = head[2] - 1.3;
        if (r < 0.8) continue;
        pen.layer.disc(head[0] - 0.6, head[1] - 0.9, r, tone[1], 1);
    }
    for (heads, 0..) |head, k| {
        if (head[2] < 3.6) continue;
        const side: f64 = if (k % 2 == 0) 1 else -1;
        var deg: f64 = 20;
        while (deg < 170) : (deg += 14) {
            const p = kit.polar(.{ head[0] + side, head[1] - 0.6 }, deg, head[2] * 0.46);
            pen.layer.put(p[0], p[1], tone[2]);
        }
    }
    if (torn > 0) kit.tear(pen.layer, torn, seed);
    for (0..62 * pen.layer.w) |i| {
        if (pen.layer.px[i] != 0) pen.c.px[i] = pen.layer.px[i];
    }
    @memset(pen.layer.px, 0);
}

/// the hot plug drowned in its own jacket: cloud heads thrown out all round him over the grass,
/// each on its stem, he free in the middle; they swell, let go of the stem and tear
pub fn crown(pen: Pen, fx: kicked.Fx) void {
    const age = float(fx.age);
    const far = fx.size;
    if (fx.age < 9) kit.glow(pen.c, fx.at[0], far * (1 - age / 14), hot_iron.light(fx.heat));
    hot_iron.scar(pen.c, fx.at[0] - far * 0.7, fx.at[0] + far * 0.7, 4, 1.2 - age / 46, .{
        .wine, .rust,
    });
    if (fx.age < 26) {
        const count = 4 + fx.heat * 2;
        const gone = far * (1.14 - std.math.pow(f64, 0.62, age + 1.2));
        const torn = @max(0, age - 9) / 17;
        for (0..count) |step| {
            // from the back to the front, left and right in turn
            const rank = float(step / 2) / float(count / 2 - 1);
            const side: f64 = if (step % 2 == 0) 1 else -1;
            const turn = std.math.degreesToRadians(-64 + 104 * rank);
            const uneven = 0.76 + 0.3 * hot_iron.noise(step * 3, fx.seed);
            const out = [2]f64{ side * @cos(turn) * gone * uneven, @sin(turn) * gone * 0.3 };
            const r = (2.4 + 0.8 * float(fx.heat)) * uneven * (0.8 + 0.4 * @min(1, age / 5));
            const x = fx.at[0] + out[0];
            const y = fx.at[1] + out[1] - 1 - age * 0.16;
            // the heap, then its stem back to him while it still shoots out
            const heads = [_][3]f64{
                .{ x - out[0] * 0.5, y - out[1] * 0.5 + 1, r * 0.5 },
                .{ x - out[0] * 0.28, y - out[1] * 0.28, r * 0.7 },
                .{ x - side * r * 1.1, y + 1, r * 0.72 },
                .{ x + side * r * 0.9, y + 1.4, r * 0.7 },
                .{ x + side, y - r * 0.6, r },
            };
            const n = hot_iron.stage_of(age, &.{ 4, 8 });
            billow(pen, heads[n..], fx.heat, torn, fx.seed + step);
        }
    }
    const s = 8 + 4 * float(fx.heat);
    hot_iron.spikes(pen, .{ fx.at[0], ground - 2 }, fx.age, &.{
        .{ -24, s, s * 0.3 }, .{ -156, s, s * 0.3 }, .{ -76, s * 0.7, s * 0.24 },
    }, hot_iron.heats[fx.heat], hot_iron.rim(fx.heat));
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .fan = 80,
        .speed = 3 + 0.5 * float(fx.heat),
    });
}

/// steam leaks from the fins while he holds it, low round his feet
pub fn cloak(pen: Pen, fx: kicked.Fx) void {
    hot_iron.roll(pen.c, .{ fx.at[0], ground - 3 }, fx.age, fx.seed, .{
        .n = 3,
        .aim = -90,
        .fan = 100,
        .far = 16,
        .r = 2.8,
        .life = 18,
        .rise = 0.2,
        .colors = vapour[fx.heat],
    });
}

/// how high the pillar's head stands: it lifts its foe `size` high in `pace` frames up and down
fn risen(fx: kicked.Fx) f64 {
    const u = @min(0.5, (float(fx.age) + 1) / fx.pace);
    return @max(5, fx.size * 4 * u * (1 - u));
}

/// a pillar of steam boils up under a foe and carries it on its round head, fire at its foot;
/// then it lets go of the ground, swells and tears
pub fn geyser(pen: Pen, fx: kicked.Fx) void {
    const age = float(fx.age);
    const top = ground - risen(fx);
    const peak = fx.pace / 2;
    hot_iron.scar(pen.c, fx.at[0] - 9, fx.at[0] + 9, 3, 1.3 - age / 34, .{ .wine, .rust });
    if (age < peak) kit.glow(pen.c, fx.at[0], 17 - age, hot_iron.light(fx.heat));
    const root = ground - (ground - top) * std.math.clamp((age - peak + 3) / 8, 0, 0.8);
    const torn = @max(0, age - peak - 3) / 14;
    if (torn < 0.8) {
        var heads: [12][3]f64 = undefined;
        var n: usize = 0;
        var y = root;
        while (y > top + 4 and n < 8) : (y -= 5) {
            const high = (ground - y) / @max(1, ground - top);
            const sway = (1 + 1.4 * high) * @sin(y * 0.32 + age * 0.8);
            heads[n] = .{ fx.at[0] + sway, y - 1, 4 + 1.2 * high };
            n += 1;
        }
        const wide = 1 + @min(age, peak + 8) * 0.05;
        const turn = @sin(age * 0.5);
        for ([_][3]f64{
            .{ -6, 3, 4.4 }, .{ 6, 2, 4 }, .{ -1.5, 0, 5.6 }, .{ 3, -1 + turn, 4.4 },
        }) |lobe| {
            const r = lobe[2] * (0.75 + 0.25 * wide);
            heads[n] = .{ fx.at[0] + lobe[0] * wide, top + lobe[1], r };
            n += 1;
        }
        billow(pen, heads[0..n], fx.heat, torn, fx.seed);
        if (age < peak - 1) hot_iron.spikes(pen, .{ fx.at[0], ground }, 1 + fx.age / 3, &.{
            .{ -90, 17, 4 }, .{ -118, 11, 3 }, .{ -64, 9, 3 },
        }, hot_iron.heats[fx.heat], hot_iron.rim(fx.heat));
    }
    kit.clods(pen.c, fx.at, fx.age, fx.seed, .{ .n = 6, .up = 3, .grass = true });
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{ .n = 5, .fan = 50, .speed = 4 });
}
