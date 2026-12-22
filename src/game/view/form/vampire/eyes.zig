//! the vampire's eyes flaring in a charge: the drawn body's own pink eye px turned to a peach core

// round 8 to 10 (kb/design/forms.txt): only on the body's eye px, steady, no spark off them

const layout = @import("engine:shader/layout.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const palette = @import("palette");

const eye = @backingInt(palette.Color.pink);
// an eye or two, a few px each
const most = 6;

/// `pen` put over the drawn `body` (a body with no eyes shown: nothing)
pub fn flare(pen: anytype, body: layout.Sprite) void {
    const cell: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    const w = @as(usize, size.w) * layout.tile_px;
    const h = @as(usize, size.h) * layout.tile_px;
    const left = @as(usize, cell.tx) * layout.tile_px;
    const top = @as(usize, cell.ty) * layout.tile_px;
    var lit: usize = 0;
    for (0..h) |y| for (0..w) |x| {
        if (base_sheet.pixel(left + x, top + y) != eye) continue;
        const shown: f64 = @floatFromInt(if (cell.flip) w - 1 - x else x);
        const row: f64 = @floatFromInt(y);
        pen.put(@floor(body.x) + shown, @floor(body.y) + row, .peach);
        lit += 1;
        if (lit == most) return;
    };
}
