//! the blast table: the braced face of each blast kind as a quarter turn, a slot each

const std = @import("std");
const mob = @import("../mob.zig");
const engine_fixed = @import("engine:fixed.zig");

const Blasters = @This();

const no_slot = 255;
// ways `one` long
const faces = [4]engine_fixed.Vec{
    .{ 0, engine_fixed.one },
    .{ -engine_fixed.one, 0 },
    .{ 0, -engine_fixed.one },
    .{ engine_fixed.one, 0 },
};

n: u8 = 0,
quarter: [mob.max]u2 = @splat(0),
spun: [mob.max]bool = @splat(false),
slot: [mob.max]u8 = @splat(no_slot),

pub fn add(self: *Blasters, i: usize) void {
    self.slot[i] = self.n;
    self.n += 1;
}

pub fn has(self: *const Blasters, i: usize) bool {
    return self.slot[i] != no_slot;
}

pub fn cone(self: *const Blasters, i: usize) engine_fixed.Vec {
    return faces[if (self.slot[i] == no_slot) 0 else self.quarter[self.slot[i]]];
}

pub fn turn(self: *Blasters, i: usize) void {
    self.quarter[self.slot[i]] +%= 1;
}

pub fn set_quarter(self: *Blasters, i: usize, quarter: u2) void {
    self.quarter[self.slot[i]] = quarter;
}

pub fn face_toward(self: *Blasters, i: usize, direction: engine_fixed.Vec) void {
    var best: u2 = 0;
    var most: i64 = std.math.minInt(i64);
    for (faces, 0..) |face, quarter| {
        const dot = engine_fixed.dot(face, direction);
        if (dot > most) {
            most = dot;
            best = @intCast(quarter);
        }
    }
    self.quarter[self.slot[i]] = best;
    self.spun[self.slot[i]] = true;
}
