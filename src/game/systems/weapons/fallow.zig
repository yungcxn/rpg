//! Fallow, the scythe: poison in its cuts, the hook's drag, the way back
// kb/design/weapons.txt Fallow

const std = @import("std");
const Game = @import("../../Game.zig");
const Status = @import("../../entities/Status.zig");
const combat = @import("../../fight/combat.zig");
const engine = @import("engine");
const particles = @import("../fx/particles.zig");

// px the hook drags a struck mob toward the player
const hook_px = 10;
// the whirl's later turns reap again, each a step higher as it winds up (Mixer.pitch_unit)
const turn_pitch = 16;
const turn_gain = engine.Mixer.full * 4 / 5;

pub const weapon: combat.Weapon = .fallow;

/// a cut landed on mob i: its poison spurts out, the killing cut's too, and a poison stack up
/// to the level (one more on a weak mob, none on an immune one); the hook also drags it in
pub fn cut(game: *Game, i: usize, from: @Vector(2, f32), _: bool) void {
    const gain = game.blade_gain(.fallow);
    const most = Status.max_of(game.mobs.kind[i], .poison, 1 + @as(u3, gain));
    if (most > 0) particles.poison_spurts(game, i, from, gain);
    if (!game.mobs.alive(i)) return;
    if (game.statuses.inflict(i, .poison, most, 1)) {
        game_sound.play_at(game, .poison_hiss, game.mobs.middle(i)[0]);
    }
    if (game.player.move == .light3) game.mobs.pull(i, game.player.feet_middle(), hook_px);
}

/// the spin whirls a turn more a level (set outside the spin, never mid whirl); each new turn
/// of the whirling spin reaps again; level 3: the heavy's own press carries on into the dash
/// back as its chain opens
pub fn step(game: *Game, _: ?[4]f32) void {
    const player = &game.player;
    if (player.fighter() != .fallow) return;
    const spinning = player.mode == .attack and player.move == .charged;
    if (!spinning) player.niche.more_turns = game.blade_gain(.fallow);
    if (player.mode != .attack) return;
    if (combat.whirl_turn(player.spec(), player.mode_ticks)) |turn| {
        const pitch: i8 = @intCast(turn_pitch * turn);
        game_sound.play_pitched(game, .fallow_reap, player.feet_middle()[0], turn_gain, pitch);
    }
    if (game.blade_gain(.fallow) < 2) return;
    if (player.move != .heavy or player.mode_ticks != player.spec().chain_from) return;
    player.buffered = .heavy;
    player.buffer_age = 0;
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const fallow = @import("../../fight/weapons/fallow.zig");
const game_sound = @import("../audio/sound.zig");

fn poisoned(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .poison);
}

fn cut_once(game: *Game) void {
    _ = test_util.mob_target(game, 20);
    game.step(test_util.press(.attack));
    for (0..60) |_| game.step(.empty);
}

test "fallow: a landed cut poisons up to its level: level 1 one stack, level 2 two" {
    var game = Game.init_plain();
    game.player.weapon = .fallow;
    game.mobs.hp[0] = 2000;
    cut_once(&game);
    try t.expectEqual(1, poisoned(&game));
    cut_once(&game);
    try t.expectEqual(1, poisoned(&game));
    game.skilltree.set_blade_level(.fallow, 2);
    cut_once(&game);
    try t.expectEqual(2, poisoned(&game));
}

test "fallow: a cut spurts poison out of the body, more a level, most away from the player" {
    var last: usize = 0;
    for (1..4) |level| for ([_]mob_types.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 20);
        game.mobs.kind[0] = kind;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        cut(&game, 0, game.player.feet_middle(), false);
        const drops = game.parts.count(.poison_spurt);
        if (kind == .crab) {
            try t.expectEqual(0, drops);
            continue;
        }
        try t.expect(drops > last);
        last = drops;
        var toward_away: i32 = 0;
        for (0..game.parts.n) |i| if (game.parts.kind[i] == .poison_spurt) {
            try t.expect(game.parts.vz[i] > 0);
            toward_away += game.parts.vx[i];
        };
        try t.expect(toward_away > 0);
    };
}

test "fallow: the hook drags a staggered mob its px toward the player" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 30);
    game.player.weapon = .fallow;
    game.player.move = .light3;
    const feet = game.player.feet_middle();
    try t.expect(game.mobs.stagger(0, feet));
    const before = @abs(game.mobs.middle(0)[0] - feet[0]);
    cut(&game, 0, .{ 0, 0 }, false);
    for (0..@import("../../entities/Mobs.zig").stagger_ticks) |_| game.step(.empty);
    const after = @abs(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
    try t.expect(before - after > hook_px - 2 and before - after < hook_px + 2);
}

test "fallow: the heavy dashes the player through a mob, cutting it once" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 24);
    game.player.weapon = .fallow;
    game.mobs.hp[0] = 2000;
    const start_x = game.player.pos[0];
    game.step(test_util.press(.heavy));
    for (0..80) |_| game.step(.empty);
    try t.expectApproxEqAbs(start_x + fallow.dash_px, game.player.pos[0], 1);
    try t.expectEqual(2000 - combat.spec(.fallow, .heavy).damage, game.mobs.hp[0]);
    try t.expectEqual(1, poisoned(&game));
}

test "fallow: the charged spin reaps at its start and each later turn, a turn and px more a level" {
    for ([_]u32{ 3, 4, 5 }, [_]f32{ 80, 100, 120 }, 1..) |want, spin_px, level| {
        var game = Game.init_plain();
        game.player.weapon = .fallow;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        for (0..combat.charge_full + 2) |_| game.step(test_util.press(.heavy));
        var reaps: u32 = 0;
        for (0..100) |_| {
            game.step(.empty);
            if (game.sounds.contains(.fallow_reap)) reaps += 1;
        }
        try t.expectEqual(.charged, game.player.move);
        try t.expectEqual(want, reaps);
        const spec = game.player.spec();
        try t.expectApproxEqAbs(spin_px, spec.step * @as(f32, @floatFromInt(spec.active)), 1e-3);
    }
}

test "fallow: at level 3 one heavy press dashes there and straight back, cutting twice" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 24);
    game.player.weapon = .fallow;
    game.skilltree.set_blade_level(.fallow, 3);
    game.mobs.hp[0] = 2000;
    const start_x = game.player.pos[0];
    game.step(test_util.press(.heavy));
    var went: f32 = 0;
    for (0..120) |_| {
        game.step(.empty);
        went = @max(went, game.player.pos[0] - start_x);
    }
    try t.expectApproxEqAbs(fallow.dash_px, went, 1);
    try t.expectApproxEqAbs(start_x, game.player.pos[0], 1);
    try t.expectEqual(2, poisoned(&game));
}
