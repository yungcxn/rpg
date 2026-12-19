//! the forms drawn by the body alone: no sprites beside it, no light

const Game = @import("../../Game.zig");
const Player = @import("../../Player.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");

pub fn add(
    _: *Sorted,
    _: *const Game,
    _: f32,
    _: layout.Sprite,
    _: f32,
) void {}
pub fn light(
    _: *const Player,
    _: [3]f32,
    _: layout.Sprite,
) ?layout.Light {
    return null;
}
