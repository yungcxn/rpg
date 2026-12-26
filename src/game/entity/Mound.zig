//! a round thing that rose out of the ground: nothing gets nearer to its middle than its foot

const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const tile_grid = @import("engine:tile/grid.zig");
const world_grid = @import("../world/grid.zig");

/// its middle on the ground, subpixels
at: @Vector(2, i32),
/// px to its foot, to the side and down the ground
wide: i32,
deep: i32,

const Mound = @This();

pub fn holds(self: *const Mound, point: @Vector(2, i32)) bool {
    return self.inside(point, 0, 0) != null;
}

/// most tiles `tiles` gives: the widest mound over as many as it can touch
pub const most_tiles = 8 * 6;

/// the tiles whose middle it covers that are free in `solid`: closed to all that flies by itself
pub fn tiles(
    self: *const Mound,
    solid: *const world_grid.Tiles.Solid,
    out: *[most_tiles]u32,
) []const u32 {
    const at = fixed.px(self.at);
    const half = layout.tile_px / 2;
    var n: usize = 0;
    var row = tile_grid.tile_of(at[1] - self.deep);
    while (row <= tile_grid.tile_of(at[1] + self.deep)) : (row += 1) {
        var column = tile_grid.tile_of(at[0] - self.wide);
        while (column <= tile_grid.tile_of(at[0] + self.wide)) : (column += 1) {
            if (world_grid.Tiles.is_solid_in(solid, column, row)) continue;
            const corner = tile_grid.corner_of(.{ column, row });
            const middle = fixed.from_px(.{ corner[0] + half, corner[1] + half });
            // a tile it covers half of counts
            if (self.inside(middle, half, half) == null) continue;
            out[n] = @intCast(row * world_grid.w + column);
            n += 1;
        }
    }
    return out[0..n];
}

/// where what stands at `point`, `side` px wide and `down` px deep about it, has to go to be out
/// of it; null: it is
pub fn way_out(self: *const Mound, point: @Vector(2, i32), side: i32, down: i32) ?@Vector(2, i32) {
    const share, const off = self.inside(point, side, down) orelse return null;
    // right in its middle: to the side
    if (share < 0.02) return self.at + fixed.from_px(.{ self.wide + side, 0 });
    return self.at + fixed.from_floats(.{ off[0] / share, off[1] / share });
}

fn inside(
    self: *const Mound,
    point: @Vector(2, i32),
    side: i32,
    down: i32,
) ?struct { f32, [2]f32 } {
    const off = fixed.to_float(point - self.at);
    const x = off[0] / @as(f32, @floatFromInt(self.wide + side));
    const y = off[1] / @as(f32, @floatFromInt(self.deep + down));
    const share = @sqrt(x * x + y * y);
    return if (share < 1) .{ share, off } else null;
}

test "what stands in it goes straight out to its foot, what is out of it stays" {
    const t = @import("std").testing;
    const mound: Mound = .{ .at = fixed.from_px(.{ 100, 100 }), .wide = 20, .deep = 12 };
    try t.expect(mound.holds(fixed.from_px(.{ 110, 104 })));
    try t.expect(!mound.holds(fixed.from_px(.{ 100, 113 })));
    try t.expectEqual(null, mound.way_out(fixed.from_px(.{ 126, 100 }), 5, 0));
    const out = mound.way_out(fixed.from_px(.{ 90, 100 }), 5, 0).?;
    try t.expectEqual([2]i32{ 75, 100 }, @as([2]i32, fixed.px(out)));
    const middle = mound.way_out(mound.at, 5, 0).?;
    try t.expect(fixed.px(middle)[0] == 125);
}
