//! tests: the thunder scroll: strikes, forks, the charge

const Dummy = @import("../../entity/Dummy.zig");
const fixed = @import("engine:fixed.zig");
const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const health = @import("../../player/health.zig");
const Thunder = @import("Thunder.zig");
const combat = @import("../../fight/combat.zig");
const std = @import("std");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");

const t = std.testing;

// the thunder scroll in hand, facing right, grazers at `dx` px right of the feet (and a second
// `gap` px beyond the first when gap > 0), mana full
fn scroll_with(dx: f32, gap: f32) Game {
    var game = Game.init_plain();
    const two = gap > 0;
    test_util.arena(&game, game_overworld.built.mob_homes[0..2], &.{ .grazer, .grazer });
    game.mobs.n = if (two) 2 else 1;
    game.player.dir = .right;
    const feet = fixed.to_float(game.player.feet_middle());
    for (0..game.mobs.n) |i| {
        const mob_feet = fixed.to_float(game.mobs.feet(i));
        const target_x = feet[0] + dx + @as(f32, @floatFromInt(i)) * gap;
        const shift = @Vector(2, f32){ target_x - mob_feet[0], feet[1] - mob_feet[1] };
        game.mobs.pos[i] += fixed.from_floats(shift);
        game.mobs.hp[i] = 1000;
        test_util.still(&game, i);
    }
    game.player.weapon = .thunder;
    game.vitals.mana = health.in_parts(game.skilltree.vessel);
    return game;
}

fn charge_of_mob(game: *const Game, i: usize) u3 {
    return game.statuses.stacks(Status.Carrier.mob(i), .charge);
}

test "thunder: a fork leaps at once to the mob ahead, charges it, jumps on to a charged one" {
    var game = scroll_with(40, 40);
    Thunder.charge(game.make_scene(), 1, 1);
    Thunder.fork(game.make_scene(), &game.runs.thunder.zaps, 1);
    try t.expect(game.mobs.hp[0] < 1000 and charge_of_mob(&game, 0) >= 1);
    try t.expect(game.mobs.hp[1] < 1000);
    var lone = scroll_with(40, 40);
    Thunder.fork(lone.make_scene(), &lone.runs.thunder.zaps, 1);
    try t.expectEqual(@as(u16, 1000), lone.mobs.hp[1]);
    var behind = scroll_with(-40, 0);
    Thunder.fork(behind.make_scene(), &behind.runs.thunder.zaps, 1);
    try t.expectEqual(@as(u16, 1000), behind.mobs.hp[0]);
}

test "thunder: a fork with only the dummy ahead strikes it" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .thunder;
    const dummy = fixed.to_float(Dummy.feet(game_overworld.built.dummy));
    test_util.feet_at(&game, dummy - @Vector(2, f32){ 40, 0 });
    game.player.dir = .right;
    Thunder.fork(game.make_scene(), &game.runs.thunder.zaps, 1);
    try t.expectEqual(@as(u32, 1), game.dummy.hits);
}

test "thunder: with every strike slot pending a new call takes the oldest, never a newer one" {
    var game = scroll_with(Thunder.reach_most, 0);
    const thunder = &game.runs.thunder;
    thunder.call(game.make_scene(), false);
    for (0..Thunder.delay) |_| thunder.step(test_util.context(&game), null);
    for (0..Thunder.max) |_| {
        thunder.call(game.make_scene(), false);
        thunder.step(test_util.context(&game), null);
    }
    // the ring went on from slot 1: slot 0 holds the newest call, slot 1 the oldest
    thunder.call(game.make_scene(), false);
    try t.expectEqual(Thunder.delay - 1, thunder.strikes.items[0].left);
    try t.expectEqual(Thunder.delay, thunder.strikes.items[1].left);
}

test "thunder: the charge pushes the mark out and widens it; the strike lands after its beat" {
    var game = scroll_with(Thunder.reach_most, 0);
    try t.expect(Thunder.mark(&game.player, 0)[0] < Thunder.mark(&game.player, Thunder.full)[0]);
    try t.expect(
        Thunder.radius(game.weather_now(), 0) < Thunder.radius(game.weather_now(), Thunder.full),
    );
    game.runs.thunder.held = Thunder.full;
    game.runs.thunder.call(game.make_scene(), true);
    for (0..Thunder.delay - 1) |_| game.runs.thunder.step(test_util.context(&game), null);
    try t.expectEqual(@as(u16, 1000), game.mobs.hp[0]);
    game.sounds = .empty;
    game.runs.thunder.step(test_util.context(&game), null);
    try t.expect(game.mobs.hp[0] < 1000 and game.sounds.contains(.lightning_strike));
    try t.expectEqual(2, charge_of_mob(&game, 0));
    var tap = scroll_with(Thunder.reach_most, 0);
    tap.runs.thunder.held = 0;
    tap.runs.thunder.call(tap.make_scene(), false);
    for (0..Thunder.delay) |_| tap.runs.thunder.step(test_util.context(&tap), null);
    try t.expectEqual(@as(u16, 1000), tap.mobs.hp[0]);
}

test "thunder: the held heavy's charge is full, ready and charged on the one tick, charge_full" {
    var game = scroll_with(Thunder.reach_most, 0);
    const hold = test_util.press(.heavy);
    game.step(hold);
    while (game.player.mode_ticks < combat.charge_full) {
        const ready = game.sounds.contains(.thunder_ready);
        try t.expect(game.runs.thunder.held < Thunder.full and !ready);
        game.step(hold);
    }
    try t.expectEqual(Thunder.full, game.runs.thunder.held);
    try t.expect(game.sounds.contains(.thunder_ready));
    game.step(.empty);
    try t.expectEqual(combat.Move.charged, game.player.move);
    var called = game.sounds.contains(.strike_call);
    for (0..80) |_| {
        game.step(.empty);
        called = called or game.sounds.contains(.strike_call);
    }
    try t.expect(called and game.mobs.hp[0] < 1000);
    try t.expectEqual(2, charge_of_mob(&game, 0));
}

test "thunder: the strike reaches wider in rain, wider still in a storm" {
    var game = scroll_with(Thunder.reach_least, 0);
    game.weather_forced = .{ .kind = .clear, .strength = 1 };
    const dry = Thunder.radius(game.weather_now(), 0);
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    const wet = Thunder.radius(game.weather_now(), 0);
    game.weather_forced = .{ .kind = .storm, .strength = 1 };
    const storm = Thunder.radius(game.weather_now(), 0);
    try t.expect(dry < wet and wet < storm);
    try t.expectEqual(fixed.sub(Thunder.radius_least * 2), storm);
}

test "thunder: a full charge brings two echo bolts a little apart and later, a tap none" {
    var game = scroll_with(Thunder.reach_most, 0);
    game.runs.thunder.held = Thunder.full;
    game.runs.thunder.call(game.make_scene(), true);
    for (0..Thunder.delay) |_| game.runs.thunder.step(test_util.context(&game), null);
    var queued: usize = 0;
    for (game.runs.thunder.echoes.items) |pending| if (pending.left != 0) {
        queued += 1;
        const spot = Thunder.mark(&game.player, Thunder.full);
        try t.expect(@abs(pending.at[0] - spot[0]) <= Thunder.echo_stray);
        try t.expect(@abs(pending.at[1] - spot[1]) <= Thunder.echo_stray);
    };
    try t.expectEqual(Thunder.echo_most, queued);
    const hp = game.mobs.hp[0];
    for (0..Thunder.echo_late[1]) |_| game.runs.thunder.step(test_util.context(&game), null);
    try t.expectEqual(hp, game.mobs.hp[0]);
    for (game.runs.thunder.echoes.items) |pending| try t.expectEqual(@as(u8, 0), pending.left);
    var tap = scroll_with(Thunder.reach_most, 0);
    tap.runs.thunder.call(tap.make_scene(), false);
    for (0..Thunder.delay) |_| tap.runs.thunder.step(test_util.context(&tap), null);
    for (tap.runs.thunder.echoes.items) |pending| try t.expectEqual(@as(u8, 0), pending.left);
}
