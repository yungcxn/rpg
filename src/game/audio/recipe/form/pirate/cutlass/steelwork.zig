//! his steel and his pistol: flintlock and shot, blade and sheath, iron struck, a cast thing's toll

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const Bank = @import("Bank.zig");
const seeded = @import("seeded.zig");

const Ask = Maker.Ask;
const Samples = signal.Samples;

const salt = 77;

pub const makers = [_]Maker{
    .{ .name = "lock", .make = seeded.by(salt, lock) },
    .{ .name = "shot", .make = seeded.by(salt, shot) },
    .{ .name = "swish", .make = seeded.by(salt, swish) },
    .{ .name = "sheath", .make = seeded.by(salt, sheath) },
    .{ .name = "iron", .make = seeded.by(salt, iron) },
    .{ .name = "dong", .make = seeded.by(salt, dong) },
    .{ .name = "tumble", .make = seeded.by(salt, tumble) },
};

/// clicks (1 half cock, 2 full), ms between, hz: the sear drops into its notch, the spring creaks
fn lock(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const clicks: usize = @intFromFloat(ask.number(0, 2));
    const gap = ask.number(1, 70) / 1000;
    const out = try signal.silence(ask.gpa, gap * ask.number(0, 2) + 0.09);
    var works: Bank = .forged(rng, ask.number(2, 1500), 0.04, 9, 0.85);
    var stock: Bank = .ground(rng, .wood);
    var spring: signal.Filter = .{};
    var creak: f32 = 0;
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        for (0..clicks) |k| {
            const at = signal.samples_in(gap * @as(f32, @floatFromInt(k)) + 0.002);
            const force: f32 = if (k + 1 == clicks) 1 else 0.6;
            if (i == at or i == at + 170) {
                works.hit(if (i == at) force else force * 0.5, 0.00006, 0.1);
                stock.hit(force * 0.6, 0.0004, 0.05);
            }
        }
        if (signal.chance(rng) < 260.0 / 32000.0 and now < gap) {
            creak = 0.3 + 0.7 * signal.chance(rng);
        }
        creak *= 0.93;
        const rub = spring.next(signal.white(rng) * creak, 2300, 3).band;
        sample.* = works.next() + stock.next() * 0.8 + rub * 0.22;
    }
    signal.ends(out, 0.0005, 0.02);
    return out;
}

/// powder ms, ms from flint to bang, 1 in a yard that answers, weight 0 to 1, flint's loudness,
/// echo's loudness: flint scrapes the steel, the pan flares, then the ball leaves on a wave of its
/// own gas
fn shot(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const powder = ask.number(0, 2.6) / 1000;
    const late = ask.number(1, 16) / 1000;
    const in_yard = ask.number(2, 1) == 1;
    const heavy = ask.number(3, 0.5);
    const flint = ask.number(4, 0.4);
    const out = try signal.silence(ask.gpa, late + 0.2 + powder * 40);
    var barrel: Bank = .{};
    for ([_]f32{ 1, 3.02, 5.07, 7.1 }, [_]f32{ 1, 0.7, 0.45, 0.25 }) |ratio, loud| {
        barrel.add(330 * ratio * (0.0026 / powder), loud, 0.03 / @sqrt(ratio), 0, 0);
    }
    var steel: Bank = .forged(rng, 2300, 0.03, 6, 0.8);
    var spark: signal.Filter = .{};
    var pan: signal.Filter = .{};
    var gas: signal.Filter = .{};
    var low: signal.Filter = .{};
    steel.hit(1, 0.00005, 0.1);
    const bang = signal.samples_in(late);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const scrape = spark.next(signal.white(rng), 3900, 0.9).band * signal.decay(now, 0.014);
        const powder_lit: f32 = if (now > late * 0.4) 1 else 0;
        const flash = pan.next(signal.white(rng), 1300, 0.7).band * @min(now / late, 1) *
            signal.decay(now - late * 0.8, 0.05) * powder_lit;
        sample.* = (scrape + steel.next() * 0.35 + flash * 0.7) * flint;
        if (i < bang) continue;
        const since = now - late;
        if (i == bang) barrel.hit(1, 0.0002, 0);
        const wave = (1 - since / powder) * @exp(-since / powder);
        const top = 300 + 6200 * @exp(-since / (powder * 3.2));
        const push = @exp(-since / (powder * 5)) + 0.16 * @exp(-since / (powder * 16));
        const jet = gas.next(signal.white(rng), top, 0.6).low * push;
        const thump = low.next(wave, 150, 0.9).low * 5 * heavy;
        sample.* += std.math.tanh(wave * 2.4 + jet * 2.8 + thump + barrel.next() * 0.8);
    }
    signal.ends(out, 0.0003, 0.03);
    return if (in_yard) echoed(ask.gpa, out, ask.number(5, 0.5) * 2) else out;
}

const Wall = struct { ms: f32, loud: f32, hz_left: f32 };

const yard = [_]Wall{
    .{ .ms = 81, .loud = 0.34, .hz_left = 1500 },
    .{ .ms = 143, .loud = 0.24, .hz_left = 1000 },
    .{ .ms = 262, .loud = 0.12, .hz_left = 700 },
};

fn echoed(gpa: std.mem.Allocator, dry: Samples, by: f32) !Samples {
    const last = yard[yard.len - 1].ms / 1000;
    const out = try signal.silence(gpa, signal.seconds_at(dry.len) + last);
    signal.add(out, dry, 0, 1);
    for (yard) |wall| {
        var air: signal.Filter = .{};
        const start = signal.samples_in(wall.ms / 1000);
        for (out[start..][0..dry.len], dry) |*sample, value| {
            sample.* += air.next(value, wall.hz_left, 0.6).low * wall.loud * by;
        }
    }
    return out;
}

/// hz at its fastest, seconds, where it is fastest (0 to 1), the steel's singing, narrowness
fn swish(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(1, 0.12);
    const peak = ask.number(2, 0.6);
    const sings = ask.number(3, 0.3);
    const out = try signal.silence(ask.gpa, seconds + 0.25 * @min(sings * 4, 1));
    var edge: signal.Filter = .{};
    var back: signal.Filter = .{};
    var blade: Bank = .bar(rng, 38, 0.35);
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / seconds;
        const off = if (share < peak) (peak - share) / peak else (share - peak) / (1 - peak);
        const speed = if (share < 1) 1 - off * off * (3 - 2 * @min(off, 1)) else 0;
        const hz = ask.number(0, 1700) * (0.22 + 0.78 * speed);
        const noise = signal.white(rng);
        const wake = back.next(noise, hz * 2.3, 2).band;
        const air = edge.next(noise, hz, ask.number(4, 3)).band + 0.5 * wake;
        if (signal.chance(rng) < 0.02) {
            blade.hit(speed * speed * signal.white(rng), 0.00005, 0.1);
        }
        sample.* = air * speed * speed * 2 + blade.next() * sings;
    }
    signal.ends(out, 0.002, 0.01);
    return out;
}

/// 1 out, 0 in; seconds; ring ms of the free blade: steel rubs through a leather throat; drawn it
/// sings free at the end, home the hilt knocks on the mouth of the sheath
fn sheath(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const out_of_it = ask.number(0, 1) == 1;
    const seconds = ask.number(1, 0.14);
    const ring = ask.number(2, 420) / 1000;
    const rest = if (out_of_it) ring * 0.8 else 0.12;
    const out = try signal.silence(ask.gpa, seconds + rest);
    var blade: Bank = .bar(rng, 46, ring);
    var hilt: Bank = .forged(rng, 1250, 0.05, 8, 0.8);
    var throat: Bank = .ground(rng, .leather);
    var rub: signal.Filter = .{};
    const home = signal.samples_in(seconds);
    for (out, 0..) |*sample, i| {
        const share = @min(signal.seconds_at(i) / seconds, 1);
        const bare = if (out_of_it) share else 1 - share;
        if (i % 64 == 0) blade.touch(1 + 14 * (1 - bare) * (1 - bare));
        const pull = if (out_of_it) share else 1 - share * 0.6;
        const speed = if (share < 1) 0.35 + 0.65 * pull else 0;
        if (speed > 0 and signal.chance(rng) < 0.05) {
            blade.hit(signal.white(rng) * speed * 0.35, 0.00006, 0.1);
        }
        if (i == home and out_of_it) blade.hit(0.5, 0.00005, 0.2);
        if (i == home and !out_of_it) {
            hilt.hit(1, 0.00008, 0.1);
            throat.hit(2.2, 0.0006, 0.05);
        }
        const hiss = rub.next(signal.white(rng), 1100 + 2300 * bare, 1.1).band;
        sample.* = blade.next() + hilt.next() + throat.next() + hiss * speed * 0.55;
    }
    signal.ends(out, 0.004, 0.02);
    return out;
}

/// hz, ring ms, modes, contact us, brightness, 1 (one strike): a forged thing struck
fn iron(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const ring = ask.number(1, 200) / 1000;
    const out = try signal.silence(ask.gpa, ring * 0.95 + 0.03);
    // another piece of iron each take: one note under every blow is a toy
    const low = ask.number(0, 700) * (1 + 0.13 * signal.white(rng));
    const modes: usize = @intFromFloat(ask.number(2, 12));
    var body: Bank = .forged(rng, low, ring, modes, ask.number(4, 0.86));
    body.hit(1, ask.number(3, 60) / 1000000, signal.chance(rng) * 0.2);
    for (out) |*sample| sample.* = body.next();
    signal.ends(out, 0, 0.02);
    return out;
}

// a cast frame: no two lines in tune, each a slow beating pair, the low ones last longest
const frame = [_][3]f32{
    .{ 1, 1, 1 },         .{ 1.63, 0.8, 0.8 },   .{ 2.11, 0.9, 0.75 },  .{ 2.87, 0.65, 0.55 },
    .{ 3.74, 0.6, 0.42 }, .{ 4.69, 0.45, 0.33 }, .{ 6.1, 0.4, 0.24 },   .{ 7.83, 0.3, 0.17 },
    .{ 10.2, 0.24, 0.1 }, .{ 13.7, 0.2, 0.07 },  .{ 18.9, 0.16, 0.05 }, .{ 25.3, 0.12, 0.03 },
};

/// hz, ring ms, contact us: tons of cast iron struck through, the floor goes with it
fn dong(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const hz = ask.number(0, 118);
    const ring = ask.number(1, 1500) / 1000;
    const contact = ask.number(2, 180) / 1000000;
    const out = try signal.silence(ask.gpa, ring * 0.9);
    var bank: Bank = .{};
    for (frame) |mode| {
        const ratio, const loud, const lasts = mode;
        const apart = 1.1 + 3.2 * signal.chance(rng);
        bank.add(hz * ratio - apart / 2, loud, ring * lasts, 0, 0);
        bank.add(hz * ratio + apart / 2, loud * 0.7, ring * lasts * 0.9, 0, 0.1);
    }
    var grit: signal.Filter = .{};
    for (out, 0..) |*sample, i| {
        if (i == 0) bank.hit(1, contact, 0);
        if (i == 210) bank.hit(0.45, contact, 0);
        const now = signal.seconds_at(i);
        const crush = grit.next(signal.white(rng), 2600, 0.7).low * signal.decay(now, 0.03);
        sample.* = std.math.tanh((bank.next() + crush * 1.5) * 0.5);
    }
    signal.ends(out, 0, 0.1);
    return out;
}

/// strikes, seconds, 3 (earth): a pistol let go, stock and barrel by turns
fn tumble(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const strikes: usize = @intFromFloat(ask.number(0, 4));
    const seconds = ask.number(1, 0.35);
    const out = try signal.silence(ask.gpa, seconds + 0.2);
    var stock: Bank = .{};
    for ([_]f32{ 430, 790, 1240, 1930, 2650 }, [_]f32{ 1, 0.8, 0.6, 0.35, 0.2 }) |hz, loud| {
        stock.add(hz * (1 + 0.05 * signal.white(rng)), loud, 0.03, 1, 0);
    }
    var barrel: Bank = .forged(rng, 1180, 0.09, 9, 0.8);
    var under: Bank = .ground(rng, .earth);
    for (0..strikes) |k| {
        const share = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(strikes));
        const place = std.math.clamp(share + 0.1 * signal.white(rng), 0, 1);
        const force = (1 - 0.7 * share) * (0.6 + 0.4 * signal.chance(rng));
        const at = if (k == 0) 0 else signal.samples_in(seconds * place);
        out[at] = if (k % 2 == 0) force else -force;
    }
    for (out) |*sample| {
        const force = sample.*;
        if (force != 0) {
            stock.hit(if (force > 0) force else 0.3, 0.0003, 0.05);
            barrel.hit(if (force < 0) -force else 0.12, 0.00009, 0.1);
            under.hit(@abs(force) * 0.8, 0.0005, 0.05);
        }
        sample.* = stock.next() + barrel.next() * 0.8 + under.next();
    }
    signal.ends(out, 0, 0.02);
    return out;
}

test "each sound of his steel comes to rest, the same twice, a shot in a yard rings longer" {
    const test_makers = @import("test_makers.zig");
    const one_shot = [_]f32{ 2.7, 0, 0, 0.2, 0, 0.8 };
    try test_makers.sound_right(&makers, &.{
        &.{ 2, 34, 1300 },
        &.{ 2.1, 14, 0, 0.5, 0.3 },
        &.{ 700, 0.24, 0.15, 0.3, 4 },
        &.{ 0, 0.12, 300 },
        &.{ 380, 50, 14, 120, 0.9, 1 },
        &.{ 190, 950, 60 },
        &.{ 5, 0.34, 3 },
    });
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const maker = Maker.named(&makers, "shot").?;
    const dry = try maker.make(.{ .gpa = arena.allocator(), .numbers = &one_shot, .seed = 7 });
    var in_yard = one_shot;
    in_yard[2] = 1;
    const wet = try maker.make(.{ .gpa = arena.allocator(), .numbers = &in_yard, .seed = 7 });
    try std.testing.expectEqual(dry.len + signal.samples_in(0.262), wet.len);
}
