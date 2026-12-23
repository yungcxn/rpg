//! the cyborg's umbrella as drawn on the world

const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");

/// the most sprites a frame
pub const max_sprites = 0;

pub fn add(_: *Sorted, _: *Layer, _: *const Game, _: layout.Sprite, _: f32) void {}
