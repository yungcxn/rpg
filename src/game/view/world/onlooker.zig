//! the princess, the onlooker, as drawn: facing the player or away

const game_overworld = @import("../../overworld.zig");
const Sorted = @import("engine:Sorted.zig");
const art_hud = @import("../../art/hud.zig");
const art_onlooker = @import("../../art/onlooker.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cell = @import("engine:sheet/cell.zig");
const vecmath = @import("engine:vecmath.zig");
const cull = @import("engine:cull.zig");
const interact = @import("../../system/world/interact.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");
const Onlooker = @import("../../entity/Onlooker.zig");
const reaction = @import("../../ui/dialogue/reaction.zig");

const bubble_dy = 4;

pub fn add_princess(
    sorted: *Sorted,
    looker: *const Onlooker,
    player: *const Player,
    talk_open: bool,
    cam: [2]f32,
    view: [2]f32,
) void {
    const corner: @Vector(2, i32) = game_overworld.built.princess;
    const spot: @Vector(2, f32) = @floatFromInt(corner);
    const player_at = player_look.sprite(player);
    const toward = [2]f32{ player_at.x - spot[0], player_at.y - spot[1] };
    const to_player = SheetStrip.facing(toward);
    const len = @max(vecmath.len(toward), 1);
    const back: f32 = @floatFromInt(looker.back);
    const startle = looker.startle_px();
    const x = spot[0] - toward[0] / len * back + startle[0];
    const y = spot[1] - toward[1] / len * back + startle[1];
    const seen_stance = reaction.stance(.princess, looker.seen);
    const faces = if (looker.turned(seen_stance)) to_player.opposite() else to_player;
    const princess = cell.sprite(x, y, art_onlooker.princess.get(faces), 1, 2);
    if (!cull.casts_in(princess, cam, view)) return;
    sorted.add(princess);

    if (!talk_open and interact.can_talk(player)) {
        sorted.add(cell.sprite(x, y + bubble_dy, art_hud.talk_bubble, 1, 1));
    }
}
