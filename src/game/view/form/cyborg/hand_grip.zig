//! his hand in the world for the body shown now, and the fist drawn closed over what it holds

const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Hands = @import("../../../art/form/cyborg/Hands.zig");
const arm_band = @import("../../../art/form/cyborg/arm_band.zig");
const base_sheet = @import("../../../art/base/sheet.zig");
const cyborg_ink = @import("../../../art/form/cyborg/ink.zig");

const cell_px = arm_band.cell * layout.tile_px;
// his feet in a body's cell (arm_band.zig)
const feet_in_cell = [2]f64{ 24, 46 };

pub fn feet_of(body: layout.Sprite) [2]f64 {
    return .{ @round(body.x) + feet_in_cell[0], @round(body.y) + feet_in_cell[1] };
}

/// null: the body shown is none of the arm's own (he stands, he is hurt)
pub fn at(
    arm: arm_band.Arm,
    hands: *const Hands,
    which: Hands.Which,
    body: layout.Sprite,
    dir: SheetStrip.Dir,
) ?[2]f64 {
    const shown: layout.Cell = @bitCast(body.cell);
    const spot = arm_band.bands.get(arm).spot_at(shown.tx, shown.ty) orelse return null;
    const hand = hands.at(which, dir, spot);
    const feet = feet_of(body);
    return .{ feet[0] + hand[0], feet[1] + hand[1] };
}

/// an angle of the strips (0 ahead, -90 up as he faces right) on the screen; from the front and
/// behind ahead is down and up the screen, a rise leans to his right hand
pub fn turned(dir: SheetStrip.Dir, deg: f64) f64 {
    return switch (dir) {
        .right => deg,
        .left => 180 - deg,
        .down => 90 - deg,
        .up => -90 + deg,
    };
}

/// the body's own px round the hand, over what was drawn there
pub fn close(on: anytype, body: layout.Sprite, hand: [2]f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const shown: layout.Cell = @bitCast(body.cell);
    const left = @round(body.x);
    const top = @round(body.y);
    const box = 2;
    var dy: f64 = -box;
    while (dy <= box) : (dy += 1) {
        var dx: f64 = -box;
        while (dx <= box) : (dx += 1) {
            if (@abs(dx) + @abs(dy) > box) continue;
            const x = hand[0] + dx - left;
            const y = hand[1] + dy - top;
            if (x < 0 or y < 0 or x >= cell_px or y >= cell_px) continue;
            const across: usize = @intFromFloat(if (shown.flip) cell_px - 1 - x else x);
            const index = base_sheet.pixel(
                @as(usize, shown.tx) * layout.tile_px + across,
                @as(usize, shown.ty) * layout.tile_px + @as(usize, @intFromFloat(y)),
            );
            const color: palette.Color = @fromBackingInt(@intCast(index));
            pen.put(hand[0] + dx, hand[1] + dy, color);
        }
    }
}

/// a flat, dithered copy of the body shown, `off` px from it: where he just was
pub fn ghost(on: anytype, body: layout.Sprite, off: [2]f64, color: palette.Color, keep: f64) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const shown: layout.Cell = @bitCast(body.cell);
    const left = @round(body.x) + @round(off[0]);
    const top = @round(body.y) + @round(off[1]);
    for (0..cell_px) |row| for (0..cell_px) |column| {
        const across = if (shown.flip) cell_px - 1 - column else column;
        const index = base_sheet.pixel(
            @as(usize, shown.tx) * layout.tile_px + across,
            @as(usize, shown.ty) * layout.tile_px + row,
        );
        const x = left + @as(f64, @floatFromInt(column));
        const y = top + @as(f64, @floatFromInt(row));
        if (index != 0 and pen.kept(x, y, keep)) pen.put(x, y, color);
    };
}

test "grip: the hand stands where the body's cell has it, left mirrored; no arm's body no hand" {
    const t = @import("std").testing;
    const cell = @import("engine:sheet/cell.zig");
    const hands: Hands = .{ .fist = .{ &.{.{ 9, -20 }}, &.{.{ 2, -9 }}, &.{.{ 1, -8 }} } };
    const band = arm_band.bands.get(.staff);
    const body = cell.sprite(76, 54, cell.at(band.tx, band.ty), 3, 3);
    try t.expectEqual([2]f64{ 109, 80 }, at(.staff, &hands, .fist, body, .right).?);
    try t.expectEqual([2]f64{ 90, 80 }, at(.staff, &hands, .fist, body, .left).?);
    try t.expectEqual([2]f64{ 102, 91 }, at(.staff, &hands, .fist, body, .down).?);
    const idle = cell.sprite(76, 54, cell.at(0, 26), 3, 3);
    try t.expectEqual(null, at(.staff, &hands, .fist, idle, .right));
    try t.expectEqual(@as(f64, 180), turned(.left, 0));
}
