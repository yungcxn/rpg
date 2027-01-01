//! the zombie in the game: petals off the blackthorn that grows out of him

const fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const Player = @import("../../Player.zig");
const player_form_zombie = @import("../../player/form/zombie.zig");
const player_form_zombie_old_wound = @import("../../player/form/zombie/old_wound.zig");
const zombie_pack = @import("../../art/form/zombie/pack.zig");

// ticks from one petal to the next: at the first level it has no flower
const petal_every = [zombie_pack.levels]?u16{ null, 108, 44 };
const petals_turn = 4;

/// in and back he has sounds and things of his own (zombie/OldWound.zig)
pub fn own_change(player: *const Player) bool {
    return player_form_zombie_old_wound.changes(player);
}

/// after the player's update
pub fn step(scene: Scene, _: bool) void {
    const player = scene.player;
    if (player.form != .zombie or player.mode == .morph) return;
    // a constant's multiply each, no divide
    const petal = switch (player_form_zombie.body_level(player)) {
        inline 1...zombie_pack.levels => |own| petal: {
            const every = petal_every[own - 1] orelse return;
            if (scene.tick % every != 0) return;
            break :petal scene.tick / every % petals_turn;
        },
        else => unreachable,
    };
    const nth: f32 = @floatFromInt(petal);
    const side: f32 = if (player.dir == .left) -1 else 1;
    const out = [2]f32{ side * (nth * 5 - 10), 1 };
    const at = player.feet_middle() + fixed.from_floats(out);
    scene.parts.emit(.petal, at, 22 - nth, .{ 0.1, 0, 0 });
}

test "petals fall off him from the second level on, more at the last" {
    const t = @import("std").testing;
    const Game = @import("../../Game.zig");
    var fell: [zombie_pack.levels]usize = undefined;
    for (&fell, 1..) |*n, level| {
        var game = Game.init_plain();
        game.player.form = .zombie;
        game.player.zombie.body = @intCast(level);
        for (0..432) |tick| {
            game.tick = @intCast(tick);
            step(game.make_scene(), false);
        }
        n.* = game.parts.count(.petal);
    }
    try t.expectEqual([_]usize{ 0, 4, 10 }, fell);
}
