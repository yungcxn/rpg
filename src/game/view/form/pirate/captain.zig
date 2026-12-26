//! the pirate's captain of the seas as drawn on the world: pole, balls, arms, his ship and her guns

const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Lookout = @import("captain/Lookout.zig");
const bent_foe = @import("captain/bent_foe.zig");
const fire_light = @import("captain/fire_light.zig");
const flat_out = @import("captain/flat_out.zig");
const her_room = @import("captain/her_room.zig");
const overhead = @import("captain/overhead.zig");
const thrown_up = @import("captain/thrown_up.zig");

/// the most sprites a frame, the foes an arm bends with it: her third salvo, all lit
pub const max_sprites = 5600;
// of them: his ship and what lies flat, whatever flies over it; over them all its lowest rows go
pub const under_most = 3000;

/// what burns of it lights the night: light.zig asks
pub const lights = fire_light.lights;
/// once, before the first frame
pub const load = her_room.load;

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    if (!game.runs.captain.awake) return;
    var foes: usize = 0;
    for (0..game.mobs.n) |i| foes += @intFromBool(bent_foe.bends(game, i));
    const from = sorted.n;
    const most = from + max_sprites - under_most -| foes * bent_foe.most_sprites;
    var seen: Lookout = undefined;
    seen.read(sorted, game, look, cam);
    // from the nearest to the farthest: what one hides of the next is no sprite
    overhead.over_all(&seen);
    thrown_up.add(&seen, most);
    flat_out.add(&seen);
    sorted.n = @min(sorted.n, from + max_sprites);
}

/// mob i's sprite as high as an arm holds it or a blow threw it
pub fn lift(game: *const Game, i: usize, sprite: *layout.Sprite) void {
    const captain = &game.runs.captain;
    if (!captain.awake) return;
    const up = captain.arms.lift_of(i) orelse captain.tosses.height(i, Lookout.now(game));
    sprite.* = cell.off_ground(sprite.*, up);
}

/// in place of mob i's sprite, the foe as an arm bends it; false: it is as it is
pub fn bent(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite, key: f32) bool {
    return game.runs.captain.awake and bent_foe.add(sorted, game, i, sprite, key);
}

test {
    _ = @import("test_captain_drawn.zig");
}
