//! the coin of cursed silver: tossed, dropped, poured, answering out of the dark

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Maker = @import("engine:audio/made/machine/Maker.zig");
const Rng = @import("engine:Rng.zig");
const Bank = @import("Bank.zig");
const seeded = @import("seeded.zig");

const Ask = Maker.Ask;
const Samples = signal.Samples;

pub const makers = [_]Maker{
    .{ .name = "clink", .make = seeded.by(0, clink) },
    .{ .name = "toss", .make = seeded.by(0, toss) },
    .{ .name = "drop", .make = seeded.by(0, drop) },
    .{ .name = "pour", .make = seeded.by(0, pour) },
    .{ .name = "answer", .make = seeded.by(0, answer) },
    .{ .name = "flutter", .make = seeded.by(0, flutter) },
};

// how long a push lasts, seconds: silver on silver, a thumb's nail
const metal = 0.00004;
const nail = 0.00012;

/// hz, its ring ms, hz of the other coin, the other's ring ms: two coins meet, 2 to 5 strikes in
/// 10 ms
fn clink(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const ring = ask.number(1, 600) / 1000;
    const other_ring = ask.number(3, 200) / 1000;
    const out = try signal.silence(ask.gpa, @max(ring, other_ring) * 0.8 + 0.02);
    var one: Bank = .coin(rng, ask.number(0, 2460), ring);
    var other: Bank = .coin(rng, ask.number(2, 3100), other_ring);
    var left = 2 + rng.next() % 4;
    var force: f32 = 1;
    var at: usize = 4;
    for (out, 0..) |*sample, i| {
        if (i == at and left > 0) {
            one.hit(force, metal, signal.chance(rng));
            other.hit(force * 0.7, metal, signal.chance(rng));
            force *= 0.35 + 0.4 * signal.chance(rng);
            left -= 1;
            at += signal.samples_in(0.0012 + 0.0035 * signal.chance(rng));
        }
        sample.* = one.next() + other.next();
    }
    return out;
}

/// hz, turns a second, ring ms, seconds in the air: the nail, then the ring that turns to the ear
/// and away; it goes up past the ear and comes back
fn toss(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(3, 0.363);
    const out = try signal.silence(ask.gpa, seconds);
    var coin: Bank = .coin(rng, ask.number(0, 2460), ask.number(2, 900) / 1000);
    var air: signal.Filter = .{};
    var skin: signal.Filter = .{};
    var phase: f32 = 0.2;
    const turns = ask.number(1, 22) * (1 + 0.08 * signal.white(rng));
    const struck = signal.samples_in(0.007);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        if (i == 0) coin.hit(0.12, nail, 0.1);
        if (i == struck) coin.hit(1, nail * 0.6, signal.chance(rng));
        const height = 4 * now / seconds * (1 - now / seconds);
        const faces = @abs(@cos(std.math.pi * signal.turn(&phase, turns * 2)));
        const near = 1 - 0.45 * height;
        const edge = 0.16 + 0.84 * faces * faces;
        const wind = air.next(signal.white(rng), 1900 + 900 * faces, 1.4).band * faces * faces;
        const thumb = skin.next(signal.white(rng), 1500, 0.8).low * signal.decay(now, 0.016);
        const turning = if (i < struck) 1 else edge;
        sample.* = (coin.next() * turning + wind * 0.05) * near + thumb * 0.5;
    }
    signal.ends(out, 0, 0.006);
    return out;
}

const most_bounces = 3;

const Strike = struct { at: f32, push: f32 };

/// hz, 6 (bone), ms of the first bounce, bounces, 0 (it never rolls), ring ms, the bone's loudness:
/// on its rim, tipped, up again
fn drop(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const contact = 0.00005;
    const bounces: usize = @intFromFloat(ask.number(3, 3));
    const ring = ask.number(5, 500) / 1000;
    const loud = ask.number(6, 0.5);
    var strikes: [2 * (most_bounces + 1)]Strike = undefined;
    var len: usize = 0;
    var lies: f32 = 0;
    var gap = ask.number(2, 130) / 1000;
    var force: f32 = 1;
    for (0..bounces + 1) |_| {
        strikes[len] = .{ .at = lies, .push = force };
        len += 1;
        // the other side of the rim comes down right after
        if (signal.chance(rng) < 0.6) {
            const after = 0.006 + 0.02 * signal.chance(rng) * gap / 0.13;
            strikes[len] = .{ .at = lies + after, .push = force * 0.5 };
            len += 1;
        }
        lies += gap;
        gap *= 0.42 + 0.45 * signal.chance(rng);
        force *= 0.5 + 0.35 * signal.chance(rng);
    }
    const out = try signal.silence(ask.gpa, lies + ring + 0.03);
    var coin: Bank = .coin(rng, ask.number(0, 2460), ring);
    var under: Bank = .ground(rng, .bone);
    var dust: signal.Filter = .{};
    var skin: f32 = 0;
    var next: usize = 0;
    var place = signal.chance(rng);
    for (out, 0..) |*sample, i| {
        while (next < len and signal.seconds_at(i) >= strikes[next].at) : (next += 1) {
            const push = strikes[next].push;
            coin.mute(0.72);
            coin.hit(push, contact, place);
            under.hit(push * loud, contact * 2, signal.chance(rng) * 0.1);
            skin = push * loud;
            place += 0.13 + 0.2 * signal.chance(rng);
        }
        skin *= 0.985;
        const grit = dust.next(signal.white(rng), 1700, 0.8).low;
        sample.* = coin.next() + under.next() + grit * skin * 0.35;
    }
    signal.ends(out, 0, 0.004);
    return out;
}

const Single = struct { at: f32, hz: f32, ring: f32, force: f32 };

// one coin of many: its own size and strike, a second touch right after, dull in the heap or free
fn lay(rng: *Rng, out: Samples, single: Single) void {
    var bank: Bank = .coin(rng, single.hz, single.ring);
    const again = signal.samples_in(0.0015 + 0.009 * signal.chance(rng));
    const third = again + signal.samples_in(0.002 + 0.02 * signal.chance(rng));
    const long = signal.samples_in(@min(single.ring * 1.1, 0.9)) + third;
    const start = signal.samples_in(single.at);
    for (out[start..@min(start + long, out.len)], 0..) |*sample, i| {
        if (i == 0) bank.hit(single.force, metal, signal.chance(rng));
        if (i == again) bank.hit(single.force * 0.55, metal, signal.chance(rng));
        if (i == third) bank.hit(single.force * 0.3, metal, signal.chance(rng));
        sample.* += bank.next();
    }
}

fn octaves(count: f32) f32 {
    return std.math.pow(f32, 2, count);
}

/// coins, seconds, front (1 even, 3 most at once), hz, spread octaves, ring ms in the heap, then
/// 0 0: none rings free, no chest under them
fn pour(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const count: usize = @intFromFloat(ask.number(0, 60));
    const seconds = ask.number(1, 0.6);
    const front = ask.number(2, 2);
    const hz = ask.number(3, 2460);
    const spread = ask.number(4, 0.8);
    const ring = ask.number(5, 35) / 1000;
    const out = try signal.silence(ask.gpa, seconds + (ring * 1.3 + 0.03));
    for (0..count) |k| {
        // spread over the time by rank, so no hole opens, yet no two gaps alike
        const late = if (k == 0) 0 else signal.chance(rng) * 1.6;
        const rank = (@as(f32, @floatFromInt(k)) + late) / @as(f32, @floatFromInt(count));
        const at = seconds * std.math.pow(f32, @min(rank, 1), front);
        const own = hz * octaves(spread * (signal.chance(rng) - 0.4));
        const heavy = std.math.pow(f32, signal.chance(rng), 2.2);
        // whether it rings free
        seeded.skip(rng, 1);
        const long = ring * (0.5 + signal.chance(rng));
        lay(rng, out, .{ .at = at, .hz = own, .ring = long, .force = 0.12 + 0.88 * heavy });
        // its push on the chest
        seeded.skip(rng, 1);
    }
    signal.ends(out, 0, 0.02);
    return out;
}

/// hz, coins, seconds, ring ms, far (hz left of the farthest): they ring one after another out of
/// the dark, each its own way off
fn answer(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const count: usize = @intFromFloat(ask.number(1, 4));
    const seconds = ask.number(2, 0.8);
    const ring = ask.number(3, 500) / 1000;
    const far = ask.number(4, 1500);
    const out = try signal.silence(ask.gpa, seconds + ring * 0.8);
    const alone = try ask.gpa.alloc(f32, out.len);
    for (0..count) |k| {
        const share = (@as(f32, @floatFromInt(k)) + 0.6 * signal.chance(rng)) /
            @as(f32, @floatFromInt(count));
        const hz = ask.number(0, 2460) * octaves(0.8 * (signal.chance(rng) - 0.5));
        const force = 0.4 + 0.6 * signal.chance(rng);
        @memset(alone, 0);
        lay(rng, alone, .{ .at = share * seconds, .hz = hz, .ring = ring, .force = force });
        var air: signal.Filter = .{};
        const reach = far * std.math.pow(f32, 6000 / far, signal.chance(rng));
        for (out, alone) |*sample, value| sample.* += air.next(value, reach, 0.6).low;
    }
    signal.ends(out, 0, 0.03);
    return out;
}

/// turns a second, seconds, hz of the air: the wind of a big thing turning
fn flutter(ask: Ask, rng: *Rng) Maker.Error!Samples {
    const seconds = ask.number(1, 0.3);
    const out = try signal.silence(ask.gpa, seconds);
    var air: signal.Filter = .{};
    var phase: f32 = 0;
    for (out, 0..) |*sample, i| {
        const share = signal.seconds_at(i) / seconds;
        const blade = @abs(@sin(std.math.pi * signal.turn(&phase, ask.number(0, 9))));
        const push = std.math.pow(f32, blade, 3);
        const band = ask.number(2, 700) * (0.6 + 0.9 * push);
        const wind = air.next(signal.white(rng), band, 1.6).band;
        sample.* = wind * push * @sin(std.math.pi * share);
    }
    return out;
}

test "each of the coin's sounds comes to rest, the same twice, a toss as long as its flight" {
    const test_makers = @import("test_makers.zig");
    try test_makers.sound_right(&makers, &.{
        &.{ 1330, 1200, 1420, 1000 },
        &.{ 2100, 17, 500, 0.363 },
        &.{ 380, 6, 90, 3, 0, 170, 0.8 },
        &.{ 160, 1, 1.6, 1900, 0.9, 60, 0, 0 },
        &.{ 1500, 16, 1, 800, 700 },
        &.{ 7, 0.26, 560 },
    });
    var arena: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena.deinit();
    const up = try Maker.named(&makers, "toss").?.make(.{
        .gpa = arena.allocator(),
        .numbers = &.{ 2100, 17, 500, 0.363 },
        .seed = 7,
    });
    try std.testing.expectEqual(signal.samples_in(0.363), up.len);
}
