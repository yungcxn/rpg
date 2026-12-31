//! the iron on his wrist and his ankle: where it is, how many chains of his own he drags by it

const Player = @import("../../../Player.zig");
const player_form_zombie = @import("../zombie.zig");

/// the wrist's, then the ankle's
pub const chains_most = 2;

/// none at his first level; the irons take their place
pub fn chains(player: *const Player) usize {
    if (player.form != .zombie or player.mode == .morph or player.fighter() == .irons) return 0;
    return player_form_zombie.body_level(player) - 1;
}

/// px on the ground and up
pub const Held = struct { wrist: [3]f64, ankle: [3]f64 };

pub fn held(player: *const Player, feet: [2]f64) Held {
    const frame = player_form_zombie.shown(player).frame();
    const flip = player_form_zombie.flips(player);
    return .{
        .wrist = place_of(feet, frame.mark(.wrist), flip, 0.9),
        .ankle = place_of(feet, frame.mark(.ankle), flip, -0.8),
    };
}

fn place_of(feet: [2]f64, mark: [2]i8, flip: bool, nearer: f64) [3]f64 {
    const x: f64 = @floatFromInt(mark[0]);
    const least_up = 0.4;
    return .{
        feet[0] + if (flip) -x else x,
        feet[1] + nearer,
        @max(least_up, @as(f64, @floatFromInt(-@as(i32, mark[1])))),
    };
}
