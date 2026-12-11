//! helpers the game tests share

const std = @import("std");
const input = @import("../player/input.zig");
const combat = @import("../fight/combat.zig");
const robots_mod = @import("../machines/robots.zig");
const Game = @import("../Game.zig");

pub fn press(a: input.Action) input.Actions {
    var acts: input.Actions = .empty;
    acts.insert(a);
    return acts;
}

// FIXME: test_leopard.leopard() and test_vampire.ready() copy one loop (add a ring, cycle the
// hand until it is held): a hold(g, item) helper here serves both
pub fn robot_target(g: *Game, dx: f32) [2]f32 {
    g.robots.n = 1;
    g.robots.state[0] = .recover;
    g.robots.timer[0] = 60_000;
    const m = g.robots.middle(0);
    g.player.place(.{ m[0] - dx, m[1] - 26 });
    g.player.dir = .right;
    return m;
}

// FIXME: 31 tests set up their machines by hand (g.robots = .init(...), then cover, hp, state,
// timer in varying parts: test_specials arena, test_fatigue banger_target, Zaps two_mobs ...;
// some skip cover): one arena(g, kinds, at) helper here, so every test stands in the same world
pub fn until_lunge(g: *Game) void {
    const h = g.world.robot_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        if (g.robots.state[0] == .lunge) return;
        g.step(.empty);
    }
}

pub const grazer = robots_mod.creatures.get(.grazer);

pub const light1 = combat.spec(.hedgecutter, .light1);
