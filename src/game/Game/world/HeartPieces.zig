//! heart pieces lying in the world: taken once on touch, with a chime and a glint burst
const Game = @import("../../Game.zig");
const Interact = @import("Interact.zig");
const engine = @import("engine");

const glints = 8;
const glint_speed = 0.6;
const glint_z = 6;

pub fn touch(self: *Game) void {
    const feet = self.player.feet_middle();
    for (self.overworld.heart_piece_pos, 0..) |p, i| {
        if (self.progress.pieces_taken.isSet(i) or !Interact.in_tile(feet, p)) continue;
        self.progress.pieces_taken.set(i);
        self.add_heart_piece();
        self.sounds.insert(.heart_piece);
        const mid = @Vector(2, f32){
            p[0] + engine.layout.tile_px / 2,
            p[1] + engine.layout.tile_px / 2,
        };
        self.parts.burst(.glint, mid, glint_z, glints, glint_speed, 1.2);
    }
}

test "walking onto a piece takes it once: a piece counted, chime, glints, no second take" {
    const std = @import("std");
    const overworld = @import("../../world/overworld.zig");
    var g = Game.init_plain(&overworld.baked);
    try std.testing.expect(g.overworld.heart_piece_pos.len > 0);
    const p = g.overworld.heart_piece_pos[0];
    const before = g.skilltree.heart_pieces;
    g.player.place(p);
    const at = g.player.feet_middle();
    const half = engine.layout.tile_px / 2;
    g.player.place(.{ p[0] + half - (at[0] - p[0]), p[1] + half - (at[1] - p[1]) });
    touch(&g);
    try std.testing.expect(g.progress.pieces_taken.isSet(0));
    try std.testing.expect(g.sounds.contains(.heart_piece));
    try std.testing.expect(g.parts.count(.glint) > 0);
    try std.testing.expectEqual(before + 1, g.skilltree.heart_pieces);
    touch(&g);
    try std.testing.expectEqual(before + 1, g.skilltree.heart_pieces);
}
