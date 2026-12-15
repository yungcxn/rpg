//! the cyborg as drawn: the dash's afterimages behind the body

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const EngineSorted = @import("engine:Sorted.zig");
const art_forms_cyborg = @import("../../art/forms/cyborg.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const behind_player = 0.01;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
pub fn add(
    sorted: *EngineSorted,
    game: *const Game,
    draw_t: f32,
    _: engine_shaders_layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const width = art_forms_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(width - 1)) * engine_shaders_layout.tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const cell = art_forms_cyborg.afterimage(player.dir, i);
        const ghost = engine_sheet_cell.sprite(
            was[0] - centered,
            was[1] - engine_shaders_layout.tile_px,
            cell,
            width,
            width,
        );
        const age: f32 = @floatFromInt(i + 1);
        const key = feet_key + was[1] - player.pos[1] - behind_player * age;
        sorted.add_keyed(ghost, key);
    }
}

pub fn light(
    _: *const Player,
    _: f32,
    _: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Light {
    return null;
}
