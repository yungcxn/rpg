//! the leopard as drawn: its eyes' light at night

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const EngineSorted = @import("engine:Sorted.zig");
const world_lighting = @import("../../world/lighting.zig");
const engine_cull = @import("engine:cull.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

// the eyes' light: sand, small, at the head (cell row 19 of 48 is 28 px over the feet)
const eyes_up = 28;
const eyes_radius = 6;
const eyes_color = 0xffc76e;

pub fn add(
    _: *EngineSorted,
    _: *const Game,
    _: f32,
    _: engine_shaders_layout.Sprite,
    _: f32,
) void {}

pub fn light(
    player: *const Player,
    hour: f32,
    sprite: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Light {
    if (player.form != .leopard or player.mode == .morph) return null;
    return .{
        .x = sprite.x + engine_shaders_layout.tile_px / 2,
        .y = engine_cull.bottom(sprite) - 1,
        .radius = eyes_radius,
        .color = world_lighting.by_night(eyes_color, hour),
        .height = eyes_up,
    };
}
