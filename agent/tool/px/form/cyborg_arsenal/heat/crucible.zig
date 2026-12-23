//! the pot arm: an ingot behind a grate, its light in the slots; the heavy pours it out

const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const float = hot_iron.float;
const ground = hot_iron.ground;

const pot: hot_iron.Stamp = .{ .pivot = .{ 3, 6 }, .rows = &.{
    "......pkp.......",
    "......pnp.......",
    ".yyyyypnpyyyy...",
    "ykkkkkkkkkkkoy..",
    "op...n...n..oyyy",
    "op...n...n..oeee",
    "np...n...n..oeee",
    "np...n...n..oeee",
    "nppppppppppprooo",
    ".ooooooooooor...",
    "..nn......nn....",
} };

const ingot: hot_iron.Stamp = .{ .pivot = .{ 4, 2 }, .rows = &.{
    "..22222..",
    ".2111112.",
    "211111110",
    "000000000",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = ingot,
    .muzzle = .{ 12, 0 },
    .flare = flare,
    .strike = strike,
};

/// a slot of the grate burns for each step of heat
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    pot.put(pen, hand.at, hand.deg, ramp, if (how.heat == null) .ink else ramp[1]);
    for (0..3) |slot| for (0..4) |down| {
        const u = float(slot) * 4 - 1;
        const lit = how.heat != null and slot < @max(1, heat);
        const dark = [4]Color{ .navy, .purple, .purple, .pink };
        const bright = [4]Color{ ramp[0], ramp[1], ramp[1], ramp[2] };
        const own = if (heat == 0) dark[down] else bright[down];
        const tone: Color = if (lit) own else .ink;
        for (0..3) |i| {
            const p = hot_iron.local(hand.at, hand.deg, u + float(i), float(down) - 2);
            pen.layer.put(p[0], p[1], tone);
        }
    };
    if (how.open > 0) {
        const lid = hot_iron.local(hand.at, hand.deg, 10, -4);
        const up = kit.polar(lid, hand.deg - 80 * how.open, 5);
        kit.bar(pen.layer, lid, up, 2, 2, &hot_iron.trims[pen.level - 1]);
    }
    if (heat > 0) hot_iron.smoke(pen.c, hot_iron.local(hand.at, hand.deg, 4, -8), pen.t, 0.6);
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
}

/// a fat tongue off the lip in three leaves, and two short ones back past the lid
fn flare(pen: Pen, fx: kicked.Fx) void {
    const ramp = hot_iron.blast(fx.heat);
    const s = 7 + 5 * float(fx.heat);
    const edge: Color = hot_iron.rim(fx.heat);
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.6, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, fx.at, fx.age, &.{
        .{ 0, s * 1.5, s * 0.5 },
        .{ -34, s, s * 0.36 },
        .{ 24, s * 0.8, s * 0.3 },
        .{ -128, s * 0.7, s * 0.26 },
        .{ 160, s * 0.5, s * 0.22 },
    }, ramp, edge);
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = -30,
        .fan = 50,
        .speed = 2.2 + float(fx.heat) * 0.5,
    });
}

/// the brick lands flat: a wide low splash
fn strike(pen: Pen, fx: kicked.Fx) void {
    const next = @min(pen.level, fx.heat + 1);
    const ramp = hot_iron.heats[next];
    const s = fx.size * (0.7 + 0.3 * float(fx.heat));
    if (fx.age < 5) kit.glow(pen.c, fx.at[0], s * 1.4, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, fx.at, fx.age, &.{
        .{ -96, s * 1.2, s * 0.42 },
        .{ 84, s * 0.7, s * 0.4 },
        .{ -140, s * 0.8, s * 0.3 },
        .{ -48, s * 0.9, s * 0.34 },
        .{ 150, s * 0.6, s * 0.26 },
        .{ 12, s * 0.8, s * 0.3 },
    }, ramp, hot_iron.rim(next));
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 4 + 2 * fx.heat,
        .aim = -80,
        .fan = 80,
        .speed = 2.4 + float(fx.heat) * 0.5,
    });
}

/// the melt from the lip down to the grass, as long as he pours
pub fn stream(pen: Pen, fx: kicked.Fx) void {
    const ramp = hot_iron.heats[fx.heat];
    const lip = pen.lip;
    const left = 1 - float(fx.age) / float(fx.life);
    const wide = 2 + 2 * left + float(fx.heat) * 0.5;
    const over = [2]f64{ lip[0] + 7, lip[1] - 1 };
    const foot = [2]f64{ lip[0] + 10, ground };
    var u: f64 = 0;
    while (u <= 1) : (u += 0.04) {
        const p = kit.bend(lip, over, foot, u);
        const w = wide * (0.8 + 0.3 * @sin(u * 9 - float(pen.t)));
        pen.layer.disc(p[0], p[1], w * 0.5, ramp[1], 1);
        pen.layer.put(p[0], p[1] - 0.5, ramp[2]);
        pen.layer.put(p[0] - 1, p[1], ramp[2]);
    }
    kit.lay(pen.c, pen.layer, hot_iron.rim(fx.heat), ground + 2);
}
