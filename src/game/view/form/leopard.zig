//! the leopard as drawn: its eyes' light at night

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Sorted = @import("engine:Sorted.zig");
const lighting = @import("../../world/lighting.zig");
const cull = @import("engine:cull.zig");
const layout = @import("engine:shader/layout.zig");

// the eyes' light: sand, small, at the head (cell row 19 of 48 is 28 px over the feet)
const eyes_up = 28;
const eyes_radius = 6;
const eyes_color = 0xffc76e;

pub fn add(
    _: *Sorted,
    _: *const Game,
    _: f32,
    _: layout.Sprite,
    _: f32,
) void {}

pub fn light(
    player: *const Player,
    hour: f32,
    sprite: layout.Sprite,
) ?layout.Light {
    if (player.form != .leopard or player.mode == .morph) return null;
    return .{
        .x = sprite.x + layout.tile_px / 2,
        .y = cull.bottom(sprite) - 1,
        .radius = eyes_radius,
        .color = lighting.by_night(eyes_color, hour),
        .height = eyes_up,
    };
}
