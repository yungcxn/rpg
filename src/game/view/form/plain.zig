//! the forms drawn by the body alone: no sprites beside it, no light

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

pub fn add(
    _: *EngineSorted,
    _: *const Game,
    _: f32,
    _: engine_shader_layout.Sprite,
    _: f32,
) void {}
pub fn light(
    _: *const Player,
    _: f32,
    _: engine_shader_layout.Sprite,
) ?engine_shader_layout.Light {
    return null;
}
