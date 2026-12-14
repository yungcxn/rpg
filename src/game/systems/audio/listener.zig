//! what the ambience hears from where the player stands: the nearest water or buzz, the
// forest's side, a banger's hush

const std = @import("std");
const overworld = @import("../../world/overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const Game = @import("../../Game.zig");
const engine = @import("engine");
const grid = @import("../../world/overworld/grid.zig");
const listener = @import("listener.zig");

pub fn scared(self: *const Game, at: @Vector(2, f32)) bool {
    const blast = mob_turn.banger_blast;
    return self.hush.age < blast.hush_ticks and engine.vecmath.near(
        at,
        self.hush.at,
        blast.hush_px,
    );
}

pub fn nearest(points: []const [2]f32, from: @Vector(2, f32)) ?@Vector(2, f32) {
    var best: ?@Vector(2, f32) = null;
    var best_d: f32 = std.math.floatMax(f32);
    for (points) |p| {
        const d = p - from;
        const dd = @reduce(.Add, d * d);
        if (dd < best_d) {
            best_d = dd;
            best = d;
        }
    }
    return best;
}

pub fn forest_side(tx: usize, ty: usize) i8 {
    const to_side = @min(tx, grid.w - 1 - tx);
    const to_end = @min(ty, grid.h - 1 - ty);
    if (to_end <= to_side) return 0;
    return sfx.pan_of(if (tx < grid.w / 2) -1000 else 1000);
}

test "the pond is heard from its nearest water tile, nothing without sources" {
    const t = std.testing;
    try t.expect(overworld.baked.water.len > 0);
    const w0 = overworld.baked.water[0];
    const d = listener.nearest(overworld.baked.water, .{ w0[0] - 30, w0[1] }).?;
    try t.expect(d[0] <= 30 and d[0] > 0);
    try t.expectEqual(@as(?@Vector(2, f32), null), listener.nearest(&.{}, .{ 0, 0 }));
}
