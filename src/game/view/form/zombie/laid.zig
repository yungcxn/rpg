//! a shape the pen drew round his feet, laid on the world, turned over as his pictures are

const palette = @import("palette");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const Layer = @import("../../fight/Layer.zig");

pub fn lay(shape: *const ZombieShape, pen: Layer.Pen, at: [2]f32, flip: bool) void {
    var each = shape.drawn();
    while (each.next()) |own| {
        const x: f64 = @floatFromInt(across(own.x, flip));
        const y: f64 = @floatFromInt(own.y);
        pen.put(@as(f64, at[0]) + x, @as(f64, at[1]) + y, own.color);
    }
}

// a picture is turned over about the line his feet stand on, not about a px
fn across(x: i32, flip: bool) i32 {
    return if (flip) -x - 1 else x;
}

/// a blow has just met it: white between its lines
pub const struck = blk: {
    var out: [16]palette.Color = @splat(.snow);
    out[@backingInt(palette.Color.ink)] = .ink;
    out[@backingInt(palette.Color.clear)] = .clear;
    break :blk out;
};

test "what the pen lays lies on the picture beside it, turned over too" {
    const t = @import("std").testing;
    const layout = @import("engine:shader/layout.zig");
    const stored = @import("../../../art/base/stored.zig");
    const Him = @import("../../../player/form/zombie.zig").Him;
    const zombie_pack = @import("../../../art/form/zombie/pack.zig");
    const Tables = zombie_pack.Tables;
    const feet = [2]f32{ 200, 120 };
    const piece = Tables.pieces(&Tables.frames[Him.strip(.idle, 1, .right).first])[0];
    const plain = stored.standing(feet, @intCast(piece.body), piece.foot, false);
    const turned = stored.standing(feet, @intCast(piece.body), piece.foot, true);
    const size: layout.Size = @bitCast(plain.size);
    const wide = @as(i32, size.w) * layout.tile_px;
    // its first column is its last one turned over
    const first: i32 = @intFromFloat(plain.x - feet[0]);
    const last: i32 = @intFromFloat(turned.x - feet[0]);
    try t.expectEqual(first, across(first, false));
    try t.expectEqual(last + wide - 1, across(first, true));
}
