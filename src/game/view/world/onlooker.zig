//! the princess, the onlooker, as drawn: facing the player or away

const overworld = @import("../../overworld.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_hud = @import("../../art/hud.zig");
const art_onlooker = @import("../../art/onlooker.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const system_world_interact = @import("../../system/world/interact.zig");
const player_look = @import("../../player/look.zig");
const Player = @import("../../Player.zig");
const EntityOnlooker = @import("../../entity/Onlooker.zig");
const ui_dialogue_reaction = @import("../../ui/dialogue/reaction.zig");

const bubble_dy = 4;

// FIXME perf: the princess and her bubble go into the sorted list unculled every frame, after a
//   sprite_at of the player and a sqrt
//   fix: return when her spot fails casts_in; her facing from player.pos
//   gain: tiny, one instance fewer
pub fn add_princess(
    sorted: *EngineSorted,
    looker: *const EntityOnlooker,
    player: *const Player,
    talk_open: bool,
) void {
    const spot = overworld.baked.princess;
    const player_at = player_look.sprite(player);
    const toward = [2]f32{ player_at.x - spot[0], player_at.y - spot[1] };
    const to_player = EngineSheetStrip.facing(toward);
    const len = @max(engine_vecmath.len(toward), 1);
    const back: f32 = @floatFromInt(looker.back);
    const startle = looker.startle_px();
    const x = spot[0] - toward[0] / len * back + startle[0];
    const y = spot[1] - toward[1] / len * back + startle[1];
    const seen_stance = ui_dialogue_reaction.stance(.princess, looker.seen);
    const faces = if (looker.turned(seen_stance)) to_player.opposite() else to_player;
    sorted.add(engine_sheet_cell.sprite(x, y, art_onlooker.princess.get(faces), 1, 2));

    if (!talk_open and system_world_interact.can_talk(player)) {
        sorted.add(engine_sheet_cell.sprite(x, y + bubble_dy, art_hud.talk_bubble, 1, 1));
    }
}
