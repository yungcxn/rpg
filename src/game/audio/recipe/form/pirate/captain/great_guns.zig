//! her great guns: shock, bore and smoke, the land that throws it back; the balls bite as they fall

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const matter = @import("engine:audio/made/matter.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const dice = @import("dice.zig");
const rested = @import("rested.zig");
const ship_maker = @import("ship_maker.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Gpa = std.mem.Allocator;
const Samples = signal.Samples;
const skipped = 5;

/// `gun <how many> <size, 1 an eighteen pounder> <over ms> <0 dry to 1 the land's echo>`,
/// `bite <how many> <size> <over ms> <ms clods rain after>`
pub const makers = [_]Maker{
    ship_maker.named("gun", broadside),
    ship_maker.named("bite", bite),
};

const Gun = struct {
    size: f32,
    // hz above which the way to us has eaten it
    air: f32,
    seed: u32,

    // the deck under it and the water beside it throw the shock back: seconds late, how much
    const thrown_back = [_][2]f32{
        .{ 0, 1 },          .{ 0.0031, 0.6 },
        .{ 0.0074, -0.42 }, .{ 0.0128, 0.3 },
    };

    fn fires(gun: Gun, gpa: Gpa) Error!Samples {
        const size = gun.size;
        var rng = dice.rng_of(gun.seed, skipped);
        const long = 0.34 + 0.5 * size;
        const out = try signal.silence(gpa, long);
        const bore = 2.5 * @sqrt(size) * (0.94 + 0.12 * signal.chance(&rng));
        // shut at the breech, open at the muzzle: only odd quarters fit
        var hoots: [5]signal.Mode = @splat(.{});
        var smoke: [2]signal.Filter = @splat(.{});
        var under: signal.Filter = .{};
        var top: signal.Filter = .{};
        var gust: signal.Filter = .{};
        var weight: signal.Filter = .{};
        const swell = 0.0015 * size + 0.0006;
        for (out, 0..) |*sample, i| {
            const now = signal.seconds_at(i);
            var shock: f32 = 0;
            for (thrown_back) |one| {
                const since = (now - one[0] * (0.6 + 0.6 * size)) / swell;
                if (since >= 0) shock += one[1] * (1 - since) * @exp(-since);
            }
            const torn = signal.white(&rng);
            const rolls = 1 + 1.5 * gust.next(signal.white(&rng), 17, 0.6).low * 6;
            const cut = 640 / @sqrt(size) + 5600 * @exp(-now / (0.03 + 0.03 * size));
            const jet = smoke[1].next(smoke[0].next(torn, cut, 0.6).low, cut * 1.4, 0.6).low;
            const roar = jet * @min(now / 0.002, 1) * std.math.clamp(rolls, 0.4, 1.8) *
                (signal.decay(now, 0.1 + 0.11 * size) + 0.16 * signal.decay(now, long * 1.15));
            const deep = under.next(torn, 105 + 90 / size, 0.9).low *
                @min(now / 0.012, 1) * signal.decay(now, long * 0.75);
            var hollow: f32 = 0;
            for (&hoots, 0..) |*hoot, nth| {
                const quarter = ship_maker.float(2 * nth + 1);
                hollow += hoot.next(
                    (0.03 + 0.03 * ship_maker.float(nth)) * shock + 0.03 * roar,
                    350 * quarter / (4 * bore),
                    0.26 * size / @sqrt(quarter),
                );
            }
            const crack = torn * signal.decay(now, 0.022) * @min(now / 0.0003, 1);
            const whole = 2.2 * shock + 1.9 * crack + 3 * roar + 1.1 * deep + 1.5 * hollow;
            // what lies under 90 hz no small speaker gives back: it only eats the room of the rest
            const lean = weight.next(whole, 95, 0.8).high + 0.25 * whole;
            sample.* = top.next(std.math.tanh(1.1 * lean), gun.air, 0.6).low;
        }
        signal.level(out, 0.95);
        signal.ends(out, 0.0002, long * 0.25);
        return out;
    }
};

// seconds a hill's echo takes, the hz its way leaves of it
const hills = [_][2]f32{ .{ 0.17, 1700 }, .{ 0.42, 950 }, .{ 0.74, 520 } };
const faces = 70;

// hills at three ways off, each a smear of many faces, each duller
fn echoed(gpa: Gpa, dry: Samples, seed: u32, loud: f32, tail: f32) Error!Samples {
    const out = try signal.silence(gpa, signal.seconds_at(dry.len) + tail);
    @memcpy(out[0..dry.len], dry);
    var rng = dice.rng_of(seed +% 77, skipped);
    for (hills, 0..) |hill, nth| {
        if (hill[0] > tail) break;
        const dull = try gpa.dupe(f32, dry);
        matter.muffle(dull, &.{.{ 0, hill[1] }});
        const order = ship_maker.float(nth);
        for (0..faces) |_| {
            const wide = 0.09 + 0.09 * order;
            const off = signal.chance(&rng) + signal.chance(&rng) - 1;
            const late = hill[0] * tail / 0.9 + wide * off;
            const sign: f32 = if (signal.chance(&rng) < 0.5) -1 else 1;
            signal.add(out, dull, late, sign * loud * 0.034 * (1 - 0.2 * order));
        }
    }
    signal.ends(out, 0, tail * 0.4);
    return out;
}

// along the hull, no two gaps alike; the nearest speaks first
fn broadside(ask: Ask, seed: u32) Error!Samples {
    const count = ship_maker.count_of(ask.number(0, 1));
    const size = ask.number(1, 1);
    const over = ask.number(2, 0) / 1000;
    const echo = ask.number(3, 0.1);
    var rng = dice.rng_of(seed, skipped);
    const dry = try signal.silence(ask.gpa, over + 0.36 + 0.62 * size * 1.3);
    for (0..count) |nth| {
        const along = ship_maker.along(nth, count);
        const loose = (signal.chance(&rng) - 0.5) * 1.5 / ship_maker.float(count);
        const at = if (nth == 0) 0 else over * std.math.clamp(along + loose, 0.04, 1);
        const gun: Gun = .{
            .size = size * (0.72 + 0.5 * signal.chance(&rng)),
            .air = 9500 - 6500 * along * (0.7 + 0.3 * signal.chance(&rng)),
            .seed = seed +% @as(u32, @intCast(nth)) *% 6007,
        };
        signal.add(dry, try gun.fires(ask.gpa), at, if (nth == 0) 1 else 0.85 - 0.35 * along);
    }
    for (dry) |*sample| sample.* = std.math.tanh(sample.*);
    const out = try echoed(ask.gpa, dry, seed, echo, 0.35 + 0.65 * echo);
    signal.level(out, 0.95);
    return out;
}

// the balls drive into turf and shell, the turf goes up and comes down
fn bite(ask: Ask, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const count = ship_maker.count_of(ask.number(0, 1));
    const size = ask.number(1, 1);
    const over = ask.number(2, 0) / 1000;
    const rain = ask.number(3, 0) / 1000;
    var rng = dice.rng_of(seed, skipped);
    const out = try signal.silence(gpa, over + rain + 0.42);
    for (0..count) |nth| {
        const loose = (signal.chance(&rng) - 0.5) * 1.6 / ship_maker.float(count);
        const share = std.math.clamp(ship_maker.along(nth, count) + loose, 0.08, 1);
        const at = if (nth == 0) 0 else over * share;
        const own = size * (0.7 + 0.6 * signal.chance(&rng));
        const loud: f32 = if (nth == 0) 1 else 0.5 + 0.4 * signal.chance(&rng);
        const own_seed = seed +% @as(u32, @intCast(nth)) *% 3001;
        const slap = try matter.blast(gpa, own_seed, 0.05 + 0.04 * own, 6500, 420, 0.12);
        signal.add(out, slap, at, 0.8 * loud);
        const ground = 88 / own * (0.8 + 0.4 * signal.chance(&rng));
        const earth = try matter.struck(gpa, 0.3, &.{
            .{ ground, 1, 0.13 * own },
            .{ ground * 1.83, 0.75, 0.1 * own },
            .{ ground * 3.1, 0.6, 0.07 },
            .{ ground * 5.3, 0.35, 0.04 },
        }, 0.0035);
        signal.add(out, earth, at + 0.002, 0.95 * loud);
        const ploughs = 0.07 + 0.06 * own;
        const furrow = try matter.rush(gpa, own_seed +% 5, ploughs, &.{
            .{ 0, 1500 }, .{ ploughs * 0.5, 620 }, .{ ploughs, 280 },
        }, 0.7, &.{ .{ 0, 0.3 }, .{ 0.018, 1 }, .{ ploughs, 0 } });
        signal.add(out, furrow, at + 0.006, 0.5 * loud);
        if (nth % 2 == 0) {
            const plate = 410 + 350 * signal.chance(&rng);
            const cracks = try matter.tear(gpa, own_seed +% 9, 0.05, 6, &.{
                .{ plate, 1, 0.045 }, .{ plate * 1.71, 0.8, 0.03 }, .{ plate * 3.3, 0.6, 0.02 },
            });
            signal.add(out, cracks, at + 0.008, 0.55 * loud);
        }
        if (rain == 0) continue;
        const clods = try matter.pieces(gpa, own_seed +% 3, rain, &.{
            .{ 0, 20 }, .{ rain * 0.35, 60 + 40 * size }, .{ rain, 8 },
        }, 150, 1050, 0.013, &.{ .{ 0, 0.2 }, .{ rain * 0.4, 1 }, .{ rain, 0.1 } });
        signal.add(out, clods, at + 0.11, 0.3 * loud);
    }
    for (out) |*sample| sample.* = std.math.tanh(sample.* * 1.1);
    signal.level(out, 0.95);
    signal.ends(out, 0.0003, 0.05);
    return out;
}

test "a gun and a row of guns go off, the balls bite, each at rest at its ends" {
    try rested.check(&makers, &.{
        .{ "ship.gun", &.{ 1, 1.2, 0, 0.3 } },
        .{ "ship.gun", &.{ 2, 0.4, 170, 0.1 } },
        .{ "ship.bite", &.{ 1, 0.9, 0, 0 } },
        .{ "ship.bite", &.{ 2, 1.1, 80, 150 } },
    });
}
