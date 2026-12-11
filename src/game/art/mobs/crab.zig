//! sheet cells of the crab: walk, jab, clamp, spin and their beats

const std = @import("std");
const strip_file = @import("engine").strip;

const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;

pub const w = 4;
pub const feet_up = 7;
pub const walk = strips(.{ .{ 48, 86 }, .{ 64, 86 }, .{ 80, 86 } }, 4);
pub const idle = strips(.{ .{ 96, 86 }, .{ 96, 88 }, .{ 88, 92 } }, 2);
pub const jab = strips(.{ .{ 48, 88 }, .{ 64, 88 }, .{ 80, 88 } }, 4);
pub const clamp = strips(.{ .{ 48, 90 }, .{ 64, 90 }, .{ 48, 92 } }, 4);
pub const hurt = strips(.{ .{ 80, 90 }, .{ 92, 90 }, .{ 64, 92 } }, 3);
pub const spin = one(48, 33, 4);
pub const back = one(96, 92, 2);
pub const death = one(76, 92, 3);
pub const Jab = enum(u8) { wind, shiver, snap, recover };
pub const Clamp = enum(u8) { wind, snap, gap, recover };
pub const Hurt = enum(u8) { hit, dazed };

pub fn one(tx: u8, ty: u8, frames: u8) Strip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = true };
}

pub fn strips(at: [3][2]u8, frames: u8) Strips {
    var out: Strips = undefined;
    for (std.enums.values(Dir)) |d| {
        const a = at[@min(@backingInt(d), 2)];
        var s = one(a[0], a[1], frames);
        s.flip = d == .left;
        out.set(d, s);
    }
    return out;
}
