//! the blast table: the braced face of each blast kind as a quarter turn, a slot each

const vec = @import("engine").vec;
const Vec2 = @import("engine").vec.Vec2;

const types = @import("types.zig");

const Blasters = @This();

const max = types.max;
const no_slot = 255;
const faces = [4]Vec2{ .{ 0, 1 }, .{ -1, 0 }, .{ 0, -1 }, .{ 1, 0 } };

n: u8 = 0,
quarter: [max]u2 = @splat(0),
spun: [max]bool = @splat(false),
slot: [max]u8 = @splat(no_slot),

pub fn add(b: *Blasters, i: usize) void {
    b.slot[i] = b.n;
    b.n += 1;
}

pub fn has(b: *const Blasters, i: usize) bool {
    return b.slot[i] != no_slot;
}

pub fn cone(b: *const Blasters, i: usize) Vec2 {
    return faces[if (b.slot[i] == no_slot) 0 else b.quarter[b.slot[i]]];
}

pub fn turn(b: *Blasters, i: usize) void {
    b.quarter[b.slot[i]] +%= 1;
}

pub fn set_quarter(b: *Blasters, i: usize, q: u2) void {
    b.quarter[b.slot[i]] = q;
}

pub fn face_toward(b: *Blasters, i: usize, v: Vec2) void {
    var best: u2 = 0;
    var most: f32 = -2;
    for (faces, 0..) |f, q| {
        const dot = vec.dot(f, v);
        if (dot > most) {
            most = dot;
            best = @intCast(q);
        }
    }
    b.quarter[b.slot[i]] = best;
    b.spun[b.slot[i]] = true;
}
