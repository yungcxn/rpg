//! Dreck, the never washed knife (kb/design/weapons.txt Dreck): gunk on its cuts, the stuck twist

const std = @import("std");
const Game = @import("../../Game.zig");
const Status = @import("../fight/Status.zig");
const combat = @import("../../fight/combat.zig");
const engine = @import("engine");

const gunk_salt = 0x400;

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist fills it to the max
const stab_percent = 20;
const rip_back_percent = 35;
const smear_percent = 50;

fn percent_of(m: combat.Move) u32 {
    return switch (m) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

/// a cut landed on mob i: by chance a gunk stack up to the level (one more on a weak mob, none
/// on an immune one); the smear rolls twice, the rip out of the twist fills it
pub const weapon: combat.Weapon = .dreck;

pub fn cut(game: *Game, i: usize, _: @Vector(2, f32), _: bool) void {
    if (!game.mobs.alive(i)) return;
    const level = 1 + @as(u3, game.blade_gain(.dreck));
    const most = Status.max_of(game.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const move = game.player.move;
    const rolls: u32 = if (move == .rip) most else if (move == .heavy2) 2 else 1;
    var took = false;
    for (0..rolls) |k| {
        const roll = engine.Rng.hash(game.tick, gunk_salt +% @as(u32, @intCast(i * 7 + k)));
        if (move != .rip and roll % 100 >= percent_of(move)) continue;
        took = game.statuses.inflict(i, .gunk, most, 1);
    }
    if (took) game_sound.play_at(game, .gunk_take, game.mobs.middle(i)[0]);
}

/// the twist stuck in its mobs: each struck one stands pinned on the blade while it waits
pub fn step(game: *Game, _: ?[4]f32) void {
    const p = &game.player;
    if (p.mode != .attack or !p.stuck_in(p.spec())) return;
    for (0..game.mobs.n) |i| {
        if (!game.swing.mobs.isSet(i)) continue;
        game.mobs.pin(i, 2);
    }
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const dreck = @import("../../fight/weapons/dreck.zig");
const game_sound = @import("../sound.zig");

fn gunked(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.mob(0), .gunk);
}

test "dreck: a stab gunks by chance, never past the level; many stabs gunk at least once" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 12);
    g.player.weapon = .dreck;
    g.player.move = .light1;
    var cuts: u32 = 0;
    for (0..40) |k| {
        g.tick = @intCast(k * 13);
        cut(&g, 0, .{ 0, 0 }, false);
        cuts += gunked(&g);
        try t.expect(gunked(&g) <= 1);
        _ = g.statuses.spend(Status.Carrier.mob(0));
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

test "dreck: the rip out of the twist fills the gunk to the max, none on the immune kite" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 12);
    g.player.weapon = .dreck;
    g.player.move = .rip;
    cut(&g, 0, .{ 0, 0 }, false);
    try t.expectEqual(1, gunked(&g));
    g.mobs.kind[0] = .kite;
    _ = g.statuses.spend(Status.Carrier.mob(0));
    cut(&g, 0, .{ 0, 0 }, false);
    try t.expectEqual(0, gunked(&g));
}

test "dreck: the twist sticks in a struck mob, a heavy press rips it out for +2 damage" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 12);
    g.player.weapon = .dreck;
    g.mobs.hp[0] = 200;
    g.step(test_util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    for (0..twist.windup + twist.active + 10) |_| g.step(.empty);
    try t.expectEqual(.heavy, g.player.move);
    try t.expect(g.player.stuck_in(twist));
    const at = g.mobs.middle(0);
    for (0..10) |_| g.step(.empty);
    try t.expectEqual(at, g.mobs.middle(0));
    g.step(test_util.press(.heavy));
    try t.expectEqual(.rip, g.player.move);
    for (0..30) |_| g.step(.empty);
    try t.expectEqual(200 - twist.damage - combat.spec(.dreck, .rip).damage, g.mobs.hp[0]);
}

test "dreck: a twist left alone slips out after its window" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 12);
    g.player.weapon = .dreck;
    g.mobs.hp[0] = 200;
    g.step(test_util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    var ticks: u32 = 0;
    while (g.player.mode == .attack and ticks < 200) : (ticks += 1) g.step(.empty);
    try t.expect(g.player.mode != .attack);
    try t.expect(ticks > twist.total() + dreck.rip_window);
    try t.expectEqual(200 - twist.damage, g.mobs.hp[0]);
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    var g = Game.init_plain(&overworld.baked);
    const c = Status.Carrier.mob(0);
    for (0..2) |_| g.statuses.add(c, .gunk, 1, 3);
    const hp = g.mobs.hp[0];
    const health = g.vitals.health;
    const h = g.overworld.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        try t.expect(g.mobs.state[0] != .lunge);
        if (g.statuses.stacks(c, .gunk) < 2) break;
        g.step(.empty);
    }
    try t.expectEqual(.recover, g.mobs.state[0]);
    try t.expectEqual(1, g.statuses.stacks(c, .gunk));
    const harm: f32 = @floatFromInt(test_util.grazer.attack(0).harm);
    try t.expectEqual(hp - @as(u8, @intFromFloat(@round(harm * 0.75))), g.mobs.hp[0]);
    try t.expect(g.sounds.contains(.gunk_misfire));
    for (0..60) |_| g.step(.empty);
    try t.expectEqual(health, g.vitals.health);
}
