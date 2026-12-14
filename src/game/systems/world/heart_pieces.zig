//! heart pieces lying in the world: taken once on touch, with a chime and a glint burst
const Game = @import("../../Game.zig");
const interact = @import("interact.zig");
const engine = @import("engine");
const overworld = @import("../../world/overworld.zig");

const glints = 8;
const glint_speed = 0.6;
const glint_z = 6;

pub fn touch(game: *Game) void {
    const feet = game.player.feet_middle();
    for (overworld.baked.heart_piece_pos, 0..) |spot, i| {
        if (game.progress.pieces_taken.isSet(i) or !interact.in_tile(feet, spot)) continue;
        game.progress.pieces_taken.set(i);
        game.add_heart_piece();
        game.sounds.insert(.heart_piece);
        const mid = @Vector(2, f32){
            spot[0] + engine.layout.tile_px / 2,
            spot[1] + engine.layout.tile_px / 2,
        };
        game.parts.burst(.glint, mid, glint_z, glints, glint_speed, 1.2);
    }
}

test "walking onto a piece takes it once: a piece counted, chime, glints, no second take" {
    const std = @import("std");
    var game = Game.init_plain();
    try std.testing.expect(overworld.baked.heart_piece_pos.len > 0);
    const spot = overworld.baked.heart_piece_pos[0];
    const before = game.skilltree.heart_pieces;
    game.player.place(spot);
    const at = game.player.feet_middle();
    const half = engine.layout.tile_px / 2;
    game.player.place(.{ spot[0] + half - (at[0] - spot[0]), spot[1] + half - (at[1] - spot[1]) });
    touch(&game);
    try std.testing.expect(game.progress.pieces_taken.isSet(0));
    try std.testing.expect(game.sounds.contains(.heart_piece));
    try std.testing.expect(game.parts.count(.glint) > 0);
    try std.testing.expectEqual(before + 1, game.skilltree.heart_pieces);
    touch(&game);
    try std.testing.expectEqual(before + 1, game.skilltree.heart_pieces);
}
