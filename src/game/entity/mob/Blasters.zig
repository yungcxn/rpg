//! the blast table: the braced face of each blast kind as a quarter turn, a slot each

const std = @import("std");
const entity_mob = @import("../mob.zig");
const fixed = @import("engine:fixed.zig");

const Blasters = @This();

const no_slot = 255;
// ways `one` long
const faces = [4]@Vector(2, i32){
    .{ 0, fixed.one },
    .{ -fixed.one, 0 },
    .{ 0, -fixed.one },
    .{ fixed.one, 0 },
};

n: u8 = 0,
quarter: [entity_mob.max]u2 = @splat(0),
spun: [entity_mob.max]bool = @splat(false),
// the bang standing was met by the player's guard: it reaches him no more
spent: [entity_mob.max]bool = @splat(false),
slot: [entity_mob.max]u8 = @splat(no_slot),

pub fn add(self: *Blasters, i: usize) void {
    self.slot[i] = self.n;
    self.n += 1;
}

pub fn has(self: *const Blasters, i: usize) bool {
    return self.slot[i] != no_slot;
}

pub fn cone(self: *const Blasters, i: usize) @Vector(2, i32) {
    return faces[if (self.slot[i] == no_slot) 0 else self.quarter[self.slot[i]]];
}

pub fn turn(self: *Blasters, i: usize) void {
    self.quarter[self.slot[i]] +%= 1;
}

pub fn set_quarter(self: *Blasters, i: usize, quarter: u2) void {
    self.quarter[self.slot[i]] = quarter;
}

pub fn is_spent(self: *const Blasters, i: usize) bool {
    return self.spent[self.slot[i]];
}

pub fn spend(self: *Blasters, i: usize) void {
    self.spent[self.slot[i]] = true;
}

pub fn face_toward(self: *Blasters, i: usize, direction: @Vector(2, i32)) void {
    var best: u2 = 0;
    var most: i64 = std.math.minInt(i64);
    for (faces, 0..) |face, quarter| {
        const dot = fixed.dot(face, direction);
        if (dot > most) {
            most = dot;
            best = @intCast(quarter);
        }
    }
    self.quarter[self.slot[i]] = best;
    self.spun[self.slot[i]] = true;
}
