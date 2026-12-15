//! sheet cells of the kite and its reel (workfiles art/kite/sheet.txt): 32 px cells, root at 16,27

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

pub const w = 2;
pub const feet_up = 5;
pub const crawl = strips(.{ .{ 36, 117 }, .{ 44, 117 }, .{ 52, 117 } }, 4);
pub const wind = strips(.{ .{ 60, 117 }, .{ 68, 117 }, .{ 76, 117 } }, 4);
pub const haul = strips(.{ .{ 84, 117 }, .{ 86, 117 }, .{ 88, 117 } }, 1);
pub const stall = strips(.{ .{ 90, 117 }, .{ 92, 117 }, .{ 94, 117 } }, 1);
pub const gust = one(44, 119, 4, false);

fn one(tx: u8, ty: u8, frames: u8, glow: bool) EngineSheetStrip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = glow };
}

fn strips(places: [3][2]u8, frames: u8) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const place = places[@min(@backingInt(d), 2)];
        var strip = one(place[0], place[1], frames, true);
        strip.flip = d == .left;
        out.set(d, strip);
    }
    return out;
}
