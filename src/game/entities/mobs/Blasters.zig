//! the blast table: the braced face of each blast kind as a quarter turn, a slot each

const types = @import("types.zig");

const Blasters = @This();

const no_slot = 255;
const faces = [4]@Vector(2, f32){ .{ 0, 1 }, .{ -1, 0 }, .{ 0, -1 }, .{ 1, 0 } };

n: u8 = 0,
quarter: [types.max]u2 = @splat(0),
spun: [types.max]bool = @splat(false),
slot: [types.max]u8 = @splat(no_slot),

pub fn add(self: *Blasters, i: usize) void {
    self.slot[i] = self.n;
    self.n += 1;
}

pub fn has(self: *const Blasters, i: usize) bool {
    return self.slot[i] != no_slot;
}

pub fn cone(self: *const Blasters, i: usize) @Vector(2, f32) {
    return faces[if (self.slot[i] == no_slot) 0 else self.quarter[self.slot[i]]];
}

pub fn turn(self: *Blasters, i: usize) void {
    self.quarter[self.slot[i]] +%= 1;
}

pub fn set_quarter(self: *Blasters, i: usize, quarter: u2) void {
    self.quarter[self.slot[i]] = quarter;
}

pub fn face_toward(self: *Blasters, i: usize, direction: @Vector(2, f32)) void {
    var best: u2 = 0;
    var most: f32 = -2;
    for (faces, 0..) |face, quarter| {
        const dot = @reduce(.Add, face * direction);
        if (dot > most) {
            most = dot;
            best = @intCast(quarter);
        }
    }
    self.quarter[self.slot[i]] = best;
    self.spun[self.slot[i]] = true;
}
