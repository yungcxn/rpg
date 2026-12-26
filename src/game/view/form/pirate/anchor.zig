//! the pirate's anchor as drawn on the world: chained, under the grass, what it tears up

const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sighting = @import("anchor/Sighting.zig");
const anchor_on_ground = @import("anchor/on_ground.zig");
const throws = @import("anchor/throws.zig");
const chained = @import("anchor/chained.zig");

/// the most sprites a frame: the third stage's spring out of its own black track; what is thrown
/// farthest from him is left out over it
pub const max_sprites = 5600;

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    if (!game.runs.anchor.awake) return;
    var layer: Layer = undefined;
    draw(&Sighting.of(sorted, &layer, game, look, cam));
}

pub fn draw(seen: *const Sighting) void {
    const most = seen.sorted.n + max_sprites;
    anchor_on_ground.add(seen);
    const from = seen.sorted.n;
    throws.add(seen);
    const to = seen.sorted.n;
    chained.add(seen);
    throws.thin(seen, from, to, most);
}

/// mob i's sprite as high as a blow threw it, or the hump under it lifts it
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const anchor = &game.runs.anchor;
    if (!anchor.awake) return;
    const up = anchor.lift_of(&game.mobs, i, Sighting.level_of(&game.player) - 1, game.tick);
    if (up > 0) sprite.* = cell.off_ground(sprite.*, up);
}

test {
    _ = @import("test_anchor_drawn.zig");
}
