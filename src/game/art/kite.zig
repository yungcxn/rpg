//! sheet cells of the kite and its reel (agent/art/kite/sheet.txt): 32 px cells, root at 16,27

const std = @import("std");
const strip_file = @import("strip.zig");

const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;

pub const w = 2;
pub const feet_up = 5;
pub const crawl = strips(.{ .{ 36, 117 }, .{ 44, 117 }, .{ 52, 117 } }, 4);
pub const wind = strips(.{ .{ 60, 117 }, .{ 68, 117 }, .{ 76, 117 } }, 4);
pub const haul = strips(.{ .{ 84, 117 }, .{ 86, 117 }, .{ 88, 117 } }, 1);
pub const stall = strips(.{ .{ 90, 117 }, .{ 92, 117 }, .{ 94, 117 } }, 1);
pub const calm = strips(.{ .{ 96, 117 }, .{ 98, 117 }, .{ 100, 117 } }, 1);
pub const ride = one(36, 119, 4, false);
pub const gust = one(44, 119, 4, false);
pub const dive = one(52, 119, 2, false);

fn one(tx: u8, ty: u8, frames: u8, glow: bool) Strip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = glow };
}

fn strips(at: [3][2]u8, frames: u8) Strips {
    var out: Strips = undefined;
    for (std.enums.values(Dir)) |d| {
        const a = at[@min(@backingInt(d), 2)];
        var s = one(a[0], a[1], frames, true);
        s.flip = d == .left;
        out.set(d, s);
    }
    return out;
}
