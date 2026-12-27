//! the men on his ship: one cry out of many throats, and a mob that jeers at what it hit

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const cries = @import("cries.zig");
const dice = @import("dice.zig");
const Man = @import("Man.zig");
const rested = @import("rested.zig");
const ship_maker = @import("ship_maker.zig");

const Ask = Maker.Ask;
const Error = Maker.Error;
const Samples = signal.Samples;
const skipped = 5;

/// `<cry> <men> <hz> <1 clear, 2 torn> <how slowly> <ms they are apart>`,
/// `jeer <men> <hz> <how slowly>`
pub const makers = [_]Maker{
    ship_maker.named("yah", cried(cries.yah)),
    ship_maker.named("arr", cried(cries.arr)),
    ship_maker.named("raah", cried(cries.raah)),
    ship_maker.named("hah", cried(cries.hah)),
    ship_maker.named("away", cried(cries.away)),
    ship_maker.named("jeer", jeer),
};

fn cried(comptime cry: cries.Cry) ship_maker.Make {
    return struct {
        fn made(ask: Ask, seed: u32) Error!Samples {
            return crowd(ask, cry, by_numbers(ask, seed));
        }
    }.made;
}

/// other numbers are other men
pub fn by_numbers(ask: Ask, name_seed: u32) u32 {
    var seed = name_seed;
    for (ask.numbers) |number| seed = seed *% 131 +% @as(u32, @bitCast(number)) % 65521;
    return seed;
}

const torn = 2;

// a head, a place on deck and a will of its own to each
fn crowd(ask: Ask, cry: cries.Cry, seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const men = ship_maker.count_of(ask.number(0, 1));
    const alone = men == 1;
    const hz = ask.number(1, 270);
    const raw = ask.number(2, torn) == torn;
    const slow = ask.number(3, 1);
    const apart = ask.number(4, 0) / 1000;
    var rng = dice.rng_of(seed, skipped);
    const heard = try gpa.alloc(Samples, men);
    const starts = try gpa.alloc(f32, men);
    var most: usize = 0;
    for (heard, starts, 0..) |*voice, *start, nth| {
        const size = if (alone)
            0.35 + 0.3 * signal.chance(&rng)
        else
            dealt(nth, men, signal.chance(&rng));
        const own_hz = if (alone)
            1
        else
            std.math.pow(f32, 2, 0.42 - 0.95 * size + 0.24 * signal.white(&rng));
        start.* = if (alone) 0 else apart * signal.chance(&rng) * signal.chance(&rng) +
            apart * 0.35 * signal.chance(&rng);
        const own_slow = if (alone) 1 else 0.82 + 0.44 * signal.chance(&rng);
        const accent = if (alone) 0.05 else 0.34 * signal.chance(&rng);
        const man: Man = .{
            .length = 0.15 + 0.04 * size,
            .hz = hz * own_hz,
            .slow = slow * own_slow,
            .accent = accent,
            .rasp = if (raw)
                0.75 + 0.25 * signal.chance(&rng)
            else
                0.32 + 0.1 * signal.chance(&rng),
            .seed = seed +% @as(u32, @intCast(nth)) *% 7907,
        };
        const said = try man.shouts(gpa, cry);
        voice.* = try on_deck(gpa, said, signal.chance(&rng), alone);
        most = @max(most, voice.len + signal.samples_in(start.*));
    }
    const out = try gpa.alloc(f32, most + 4);
    @memset(out, 0);
    for (heard, starts) |voice, start| signal.add(out, voice, start, 1);
    signal.level(out, 0.95);
    return out;
}

// the sizes are dealt out, never drawn: no two men of one length
fn dealt(nth: usize, men: usize, chance: f32) f32 {
    return (ship_maker.float((nth * 5 + 2) % men) + chance) / ship_maker.float(men);
}

// who stands behind is duller, and the deck gives him back once
fn on_deck(gpa: std.mem.Allocator, said: Samples, behind: f32, alone: bool) Error!Samples {
    var air: signal.Filter = .{};
    const top = 7500 - 4500 * behind;
    const planks = signal.samples_in(0.007 + 0.011 * behind);
    const gain = if (alone) 1 else 1 - 0.55 * behind;
    const out = try gpa.alloc(f32, said.len + planks);
    @memset(out, 0);
    for (said, 0..) |sample, i| {
        const near = air.next(sample, top, 0.6).low * gain;
        out[i] += near;
        out[i + planks] += near * (0.16 + 0.3 * behind);
    }
    return out;
}

const thrown = [_]cries.Cry{ cries.yah, cries.arr, cries.raah, cries.hah, cries.hoy, cries.aye };

// each throws two or three words of his own over the rail, no two alike and nobody in step
fn jeer(ask: Ask, name_seed: u32) Error!Samples {
    const gpa = ask.gpa;
    const men = ship_maker.count_of(ask.number(0, 2));
    const hz = ask.number(1, 240);
    const slow = ask.number(2, 1);
    const seed = by_numbers(ask, name_seed);
    const out = try signal.silence(gpa, 1.05 * slow);
    var rng: Rng = .init(seed *% 2654435761 +% 41);
    for (0..skipped) |_| _ = rng.next();
    for (0..men) |nth| {
        const own_hz = std.math.pow(f32, 2, 0.55 * signal.white(&rng));
        const length = 0.15 + 0.04 * signal.chance(&rng);
        var now = 0.16 * signal.chance(&rng);
        var word = rng.next() % thrown.len;
        for (0..2 + rng.next() % 2) |turn| {
            const man: Man = .{
                .length = length,
                .hz = hz * own_hz * std.math.pow(f32, 2, 0.35 * signal.white(&rng)),
                .slow = slow * (0.6 + 0.35 * signal.chance(&rng)),
                .rasp = 0.65 + 0.3 * signal.chance(&rng),
                .accent = 0.25 * signal.chance(&rng),
                .seed = seed +% @as(u32, @intCast(nth * 16 + turn)) *% 911,
            };
            const said = try man.shouts(gpa, thrown[word]);
            signal.add(out, said, now, 0.45 + 0.55 * signal.chance(&rng));
            now += signal.seconds_at(said.len) + 0.12 * signal.chance(&rng) - 0.05;
            word = (word + 1 + rng.next() % (thrown.len - 1)) % thrown.len;
        }
    }
    signal.level(out, 0.95);
    signal.ends(out, 0.001, 0.25 * slow);
    return out;
}

test "his men cry out, one or many, and jeer, each at rest at its ends" {
    try rested.check(&makers, &.{
        .{ "ship.hah", &.{ 2, 390, 2, 0.95, 30 } },
        .{ "ship.yah", &.{ 1, 330, 2, 0.65 } },
        .{ "ship.away", &.{ 1, 215, 1, 1 } },
        .{ "ship.arr", &.{ 2, 260, 2, 0.62, 80 } },
        .{ "ship.raah", &.{ 2, 440, 2, 0.42, 35 } },
        .{ "ship.jeer", &.{ 1, 240, 0.95 } },
    });
}
