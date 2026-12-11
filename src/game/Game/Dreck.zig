//! Dreck, the never washed knife (kb/design.txt Dreck): gunk on its cuts, the stuck twist

const std = @import("std");
const Game = @import("../Game.zig");
const Status = @import("Status.zig");
const combat = @import("../fight/combat.zig");

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist fills it to the max
pub const stab_percent = 20;
pub const rip_back_percent = 35;
pub const smear_percent = 50;

fn percent_of(m: combat.Move) u32 {
    return switch (m) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

/// a cut landed on mob i: by chance a gunk stack up to the level (one more on a weak mob, none
/// on an immune one); the smear rolls twice, the rip out of the twist fills it
// FIXME: cut is Fallow.cut again for another status (level from blade_gain, max_of, add, the
// sound; Fire.ignite a third): one Status.inflict(game, i, status, stacks, sound) they call,
// so the next status weapon is a call, not a copy
pub fn cut(game: *Game, i: usize) void {
    if (!game.robots.alive(i)) return;
    const level = 1 + @as(u3, game.blade_gain(.dreck));
    const most = Status.max_of(game.robots.kind[i], .gunk, level);
    if (most == 0) return;
    const c = Status.Carrier.robot(i);
    const move = game.player.move;
    const rolls: u32 = if (move == .rip) most else if (move == .heavy2) 2 else 1;
    const ticks = Status.rules.get(.gunk).ticks;
    var took = false;
    for (0..rolls) |k| {
        // FIXME: one of six tick seeded rolls, each mixed its own way (here, Thunder.zig,
        // Robots.zig, Zaps.zig, Steps.zig twice): one roll(tick, salt) on the shared hash
        // (engine math/rng.zig FIXME)
        const roll = std.hash.int(game.tick *% 2654435761 +% @as(u32, @intCast(i * 7 + k)));
        if (move != .rip and roll % 100 >= percent_of(move)) continue;
        game.statuses.add(c, .gunk, ticks, most);
        took = true;
    }
    if (took) game.play_at(.gunk_take, game.robots.middle(i)[0]);
}

/// the twist stuck in its mobs: each struck one stands pinned on the blade while it waits
pub fn step(game: *Game) void {
    const p = &game.player;
    if (p.mode != .attack or !p.stuck_in(p.spec())) return;
    for (0..game.robots.n) |i| {
        if (game.swing.robots & (@as(u16, 1) << @intCast(i)) == 0) continue;
        game.robots.pin(i, 2);
    }
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

fn gunked(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.robot(0), .gunk);
}

test "dreck: a stab gunks by chance, never past the level; many stabs gunk at least once" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 12);
    g.player.weapon = .dreck;
    g.player.move = .light1;
    var cuts: u32 = 0;
    for (0..40) |k| {
        g.tick = @intCast(k * 13);
        cut(&g, 0);
        cuts += gunked(&g);
        try t.expect(gunked(&g) <= 1);
        _ = g.statuses.spend(Status.Carrier.robot(0));
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

test "dreck: the rip out of the twist fills the gunk to the max, none on the immune kite" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 12);
    g.player.weapon = .dreck;
    g.player.move = .rip;
    cut(&g, 0);
    try t.expectEqual(1, gunked(&g));
    g.robots.kind[0] = .kite;
    _ = g.statuses.spend(Status.Carrier.robot(0));
    cut(&g, 0);
    try t.expectEqual(0, gunked(&g));
}

test "dreck: the twist sticks in a struck mob, a heavy press rips it out for +2 damage" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 12);
    g.player.weapon = .dreck;
    g.robots.hp[0] = 200;
    g.step(util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    for (0..twist.windup + twist.active + 10) |_| g.step(.empty);
    try t.expectEqual(.heavy, g.player.move);
    try t.expect(g.player.stuck_in(twist));
    const at = g.robots.middle(0);
    for (0..10) |_| g.step(.empty);
    try t.expectEqual(at, g.robots.middle(0));
    g.step(util.press(.heavy));
    try t.expectEqual(.rip, g.player.move);
    for (0..30) |_| g.step(.empty);
    try t.expectEqual(200 - twist.damage - combat.spec(.dreck, .rip).damage, g.robots.hp[0]);
}

test "dreck: a twist left alone slips out after its window" {
    var g = Game.init_plain(&world_mod.overworld);
    _ = util.robot_target(&g, 12);
    g.player.weapon = .dreck;
    g.robots.hp[0] = 200;
    g.step(util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    var ticks: u32 = 0;
    while (g.player.mode == .attack and ticks < 200) : (ticks += 1) g.step(.empty);
    try t.expect(g.player.mode != .attack);
    try t.expect(ticks > twist.total() + combat.rip_window);
    try t.expectEqual(200 - twist.damage, g.robots.hp[0]);
}
