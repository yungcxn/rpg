//! sheet cells of the crab: walk, jab, clamp, spin and their beats

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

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

pub fn one(tx: u8, ty: u8, frames: u8) EngineSheetStrip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = true };
}

pub fn strips(places: [3][2]u8, frames: u8) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const place = places[@min(@backingInt(d), 2)];
        var strip = one(place[0], place[1], frames);
        strip.flip = d == .left;
        out.set(d, strip);
    }
    return out;
}
