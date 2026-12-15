//! the forms drawn by the body alone: no sprites beside it, no light

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

pub fn add(
    _: *EngineSorted,
    _: *const Game,
    _: f32,
    _: engine_shaders_layout.Sprite,
    _: f32,
) void {}
pub fn light(
    _: *const Player,
    _: f32,
    _: engine_shaders_layout.Sprite,
) ?engine_shaders_layout.Light {
    return null;
}
