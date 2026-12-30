//! what he tears out of the ground, in the colours of the ground he tore it out of

const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const form_pack = @import("form_pack");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const bare_ground = @import("../pirate/bare_ground.zig");

/// `mark`, one that lies on the ground at `at`, world px
pub fn piece(mark: form_pack.Piece, at: [2]f32) form_pack.Piece {
    return if (bare_ground.is_bare(.{ at[0], at[1] })) mark.on_bare_ground() else mark;
}

/// `mark` as it lies there; water closes over it
pub fn lying(mark: form_pack.Piece, at: [2]f32, flip: bool) layout.Sprite {
    const placed = player_form_zombie.placed_piece(piece(mark, at), at, flip);
    return cell.of_earth(cell.flat(placed));
}

/// `mark` laid under all that stands
pub fn lay(sorted: *Sorted, mark: form_pack.Piece, at: [2]f32, flip: bool) void {
    sorted.add_ground(lying(mark, at, flip));
}

test "a torn piece lies flat, says that it is earth and is the same body still" {
    const t = @import("std").testing;
    const mark: form_pack.Piece = .{ .body = 3, .foot = .{ 2, 5 }, .layer = 0 };
    for ([_]bool{ false, true }) |flip| {
        const at = [2]f32{ 40, 60 };
        const placed = player_form_zombie.placed_piece(piece(mark, at), at, flip);
        const torn = lying(mark, at, flip);
        const own: layout.Cell = @bitCast(torn.cell);
        const how: layout.Fade = @bitCast(own.tint);
        try t.expect(own.shimmer and own.ticks == 0 and how.of_earth and how.stays);
        try t.expect(own.flip == flip and @as(layout.Size, @bitCast(torn.size)).flat);
        try t.expectEqual(layout.body_of(placed), layout.body_of(torn));
        try t.expectEqual([2]f32{ placed.x, placed.y }, [2]f32{ torn.x, torn.y });
    }
}
