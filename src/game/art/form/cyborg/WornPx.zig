//! the px of a body off the sheet, the cyborg's as the level he wears has them

const WornPx = @This();

const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const base_sheet = @import("../../base/sheet.zig");
const stored = @import("../../base/stored.zig");
const worn_pack = @import("worn_pack.zig");

shown: layout.Cell,
wide: usize,
tall: usize,
/// `px` holds his level's body, else he is the sheet's own
worn: bool,
px: stored.Px,

/// set in place: a value of it is 3 KB to copy; `body` the sheet's frame of him
pub fn read(out: *WornPx, level: u8, body: layout.Sprite) void {
    const size: layout.Size = @bitCast(body.size);
    out.shown = @bitCast(body.cell);
    out.wide = @as(usize, size.w) * layout.tile_px;
    out.tall = @as(usize, size.h) * layout.tile_px;
    out.worn = false;
    if (level < worn_pack.first) return;
    const own = worn_pack.table.shown(level, .{ out.shown.tx, out.shown.ty }) orelse return;
    out.px.read(@intCast(own.body), own.foot);
    out.worn = true;
}

/// the px as it is seen, turned over or not, from the cell's upper left; clear past it
pub fn at(own: *const WornPx, x: usize, y: usize) palette.Color {
    if (x >= own.wide or y >= own.tall) return .clear;
    const across = if (own.shown.flip) own.wide - 1 - x else x;
    if (own.worn) return own.px.at(
        @as(i32, @intCast(across)) - @as(i32, @intCast(own.wide / 2)),
        @as(i32, @intCast(y)) - @as(i32, @intCast(own.tall)),
    );
    return @fromBackingInt(@intCast(base_sheet.pixel(
        @as(usize, own.shown.tx) * layout.tile_px + across,
        @as(usize, own.shown.ty) * layout.tile_px + y,
    )));
}
