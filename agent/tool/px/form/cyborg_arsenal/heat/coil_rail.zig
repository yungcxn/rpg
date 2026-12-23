//! the coil arm: a long bar floating in three hoops; it goes through the foe and comes back so

const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Color = hot_iron.Color;
const float = hot_iron.float;
const ground = hot_iron.ground;

// a square breech with its bolt up, shut on the end of the bar by two jaws
const rail: hot_iron.Stamp = .{ .pivot = .{ 3, 4 }, .rows = &.{
    ".yo.................",
    ".noyyyy.............",
    "nbbbbbyybbbbbbbbbbb.",
    "nbiiipoo............",
    "npiiipoo............",
    "npppppoonnnnnnnnnnn.",
    ".nnnooo.............",
} };

const bar: hot_iron.Stamp = .{ .pivot = .{ 8, 1 }, .rows = &.{
    ".2222222222222.",
    "211111111111112",
    ".0000000000000.",
} };

pub const machine: kicked.Machine = .{
    .arm = arm,
    .core = bar,
    .muzzle = .{ 17, 0 },
    .flare = flare,
    .strike = strike,
    .behind = true,
    .shows_foe = true,
};

/// a hoop burns for each step of heat; apart they jump along the rails, dead they hang loose
/// and have slid down to the mouth
fn arm(pen: Pen, hand: kicked.Hand, how: kicked.Arm) void {
    const heat = how.heat orelse 0;
    const ramp = hot_iron.heats[heat];
    rail.put(pen, hand.at, hand.deg, ramp, .ink);
    if (how.heat != null) {
        const from = hot_iron.local(hand.at, hand.deg, 5, 0);
        const tip = hot_iron.local(hand.at, hand.deg, 22, 0);
        kit.bar(pen.layer, from, tip, 2, 2, &.{ ramp[2], ramp[1] });
        if (heat > 0) kit.glow(pen.c, tip[0], 4 + 2 * float(heat), .orange);
    }
    const trim = hot_iron.trims[pen.level - 1];
    // round a white bar they stay a step darker than it
    const glows = if (heat == 3) [2]Color{ .sand, .orange } else [2]Color{ ramp[2], ramp[1] };
    for (0..3) |hoop| {
        const apart = how.open * 2 * (float(hoop) - 0.5);
        const slid = float(hoop) * 3 + 10;
        const u = if (how.dead) slid else 7 + float(hoop) * 4.5 + apart;
        const high: f64 = 4 + how.open;
        const slack: f64 = if (how.dead) 1.5 - float(hoop) else 0;
        const lit = how.heat != null and hoop < heat;
        for ([_]f64{ 0, 1 }, 0..) |over, side| {
            const a = hot_iron.local(hand.at, hand.deg, u + over + slack, -high);
            const b = hot_iron.local(hand.at, hand.deg, u + over - slack, high - 1);
            const own = if (lit) glows[side] else trim[side];
            pen.layer.line(a[0], a[1], b[0], b[1], &.{own});
        }
    }
    kit.lay(pen.c, pen.layer, .ink, ground + 2);
}

/// a needle ahead, and off every hoop a pair of barbs swept back
pub fn flare(pen: Pen, fx: kicked.Fx) void {
    const ramp = hot_iron.blast(fx.heat);
    const s = 6 + 4 * float(fx.heat);
    const edge: Color = hot_iron.rim(fx.heat);
    if (fx.age < 6) kit.glow(pen.c, fx.at[0], s * 1.6, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, fx.at, fx.age, &.{.{ 0, s * 2.2, s * 0.34 }}, ramp, edge);
    for (0..3) |hoop| {
        if (fx.age < hoop) continue;
        const root = [2]f64{ fx.at[0] - 2 - float(hoop) * 5, fx.at[1] };
        const long = s * (1 - 0.2 * float(hoop));
        hot_iron.spikes(pen, root, fx.age - hoop, &.{
            .{ -128, long, s * 0.24 }, .{ 128, long * 0.8, s * 0.24 },
        }, ramp, edge);
    }
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = -160,
        .fan = 40,
        .speed = 2.2 + float(fx.heat) * 0.5,
    });
}

/// through and through: a short thorn where it goes in, a long one where it comes out
fn strike(pen: Pen, fx: kicked.Fx) void {
    const next = @min(pen.level, fx.heat + 1);
    const ramp = hot_iron.heats[next];
    const s = fx.size * (0.8 + 0.35 * float(fx.heat));
    if (fx.age < 5) kit.glow(pen.c, fx.at[0], s * 1.4, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, .{ fx.at[0], fx.at[1] }, fx.age, &.{
        .{ fx.aim, s * 2, s * 0.36 },
        .{ fx.aim + 180, s * 1.1, s * 0.26 },
        .{ fx.aim - 24, s * 1.2, s * 0.2 },
        .{ fx.aim + 26, s, s * 0.2 },
    }, ramp, hot_iron.rim(next));
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{
        .n = 3 + 2 * fx.heat,
        .aim = fx.aim,
        .fan = 34,
        .speed = 3 + float(fx.heat) * 0.6,
    });
}

/// the whole bar let go: slow out of the hoops, then faster, a cone of air at its point
pub fn skewer(pen: Pen, fx: kicked.Fx) void {
    const gone = skewer_far(fx.size, fx.pace, float(fx.age));
    // out of the low hoops up to the middle of the foes
    const up = (46 - fx.at[1]) * @min(1, gone / 16);
    const at = [2]f64{ fx.at[0] + gone, fx.at[1] + up };
    const ramp = hot_iron.heats[fx.heat];
    const long = @min(skewer_long(fx.heat), gone + 16);
    const flies = float(fx.age) < fx.pace;
    const left = float(fx.life - fx.age);
    kit.glow(pen.c, at[0] - long / 2, 10 + 5 * float(fx.heat), hot_iron.light(fx.heat));
    const wake = @min(gone, 10 + 9 * float(fx.heat));
    if (flies) hot_iron.comb(pen, .{ at[0] - long, at[1] }, 0, wake, 3, ramp);
    const swell: f64 = if (flies or left > 8) 0 else @mod(left, 3);
    const tail = [2]f64{ at[0] - long, at[1] };
    kit.bar(pen.layer, tail, at, 3 + swell, 3 + swell, &.{ ramp[2], ramp[1], ramp[0] });
    if (flies) for ([_]f64{ -1, 1 }) |side| {
        const back = [2]f64{ at[0] - 6, at[1] + side * (3 + float(fx.heat)) };
        kit.bar(pen.layer, .{ at[0] + 5, at[1] }, back, 1.4, 1, &.{ramp[2]});
    };
    kit.lay(pen.c, pen.layer, hot_iron.rim(fx.heat), ground + 2);
}

pub fn skewer_long(heat: usize) f64 {
    return ([4]f64{ 14, 40, 44, 90 })[heat];
}

pub fn skewer_far(size: f64, pace: f64, age: f64) f64 {
    const u = @min(1, age / pace);
    return size * u * (0.25 + 0.75 * u);
}

/// the bar bursts along its length: a thorn off every piece, the pieces fly as glowing splinters
pub fn shatter(pen: Pen, fx: kicked.Fx) void {
    const ramp = hot_iron.heats[fx.heat];
    const s = 8 + 5 * float(fx.heat);
    if (fx.age < 8) kit.glow(pen.c, fx.at[0], s * 2, hot_iron.light(fx.heat));
    hot_iron.spikes(pen, fx.at, fx.age, &.{
        .{ -90, s * 1.3, s * 0.3 },  .{ -58, s, s * 0.24 },       .{ -124, s, s * 0.24 },
        .{ 4, s * 1.7, s * 0.34 },   .{ 176, s * 1.2, s * 0.3 },  .{ 62, s * 0.8, s * 0.24 },
        .{ 122, s * 0.7, s * 0.24 }, .{ -24, s * 1.2, s * 0.22 },
    }, ramp, hot_iron.rim(fx.heat));
    const age = float(fx.age);
    for (0..4 + fx.heat) |k| {
        const aim = -150 + 120 * float(k) / float(3 + fx.heat);
        const go = 1 - @exp(-age * 0.16);
        const p = kit.polar(fx.at, aim, (18 + 16 * hot_iron.noise(k + fx.seed, 2)) * go);
        const y = p[1] + 0.05 * age * age;
        if (y > ground + 2) continue;
        const deg = aim + age * 22;
        const cooled = hot_iron.heats[if (age < 14) @min(2, fx.heat) else 1];
        const tone = if (age < 7) ramp else cooled;
        const a = kit.polar(.{ p[0], y }, deg, 3);
        const b = kit.polar(.{ p[0], y }, deg + 180, 3);
        kit.bar(pen.layer, a, b, 2, 1, &.{ tone[2], tone[1] });
        kit.lay(pen.c, pen.layer, .wine, ground + 2);
    }
    hot_iron.motes(pen, fx.at, fx.age, fx.seed, .{ .n = 5 + 3 * fx.heat, .fan = 90, .speed = 4 });
}
