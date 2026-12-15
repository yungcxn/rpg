//! the classes drawn by the blade alone: no world sprites, the hand left to the blade

const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

pub fn add(_: *EngineSorted, _: Seen) void {}
pub fn hand(_: *EngineSorted, _: Seen, _: engine_shaders_layout.Sprite, _: f32) bool {
    return false;
}
