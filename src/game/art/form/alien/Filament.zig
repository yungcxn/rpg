//! a cord of the nerve: points with weight over the ground, held at one end or at both

/// x and y the ground it hangs over, its height; px of the world
p: [points]@Vector(3, f64) = @splat(@splat(0)),
old: [points]@Vector(3, f64) = @splat(@splat(0)),
/// how many of them it has: torn off it has fewer
n: u8 = points,
length: f64 = 1,
/// 0 slack, 1 it sings
tight: f64 = 0,
/// frames it has been drawn too long
sings: u8 = 0,
/// frames its two halves still have to find each other
gap: u8 = 0,
/// frames it glows where they met
glow: u8 = 0,

const Filament = @This();

const std = @import("std");
const trig = @import("engine:trig.zig");

pub const points = 16;

const low = 0.7;
const least = 0.6;
const falls = 0.5;
const rounds = 9;
/// how much of the way to its aim each of the last points goes, the last one first
const feels = [_]f64{ 0.3, 0.2, 0.12, 0.06 };

/// a frame: `to` null the far end is free, `aim` what it feels toward then
pub fn step(
    rope: *Filament,
    from: @Vector(3, f64),
    to: ?@Vector(3, f64),
    aim: ?@Vector(3, f64),
    clock: u32,
) void {
    const n = rope.n;
    const t: f64 = @floatFromInt(clock);
    for (rope.p[0..n], rope.old[0..n], 0..) |*p, *old, i| {
        const lies = p[2] <= low;
        const goes = (p.* - old.*) * splat(if (lies) 0.55 else 0.88);
        old.* = p.*;
        p.* += goes;
        p[2] = @max(least, p[2] - falls);
        if (lies) continue;
        const nth: f64 = @floatFromInt(i);
        p[0] += 0.05 * trig.sin(t * 0.09 + nth * 0.7);
        p[1] += 0.03 * trig.sin(t * 0.07 + nth * 0.5 + 1);
    }
    if (aim) |goal| for (feels, 1..) |share, back| {
        rope.p[n - back] += (goal - rope.p[n - back]) * splat(share);
    };
    const each = rope.length / @as(f64, @floatFromInt(n - 1));
    for (0..rounds) |_| {
        rope.p[0] = from;
        if (to) |held| rope.p[n - 1] = held;
        for (rope.p[0 .. n - 1], rope.p[1..n]) |*a, *b| {
            const way = b.* - a.*;
            const squared = @reduce(.Add, way * way);
            if (squared <= each * each) continue;
            const far = @sqrt(squared);
            const half = way * splat((far - each) / far * 0.5);
            a.* += half;
            b.* -= half;
        }
    }
    rope.p[0] = from;
    if (to) |held| rope.p[n - 1] = held;
}

pub fn splat(value: f64) @Vector(3, f64) {
    return @splat(value);
}

pub fn len(way: @Vector(3, f64)) f64 {
    return @sqrt(@reduce(.Add, way * way));
}

/// px along it from its first point to its last
pub fn run(rope: *const Filament) f64 {
    var out: f64 = 0;
    for (rope.p[0 .. rope.n - 1], rope.p[1..rope.n]) |a, b| out += len(b - a);
    return out;
}

/// point by point: whole, its KB would be a call of memcpy
pub fn take(rope: *Filament, other: *const Filament) void {
    inline for (0..points) |i| {
        rope.p[i] = other.p[i];
        rope.old[i] = other.old[i];
    }
    rope.n = other.n;
    rope.length = other.length;
    rope.tight = other.tight;
    rope.sings = other.sings;
    rope.gap = other.gap;
    rope.glow = other.glow;
}

/// slack and dark, its points stay until it is laid
pub fn begins(rope: *Filament, length: f64) void {
    rope.length = length;
    rope.tight = 0;
    rope.sings = 0;
    rope.gap = 0;
    rope.glow = 0;
}

/// laid anew along `way`, `n` points evenly far from each other, at rest; `way` is none of its own
pub fn lay(rope: *Filament, way: []const @Vector(3, f64), n: u8) void {
    var whole: f64 = 0;
    for (way[0 .. way.len - 1], way[1..]) |a, b| whole += len(b - a);
    var at: usize = 0;
    var gone: f64 = 0;
    for (rope.p[0..n], rope.old[0..n], 0..) |*p, *old, i| {
        const wanted = whole * @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(n - 1));
        var piece = len(way[at + 1] - way[at]);
        while (at + 2 < way.len and gone + piece < wanted) {
            gone += piece;
            at += 1;
            piece = len(way[at + 1] - way[at]);
        }
        const share = @min(1, (wanted - gone) / @max(0.001, piece));
        p.* = way[at] + (way[at + 1] - way[at]) * splat(share);
        old.* = p.*;
    }
    rope.n = n;
}

/// all of it at one place
pub fn gather(rope: *Filament, at: @Vector(3, f64)) void {
    rope.begins(2);
    rope.n = points;
    inline for (0..points) |i| {
        rope.p[i] = at;
        rope.old[i] = at;
    }
}

test "a rope laid anew keeps its ends and its points lie evenly along the way" {
    const t = std.testing;
    var rope: Filament = .{};
    rope.lay(&.{ .{ 0, 0, 0 }, .{ 10, 0, 0 }, .{ 10, 20, 0 } }, 16);
    try t.expectEqual(@Vector(3, f64){ 0, 0, 0 }, rope.p[0]);
    try t.expectEqual(@Vector(3, f64){ 10, 20, 0 }, rope.p[15]);
    try t.expectEqual(@Vector(3, f64){ 10, 0, 0 }, rope.p[5]);
    try t.expectApproxEqAbs(30, rope.run(), 1e-9);
}
