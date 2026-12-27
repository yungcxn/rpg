//! a struck body: modes that keep ringing and take a new strike at any time, dulled while touched

const Bank = @This();

partials: [most]Partial = undefined,
len: usize = 0,

const std = @import("std");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");

const most = 24;

const Partial = struct {
    hz: f32,
    gain: f32,
    ring: f32,
    // how many times the shape goes round the rim, 0 the same everywhere
    round: f32,
    lean: f32,
    keep: f32,
    cos: f32,
    sin: f32,
    re: f32 = 0,
    im: f32 = 0,
};

/// a mode at `hz`, 60 db down after `ring` seconds
pub fn add(self: *Bank, hz: f32, gain: f32, ring: f32, round: f32, lean: f32) void {
    if (hz > 0.42 * signal.rate) return;
    self.partials[self.len] = .{
        .hz = hz,
        .gain = gain,
        .ring = ring,
        .round = round,
        .lean = lean,
        .keep = kept(ring, 1),
        .cos = @cos(std.math.tau * hz / signal.rate),
        .sin = @sin(std.math.tau * hz / signal.rate),
    };
    self.len += 1;
}

fn kept(ring: f32, by: f32) f32 {
    return @exp(-6.9078 * by / (ring * signal.rate));
}

/// what lies against it takes the ring away `by` times faster
pub fn touch(self: *Bank, by: f32) void {
    for (self.partials[0..self.len]) |*one| one.keep = kept(one.ring, by);
}

/// a push of `contact` seconds at `place` on the rim (turns): soft things wake only low modes
pub fn hit(self: *Bank, force: f32, contact: f32, place: f32) void {
    for (self.partials[0..self.len]) |*one| {
        const reach = 2.2 * one.hz * contact;
        // never quite nothing: two strikes of one coin differ in colour, not in being there
        const shape = 0.4 + 0.6 * @abs(@cos(std.math.tau * (one.round * place + one.lean)));
        one.re += force * one.gain * shape / (1 + reach * reach);
    }
}

pub fn mute(self: *Bank, share: f32) void {
    for (self.partials[0..self.len]) |*one| {
        one.re *= share;
        one.im *= share;
    }
}

pub fn next(self: *Bank) f32 {
    var sum: f32 = 0;
    for (self.partials[0..self.len]) |*one| {
        const re = (one.re * one.cos - one.im * one.sin) * one.keep;
        one.im = (one.re * one.sin + one.im * one.cos) * one.keep;
        one.re = re;
        sum += one.im;
    }
    return sum;
}

// a free round plate: its modes against the lowest, how loud, how often the shape goes round
const disk = [_][3]f32{
    .{ 1, 1, 2 },       .{ 1.73, 0.3, 0 }, .{ 2.324, 0.7, 3 }, .{ 3.905, 0.22, 1 },
    .{ 4.095, 0.4, 4 }, .{ 6.3, 0.26, 5 }, .{ 6.7, 0.12, 2 },  .{ 8.95, 0.16, 6 },
};

/// a coin: never quite round, so each shape stands twice, a few hz apart, and beats
pub fn coin(rng: *Rng, hz: f32, ring: f32) Bank {
    var bank: Bank = .{};
    for (disk) |mode| {
        const ratio, const gain, const round = mode;
        const at = hz * ratio * (1 + 0.006 * signal.white(rng));
        const lasts = ring * std.math.pow(f32, ratio, -0.85);
        const lean = signal.chance(rng);
        if (round == 0) {
            bank.add(at, gain, lasts, 0, 0);
            continue;
        }
        const apart = (3 + 12 * signal.chance(rng)) * @sqrt(ratio);
        bank.add(at - apart / 2, gain, lasts, round, lean);
        bank.add(at + apart / 2, gain * 0.8, lasts * 0.86, round, lean + 0.25);
    }
    return bank;
}

pub const Ground = enum { wood, earth, leather, bone };

/// what a thing lands on
pub fn ground(rng: *Rng, kind: Ground) Bank {
    // lowest hz, how far apart, how many, seconds the lowest rings, how fast the ring shortens
    const Shape = struct { f32, f32, usize, f32, f32 };
    const shape: Shape = switch (kind) {
        .wood => .{ 142.0, 1.36, 11, 0.13, 0.75 },
        .earth => .{ 96.0, 1.5, 6, 0.07, 1.0 },
        .leather => .{ 210.0, 1.45, 6, 0.03, 0.8 },
        .bone => .{ 620.0, 1.42, 7, 0.045, 0.7 },
    };
    const low, const step, const count, const ring, const short = shape;
    var bank: Bank = .{};
    var hz: f32 = low * (1 + 0.08 * signal.white(rng));
    var loud: f32 = 1;
    for (0..count) |_| {
        const lasts = ring * std.math.pow(f32, hz / low, -short);
        bank.add(hz, loud, lasts, 1, signal.chance(rng) * 0.2);
        hz *= step * (1 + 0.09 * signal.white(rng));
        loud *= 0.86;
    }
    return bank;
}

/// a bar free at both ends, a blade: `low` its first hz, only what the ear gets is kept
pub fn bar(rng: *Rng, low: f32, ring: f32) Bank {
    var bank: Bank = .{};
    for (3..22) |n| {
        const round: f32 = @floatFromInt(n);
        const root = (2 * round + 1) / 3.011;
        const hz = low * root * root * (1 + 0.012 * signal.white(rng));
        const loud = (0.4 + 0.6 * signal.chance(rng)) / @sqrt(round);
        const lasts = ring * std.math.pow(f32, hz / 1000, -0.55);
        bank.add(hz, loud, lasts, round, signal.chance(rng));
    }
    return bank;
}

/// forged iron: `count` modes from `low` up, no two gaps alike, each `bright` as loud as the last
pub fn forged(rng: *Rng, low: f32, ring: f32, count: usize, bright: f32) Bank {
    var bank: Bank = .{};
    var hz = low;
    var loud: f32 = 1;
    for (0..count) |_| {
        const lasts = ring * std.math.pow(f32, hz / low, -0.6);
        const off = 1 + 0.01 * signal.white(rng);
        bank.add(hz * off, loud, lasts, 1, signal.chance(rng) * 0.2);
        hz += low * (0.42 + 0.75 * signal.chance(rng));
        loud *= bright;
    }
    return bank;
}

fn loudest(bank: *Bank, samples: usize) f32 {
    var most_heard: f32 = 0;
    for (0..samples) |_| most_heard = @max(most_heard, @abs(bank.next()));
    return most_heard;
}

test "a coin rings on when struck, touched it is gone, a soft push wakes less of it" {
    const t = std.testing;
    var rng: Rng = .init(5);
    var free = coin(&rng, 2000, 0.4);
    var soft = free;
    try t.expectEqual(0, loudest(&free, 100));
    free.hit(1, 0.00004, 0);
    soft.hit(1, 0.001, 0);
    var held = free;
    const struck = loudest(&free, 1000);
    try t.expect(loudest(&soft, 1000) < struck / 4);
    held.touch(60);
    _ = loudest(&held, 1000);
    try t.expect(loudest(&held, 500) < loudest(&free, 500) / 100);
}

test "every body has its modes, none too high to be heard" {
    const t = std.testing;
    var rng: Rng = .init(9);
    for (std.enums.values(Ground)) |kind| try t.expect(ground(&rng, kind).len >= 6);
    const blade = bar(&rng, 46, 0.3);
    const iron = forged(&rng, 2300, 0.1, 14, 0.9);
    for ([_]Bank{ blade, iron }) |bank| {
        try t.expect(bank.len > 3);
        for (bank.partials[0..bank.len]) |one| try t.expect(one.hz <= 0.42 * signal.rate);
    }
}
