//! Dreck, the never washed knife (kb/design/weapons.txt Dreck): gunk on its cuts, the stuck twist

const std = @import("std");
const Game = @import("../../Game.zig");
const Status = @import("../../entities/Status.zig");
const combat = @import("../../fight/combat.zig");
const engine = @import("engine");

const gunk_salt = 0x400;

// percent a landed cut gunks the mob, by the move (the user 2026-12-08: low, never so rare it
// bores; untuned): a stab, the backhand rip, each of the smear's two strokes; the rip out of
// the twist fills it to the max
const stab_percent = 20;
const rip_back_percent = 35;
const smear_percent = 50;

fn percent_of(move: combat.Move) u32 {
    return switch (move) {
        .light4 => rip_back_percent,
        .heavy2 => smear_percent,
        else => stab_percent,
    };
}

pub const weapon: combat.Weapon = .dreck;

/// a cut landed on mob i: by chance a gunk stack up to the level (one more on a weak mob, none
/// on an immune one); the smear rolls twice, the rip out of the twist fills it
pub fn cut(game: *Game, i: usize, _: @Vector(2, f32), _: bool) void {
    if (!game.mobs.alive(i)) return;
    const level = 1 + @as(u3, game.blade_gain(.dreck));
    const most = Status.max_of(game.mobs.kind[i], .gunk, level);
    if (most == 0) return;
    const move = game.player.move;
    const rolls: u32 = switch (move) {
        .rip => most,
        .heavy2 => 2,
        else => 1,
    };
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
    const player = &game.player;
    if (player.mode != .attack or !player.stuck_in(player.spec())) return;
    for (0..game.mobs.n) |i| {
        if (!game.swing.mobs.isSet(i)) continue;
        game.mobs.pin(i, 2);
    }
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const dreck = @import("../../fight/weapons/dreck.zig");
const game_sound = @import("../audio/sound.zig");

fn gunked(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .gunk);
}

test "dreck: a stab gunks by chance, never past the level; many stabs gunk at least once" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .light1;
    var cuts: u32 = 0;
    for (0..40) |k| {
        game.tick = @intCast(k * 13);
        cut(&game, 0, .{ 0, 0 }, false);
        cuts += gunked(&game);
        try t.expect(gunked(&game) <= 1);
        _ = game.statuses.spend(Status.Carrier.mob(0));
    }
    try t.expect(cuts >= 3 and cuts <= 16);
}

test "dreck: the rip out of the twist fills the gunk to the max, none on the immune kite" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.player.move = .rip;
    cut(&game, 0, .{ 0, 0 }, false);
    try t.expectEqual(1, gunked(&game));
    game.mobs.kind[0] = .kite;
    _ = game.statuses.spend(Status.Carrier.mob(0));
    cut(&game, 0, .{ 0, 0 }, false);
    try t.expectEqual(0, gunked(&game));
}

test "dreck: the twist sticks in a struck mob, a heavy press rips it out for +2 damage" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    for (0..twist.windup + twist.active + 10) |_| game.step(.empty);
    try t.expectEqual(.heavy, game.player.move);
    try t.expect(game.player.stuck_in(twist));
    const at = game.mobs.middle(0);
    for (0..10) |_| game.step(.empty);
    try t.expectEqual(at, game.mobs.middle(0));
    game.step(test_util.press(.heavy));
    try t.expectEqual(.rip, game.player.move);
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(2000 - twist.damage - combat.spec(.dreck, .rip).damage, game.mobs.hp[0]);
}

test "dreck: a twist left alone slips out after its window" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    game.player.weapon = .dreck;
    game.mobs.hp[0] = 2000;
    game.step(test_util.press(.heavy));
    const twist = combat.spec(.dreck, .heavy);
    var ticks: u32 = 0;
    while (game.player.mode == .attack and ticks < 200) : (ticks += 1) game.step(.empty);
    try t.expect(game.player.mode != .attack);
    try t.expect(ticks > twist.total() + dreck.rip_window);
    try t.expectEqual(2000 - twist.damage, game.mobs.hp[0]);
}

test "gunk: a gunked mob's lunge misfires, stalls and hurts itself by the stacks it held" {
    var game = Game.init_plain();
    const carrier = Status.Carrier.mob(0);
    for (0..2) |_| game.statuses.add(carrier, .gunk, 1, 3);
    const hp = game.mobs.hp[0];
    const health = game.vitals.health;
    const home = overworld.baked.mob_homes[0];
    game.player.place(.{ home[0] + 24, home[1] - 14 });
    game.player.dir = .left;
    for (0..200) |_| {
        try t.expect(game.mobs.state[0] != .lunge);
        if (game.statuses.stacks(carrier, .gunk) < 2) break;
        game.step(.empty);
    }
    try t.expectEqual(.recover, game.mobs.state[0]);
    try t.expectEqual(1, game.statuses.stacks(carrier, .gunk));
    const harm: f32 = @floatFromInt(test_util.grazer.attack(0).harm);
    try t.expectEqual(hp - @as(u16, @intFromFloat(@round(harm * 0.75))), game.mobs.hp[0]);
    try t.expect(game.sounds.contains(.gunk_misfire));
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(health, game.vitals.health);
}
