//! helpers the game tests share

const std = @import("std");
const Vec2 = @import("engine").vec.Vec2;
const controls = @import("../input/controls.zig");
const combat = @import("../fight/combat.zig");
const mobs_mod = @import("../entities/mobs/Mobs.zig");
const Game = @import("../Game.zig");

pub fn press(a: controls.Action) controls.Actions {
    var acts: controls.Actions = .empty;
    acts.insert(a);
    return acts;
}

// FIXME: test_leopard.leopard() and test_vampire.ready() copy one loop (add a ring, cycle the
// hand until it is held): a hold(g, item) helper here serves both
pub fn mob_target(g: *Game, dx: f32) Vec2 {
    g.mobs.n = 1;
    g.mobs.state[0] = .recover;
    g.mobs.timer[0] = 60_000;
    const m = g.mobs.middle(0);
    g.player.place(.{ m[0] - dx, m[1] - 26 });
    g.player.dir = .right;
    return m;
}

// FIXME: 31 tests set up their mobs by hand (g.mobs = .init(...), then cover, hp, state,
// timer in varying parts: test_specials arena, test_fatigue banger_target, Zaps two_mobs ...;
// some skip cover): one arena(g, kinds, at) helper here, so every test stands in the same world
pub fn until_lunge(g: *Game) void {
    const h = g.world.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        if (g.mobs.state[0] == .lunge) return;
        g.step(.empty);
    }
}

pub const grazer = mobs_mod.kinds.get(.grazer);

pub const light1 = combat.spec(.hedgecutter, .light1);
