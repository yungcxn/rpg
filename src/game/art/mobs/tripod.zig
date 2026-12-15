//! sheet cells of the survey tripod: walk, plant, kick, head and the beam chunks

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const base_chunk = @import("../base/chunk.zig");
const base_sheet = @import("../base/sheet.zig");

pub const w = 3;
pub const feet_up = 4;
pub const walk = one(60, 3, 3);
pub const plant = one(82, 3, 1);
pub const kick = EngineSheetStrip.Strips.init(.{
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

fn one(tx: u8, ty: u8, frames: u8) EngineSheetStrip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3 };
}

pub fn strips(places: [3][2]u8, frames: u8, width: u8) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const place = places[@min(@backingInt(d), 2)];
        var strip = one(place[0], place[1], frames);
        strip.w = width;
        strip.flip = d == .left;
        out.set(d, strip);
    }
    return out;
}

pub fn chunk_cell(color_row: usize, rise: u32, steep: bool, flip: bool) u32 {
    const cell = engine_sheet_cell.at(
        @intCast(base_chunk.tx + rise),
        @intCast(base_chunk.ty + 2 * color_row + @intFromBool(steep)),
    );
    var out: engine_shaders_layout.Cell = @bitCast(engine_sheet_cell.glowing(cell));
    out.flip = flip;
    return @bitCast(out);
}

test "the beam chunks: px k of a chunk rising r at its offset, the rest clear" {
    for (base_chunk.colors, 0..) |c, row| for ([_]bool{ false, true }) |steep| {
        for (0..base_chunk.rises) |r| {
            const at: engine_shaders_layout.Cell =
                @bitCast(chunk_cell(row, @intCast(r), steep, false));
            for (0..engine_shaders_layout.tile_px) |major| {
                for (0..engine_shaders_layout.tile_px) |minor| {
                    const o = base_chunk.offset(@intCast(major), @intCast(r));
                    const x, const y = if (steep) .{ minor, major } else .{ major, minor };
                    const p = base_sheet.pixel(
                        @as(usize, at.tx) * engine_shaders_layout.tile_px + x,
                        @as(usize, at.ty) * engine_shaders_layout.tile_px + y,
                    );
                    try std.testing.expectEqual(if (minor == o) @as(u8, c) else 0, p);
                }
            }
        }
    };
}
