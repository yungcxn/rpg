//! a small foe under an arm of the deep: pressed flat it rises again, held up it leans to and fro

const trig = @import("engine:trig.zig");
const layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");
const Ground = @import("../Ground.zig");
const hand = @import("../hand.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../../Game.zig");
const view_mob = @import("../../../mob.zig");
const pressed_body = @import("../pressed_body.zig");
const her_room = @import("her_room.zig");
const Lookout = @import("Lookout.zig");
const nested_runs = @import("nested_runs.zig");
const Pressed = @import("../../../../system/weapon/Captain/Pressed.zig");

/// what one costs at most, one that is drawn as it stands counted in
pub const most_sprites = 200;

// how high it is pressed, and what it gets back a strip frame once it may rise
const deepest = 0.55;
const rises = 0.09;
const rise_frames = 5;

fn bend_of(game: *const Game, i: usize) pressed_body.Bend {
    const captain = &game.runs.captain;
    const now = Lookout.now(game);
    if (captain.arms.lift_of(i) != null) {
        const t: f64 = @floatFromInt(now / 2);
        return .{ .leans = 0.25 * trig.sin(t * 0.9) };
    }
    return .{ .high = pressed(&captain.pressed, @intCast(i), now) };
}

fn pressed(list: *const Pressed, mob: u8, now: u32) f64 {
    if (list.left(mob, now) > 0) return deepest;
    var high: f64 = 1;
    for (&list.list) |*one| {
        if (one.mob != mob or one.until == 0) continue;
        const risen: f64 = @floatFromInt((now - one.until) / 2 + 1);
        if (risen < rise_frames) high = @min(high, deepest + rises * risen);
    }
    return high;
}

/// whether add() draws it in place of its sprite
pub fn bends(game: *const Game, i: usize) bool {
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    return !bend_of(game, i).none() and view_mob.skins(game, i, &skins) == 0 and
        !@as(layout.Size, @bitCast(view_mob.sprite(game, i).size)).second_page;
}

/// in place of `sprite`, the foe px by px as an arm bends it; false: it is as it is
pub fn add(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite, key: f32) bool {
    if (!bends(game, i)) return false;
    const layer = &her_room.layer;
    const stands: layout.Size = @bitCast(view_mob.sprite(game, i).size);
    pressed_body.lay(layer, game, sprite, stands, bend_of(game, i), key);
    const from = sorted.n;
    nested_runs.put(layer, null, sorted, key);
    const middle = fixed.float_of(game.mobs.middle(i)[0]);
    const wet = Ground.Sea.at(game, .{ middle, key }).wet;
    if (wet) hand.stand_on(sorted.items[from..sorted.n], key, .by_water);
    return true;
}
