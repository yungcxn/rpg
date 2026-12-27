//! the cyborg as drawn: the dash's afterimages behind the body

const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Sorted = @import("engine:Sorted.zig");
const player_form_cyborg = @import("../../player/form/cyborg.zig");
const art_form_cyborg = @import("../../art/form/cyborg.zig");
const view_form_cyborg_change = @import("cyborg/change.zig");
const furnace = @import("cyborg/furnace.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");

const behind_player = 0.01;
// and past what rests on his back (rockets/on_back.zig)
const behind_fins = 0.04;

// the dash's afterimages as picked: tinted silhouettes of the lean where the body was, drawn
// between ticks like the body; the dither that thins the older ones is baked in their cells
pub fn add(
    sorted: *Sorted,
    game: *const Game,
    draw_t: f32,
    _: layout.Sprite,
    feet_key: f32,
) void {
    const player = &game.player;
    if (player.form != .cyborg) return;
    var found: [Player.trail_ticks / Player.trail_gap]@Vector(2, f32) = undefined;
    const width = art_form_cyborg.afterimage_w;
    const centered = @as(f32, @floatFromInt(width - 1)) * layout.tile_px / 2;
    for (player.afterimages(&found, draw_t), 0..) |was, i| {
        const sheet_cell = art_form_cyborg.afterimage(player.dir, i);
        const ghost = cell.sprite(
            was[0] - centered,
            was[1] - layout.tile_px,
            sheet_cell,
            width,
            width,
        );
        const age: f32 = @floatFromInt(i + 1);
        const beyond = was[1] - fixed.px_float(player.pos)[1];
        const key = feet_key + beyond - behind_fins - behind_player * age;
        // of the body he wears
        const own = player_form_cyborg.sprite(player, sheet_cell, ghost) orelse ghost;
        sorted.add_keyed(own, key);
    }
}

pub fn light(player: *const Player, sun: [3]f32, figure: layout.Sprite) ?layout.Light {
    const own = furnace.light(player, sun, figure);
    const fire = view_form_cyborg_change.light(player, sun, figure) orelse return own;
    // the change's fire dies down to what burns in him
    return if (own != null and own.?.radius > fire.radius) own else fire;
}
