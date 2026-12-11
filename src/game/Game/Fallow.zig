//! Fallow, the scythe (kb/design.txt Fallow): sap on its cuts, the hook's drag, the way back

const std = @import("std");
const Game = @import("../Game.zig");
const Status = @import("Status.zig");
const combat = @import("../fight/combat.zig");

// px the hook drags a struck machine toward the player
pub const hook_px = 10;

/// a cut landed on machine i: a poison stack up to the level (one more on a weak mob, none on
/// an immune one); the hook also drags it in
pub fn cut(game: *Game, i: usize) void {
    if (!game.robots.alive(i)) return;
    const level = 1 + @as(u3, game.blade_gain(.fallow));
    const rule = Status.rules.get(.poison);
    const most = Status.max_of(game.robots.kind[i], .poison, level);
    game.statuses.add(.robot(i), .poison, rule.ticks, most);
    if (most > 0) game.play_at(.sap_hiss, game.robots.middle(i)[0]);
    if (game.player.move == .light3) game.robots.pull(i, game.player.feet_middle(), hook_px);
}

/// level 3: the heavy's own press carries on into the dash back as its chain opens
pub fn step(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .fallow or game.blade_gain(.fallow) < 2) return;
    if (p.mode != .attack or p.move != .heavy or p.mode_ticks != p.spec().chain_from) return;
    p.buffered = .heavy;
    p.buffer_age = 0;
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

fn poisoned(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.robot(0), .poison);
}

fn cut_once(g: *Game) void {
    _ = util.robot_target(g, 20);
    g.step(util.press(.attack));
    for (0..60) |_| g.step(.empty);
}

test "fallow: a landed cut poisons up to its level: level 1 one stack, level 2 two" {
    var g = Game.init_plain(&world_mod.overworld);
    g.player.weapon = .fallow;
    g.robots.hp[0] = 200;
    cut_once(&g);
    try t.expectEqual(1, poisoned(&g));
    cut_once(&g);
    try t.expectEqual(1, poisoned(&g));
    g.tree.set_blade_level(.fallow, 2);
    cut_once(&g);
    try t.expectEqual(2, poisoned(&g));
}

test "fallow: the hook drags a staggered machine its px toward the player" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 30);
    g.player.weapon = .fallow;
    g.player.move = .light3;
    const me = g.player.feet_middle();
    try t.expect(g.robots.stagger(0, me));
    const before = @abs(g.robots.middle(0)[0] - me[0]);
    cut(&g, 0);
    for (0..@import("../machines/robots.zig").stagger_ticks) |_| g.step(.empty);
    const after = @abs(g.robots.middle(0)[0] - g.player.feet_middle()[0]);
    try t.expect(before - after > hook_px - 2 and before - after < hook_px + 2);
}

test "fallow: the heavy dashes the player through a machine, cutting it once" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 24);
    g.player.weapon = .fallow;
    g.robots.hp[0] = 200;
    const x = g.player.pos[0];
    g.step(util.press(.heavy));
    for (0..80) |_| g.step(.empty);
    try t.expectApproxEqAbs(x + combat.dash_px, g.player.pos[0], 1);
    try t.expectEqual(200 - combat.spec(.fallow, .heavy).damage, g.robots.hp[0]);
    try t.expectEqual(1, poisoned(&g));
}

test "fallow: at level 3 one heavy press dashes there and straight back, cutting twice" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 24);
    g.player.weapon = .fallow;
    g.tree.set_blade_level(.fallow, 3);
    g.robots.hp[0] = 200;
    const x = g.player.pos[0];
    g.step(util.press(.heavy));
    var went: f32 = 0;
    for (0..120) |_| {
        g.step(.empty);
        went = @max(went, g.player.pos[0] - x);
    }
    try t.expectApproxEqAbs(combat.dash_px, went, 1);
    try t.expectApproxEqAbs(x, g.player.pos[0], 1);
    try t.expectEqual(2, poisoned(&g));
}
