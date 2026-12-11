//! sheet cells of the survey tripod: walk, plant, kick, head and the beam chunks

const std = @import("std");
const engine = @import("engine");
const Strip = @import("engine").Strip;
const chunk = @import("../base/chunk.zig");
const art_sheet = @import("../base/sheet.zig");

const Cell = engine.frame.Cell;

pub const w = 3;
pub const feet_up = 4;
pub const walk = one(60, 3, 3);
pub const plant = one(82, 3, 1);
pub const kick = Strip.Strips.init(.{
    .down = one(85, 3, 2),
    .up = one(91, 3, 2),
    .right = one(97, 3, 2),
    .left = one(66, 7, 2),
});
pub const topple = one(73, 6, 2);
pub const death = one(79, 6, 3);
pub const fold = one(97, 6, 1);
pub const head = strips(.{ .{ 88, 6 }, .{ 48, 7 }, .{ 57, 7 } }, 3, w);
pub const Kick = enum(u8) { lift, stab };
pub const Head = enum(u8) { idle, droop, hurt };

fn one(tx: u8, ty: u8, frames: u8) Strip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3 };
}

pub fn strips(at: [3][2]u8, frames: u8, width: u8) Strip.Strips {
    var out: Strip.Strips = undefined;
    for (std.enums.values(Strip.Dir)) |d| {
        const a = at[@min(@backingInt(d), 2)];
        var s = one(a[0], a[1], frames);
        s.w = width;
        s.flip = d == .left;
        out.set(d, s);
    }
    return out;
}

pub fn chunk_cell(c: usize, r: u32, steep: bool, flip: bool) u32 {
    const at = engine.cell.at(
        @intCast(chunk.tx + r),
        @intCast(chunk.ty + 2 * c + @intFromBool(steep)),
    );
    var out: Cell = @bitCast(engine.cell.glowing(at));
    out.flip = flip;
    return @bitCast(out);
}

test "the beam chunks: px k of a chunk rising r at its offset, the rest clear" {
    for (chunk.colors, 0..) |c, row| for ([_]bool{ false, true }) |steep| {
        for (0..chunk.rises) |r| {
            const at: engine.frame.Cell = @bitCast(chunk_cell(row, @intCast(r), steep, false));
            for (0..engine.frame.tile_px) |major| for (0..engine.frame.tile_px) |minor| {
                const o = chunk.offset(@intCast(major), @intCast(r));
                const x, const y = if (steep) .{ minor, major } else .{ major, minor };
                const p = art_sheet.pixel(
                    @as(usize, at.tx) * engine.frame.tile_px + x,
                    @as(usize, at.ty) * engine.frame.tile_px + y,
                );
                try std.testing.expectEqual(if (minor == o) @as(u8, c) else 0, p);
            };
        }
    };
}
