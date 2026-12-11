//! what the ambience hears from where the player stands: the nearest water or buzz, the
// forest's side, a banger's hush

const std = @import("std");
const vecmath = @import("engine").vecmath;
const overworld = @import("../../world/overworld.zig");
const sfx = @import("../../audio/sfx.zig");
const mob_turn = @import("../fight/mob_turn.zig");
const Game = @import("../../Game.zig");

pub fn scared(self: *const Game, at: @Vector(2, f32)) bool {
    const blast = mob_turn.banger_blast;
    return self.hush.age < blast.hush_ticks and vecmath.near(at, self.hush.at, blast.hush_px);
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
    const to_side = @min(tx, overworld.w - 1 - tx);
    const to_end = @min(ty, overworld.h - 1 - ty);
    if (to_end <= to_side) return 0;
    return sfx.pan_of(if (tx < overworld.w / 2) -1000 else 1000);
}
