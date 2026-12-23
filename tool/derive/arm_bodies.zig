//! the cyborg arms' bodies: each assets/cyborg/<arm>.png laid into its band of the widened sheet

const std = @import("std");
const png = @import("png");
const art = @import("art");
const arm_band = @import("arm_band");

const tile = art.Grid.tile_px;
const sheet_px = arm_band.sheet_w * @as(u32, tile);

/// the drawn sheet, normals or elevation at the whole sheet's width, its new columns clear
pub fn widened(arena: std.mem.Allocator, drawn: png.Rgba) !png.Rgba {
    if (drawn.w > sheet_px) return error.SheetPastTileRange;
    const out = try clear(arena, drawn.h);
    for (0..drawn.h) |y| {
        const row = drawn.px[y * drawn.w * 4 ..][0 .. drawn.w * 4];
        @memcpy(out.px[y * out.w * 4 ..][0..row.len], row);
    }
    return out;
}

/// the rows of bands under the drawn ones, clear
pub fn rows_under(arena: std.mem.Allocator) !png.Rgba {
    return clear(arena, arm_band.rows_under * tile);
}

fn clear(arena: std.mem.Allocator, h: u32) !png.Rgba {
    const px = try arena.alloc(u8, @as(usize, sheet_px) * h * 4);
    @memset(px, 0);
    return .{ .w = sheet_px, .h = h, .px = px };
}

/// the arm a png is named after
pub fn arm_of(path: []const u8) ?arm_band.Arm {
    return std.meta.stringToEnum(arm_band.Arm, std.fs.path.stem(path));
}

/// a png larger than its band is refused
pub fn lay(sheet: png.Rgba, arm: arm_band.Arm, bodies: png.Rgba) !void {
    const band = arm_band.bands.get(arm);
    if (bodies.w > arm_band.Band.w * tile or bodies.h > @as(u32, band.h()) * tile) {
        return error.LargerThanItsBand;
    }
    for (0..bodies.h) |y| for (0..bodies.w) |x| {
        const px = bodies.at(x, y);
        if (px[3] == 0) continue;
        const spot = sheet.at(@as(usize, band.tx) * tile + x, @as(usize, band.ty) * tile + y);
        if (spot[3] != 0) return error.BandDrawn;
        spot.* = px.*;
    };
}

test "bodies: laid at the band's corner; too large a png or a drawn band is refused" {
    const t = std.testing;
    var arena_state = std.heap.ArenaAllocator.init(t.allocator);
    defer arena_state.deinit();
    const arena = arena_state.allocator();
    try t.expectEqual(arm_band.Arm.staff, arm_of("assets/cyborg/staff.png").?);
    try t.expectEqual(null, arm_of("assets/cyborg/spoon.png"));
    var drawn_px = [_]u8{ 1, 2, 3, 255 };
    const drawn: png.Rgba = .{ .w = 1, .h = 1, .px = &drawn_px };
    const wide = try widened(arena, drawn);
    try t.expectEqual(sheet_px, wide.w);
    try t.expectEqual([4]u8{ 1, 2, 3, 255 }, wide.at(0, 0).*);
    try t.expectEqual([4]u8{ 0, 0, 0, 0 }, wide.at(1, 0).*);
    const sheet = try clear(arena, 256 * tile);
    try lay(sheet, .staff, drawn);
    const band = arm_band.bands.get(.staff);
    const corner = sheet.at(@as(usize, band.tx) * tile, @as(usize, band.ty) * tile);
    try t.expectEqual([4]u8{ 1, 2, 3, 255 }, corner.*);
    try t.expectError(error.BandDrawn, lay(sheet, .staff, drawn));
    const large: png.Rgba = .{ .w = arm_band.Band.w * tile + 1, .h = 1, .px = &.{} };
    try t.expectError(error.LargerThanItsBand, lay(sheet, .staff, large));
}
