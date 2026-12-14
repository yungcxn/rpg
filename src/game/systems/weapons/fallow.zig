//! Fallow, the scythe: poison in its cuts, the hook's drag, the way back
// kb/design/weapons.txt Fallow

const std = @import("std");
const Game = @import("../../Game.zig");
const Status = @import("../fight/Status.zig");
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
    if (game.statuses.inflict(i, .poison, most, 1)) game_sound.play_at(
        game,
        .poison_hiss,
        game.mobs.middle(i)[0],
    );
    if (game.player.move == .light3) game.mobs.pull(i, game.player.feet_middle(), hook_px);
}

/// the spin whirls a turn more a level (set outside the spin, never mid whirl); each new turn
/// of the whirling spin reaps again; level 3: the heavy's own press carries on into the dash
/// back as its chain opens
pub fn step(game: *Game, _: ?[4]f32) void {
    const p = &game.player;
    if (p.fighter() != .fallow) return;
    const spinning = p.mode == .attack and p.move == .charged;
    if (!spinning) p.niche.more_turns = game.blade_gain(.fallow);
    if (p.mode != .attack) return;
    if (combat.whirl_turn(p.spec(), p.mode_ticks)) |turn| {
        const pitch: i8 = @intCast(turn_pitch * turn);
        game_sound.play_pitched(game, .fallow_reap, p.feet_middle()[0], turn_gain, pitch);
    }
    if (game.blade_gain(.fallow) < 2) return;
    if (p.move != .heavy or p.mode_ticks != p.spec().chain_from) return;
    p.buffered = .heavy;
    p.buffer_age = 0;
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const mob_types = @import("../../entities/mobs/types.zig");
const fallow = @import("../../fight/weapons/fallow.zig");
const game_sound = @import("../audio/sound.zig");

fn poisoned(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.mob(0), .poison);
}

fn cut_once(g: *Game) void {
    _ = test_util.mob_target(g, 20);
    g.step(test_util.press(.attack));
    for (0..60) |_| g.step(.empty);
}

test "fallow: a landed cut poisons up to its level: level 1 one stack, level 2 two" {
    var g = Game.init_plain();
    g.player.weapon = .fallow;
    g.mobs.hp[0] = 2000;
    cut_once(&g);
    try t.expectEqual(1, poisoned(&g));
    cut_once(&g);
    try t.expectEqual(1, poisoned(&g));
    g.skilltree.set_blade_level(.fallow, 2);
    cut_once(&g);
    try t.expectEqual(2, poisoned(&g));
}

test "fallow: a cut spurts poison out of the body, more a level, most away from the player" {
    var last: usize = 0;
    for (1..4) |level| for ([_]mob_types.Kind{ .grazer, .crab }) |kind| {
        var g = Game.init_plain();
        _ = test_util.mob_target(&g, 20);
        g.mobs.kind[0] = kind;
        g.skilltree.set_blade_level(.fallow, @intCast(level));
        cut(&g, 0, g.player.feet_middle(), false);
        const drops = g.parts.count(.poison_spurt);
        if (kind == .crab) {
            try t.expectEqual(0, drops);
            continue;
        }
        try t.expect(drops > last);
        last = drops;
        var toward_away: i32 = 0;
        for (0..g.parts.n) |i| if (g.parts.kind[i] == .poison_spurt) {
            try t.expect(g.parts.vz[i] > 0);
            toward_away += g.parts.vx[i];
        };
        try t.expect(toward_away > 0);
    };
}

test "fallow: the hook drags a staggered mob its px toward the player" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 30);
    g.player.weapon = .fallow;
    g.player.move = .light3;
    const me = g.player.feet_middle();
    try t.expect(g.mobs.stagger(0, me));
    const before = @abs(g.mobs.middle(0)[0] - me[0]);
    cut(&g, 0, .{ 0, 0 }, false);
    for (0..@import("../../entities/Mobs.zig").stagger_ticks) |_| g.step(.empty);
    const after = @abs(g.mobs.middle(0)[0] - g.player.feet_middle()[0]);
    try t.expect(before - after > hook_px - 2 and before - after < hook_px + 2);
}

test "fallow: the heavy dashes the player through a mob, cutting it once" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 24);
    g.player.weapon = .fallow;
    g.mobs.hp[0] = 2000;
    const x = g.player.pos[0];
    g.step(test_util.press(.heavy));
    for (0..80) |_| g.step(.empty);
    try t.expectApproxEqAbs(x + fallow.dash_px, g.player.pos[0], 1);
    try t.expectEqual(2000 - combat.spec(.fallow, .heavy).damage, g.mobs.hp[0]);
    try t.expectEqual(1, poisoned(&g));
}

test "fallow: the charged spin reaps at its start and each later turn, a turn and px more a level" {
    for ([_]u32{ 3, 4, 5 }, [_]f32{ 80, 100, 120 }, 1..) |want, px, level| {
        var g = Game.init_plain();
        g.player.weapon = .fallow;
        g.skilltree.set_blade_level(.fallow, @intCast(level));
        for (0..combat.charge_full + 2) |_| g.step(test_util.press(.heavy));
        var reaps: u32 = 0;
        for (0..100) |_| {
            g.step(.empty);
            if (g.sounds.contains(.fallow_reap)) reaps += 1;
        }
        try t.expectEqual(.charged, g.player.move);
        try t.expectEqual(want, reaps);
        const s = g.player.spec();
        try t.expectApproxEqAbs(px, s.step * @as(f32, @floatFromInt(s.active)), 1e-3);
    }
}

test "fallow: at level 3 one heavy press dashes there and straight back, cutting twice" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 24);
    g.player.weapon = .fallow;
    g.skilltree.set_blade_level(.fallow, 3);
    g.mobs.hp[0] = 2000;
    const x = g.player.pos[0];
    g.step(test_util.press(.heavy));
    var went: f32 = 0;
    for (0..120) |_| {
        g.step(.empty);
        went = @max(went, g.player.pos[0] - x);
    }
    try t.expectApproxEqAbs(fallow.dash_px, went, 1);
    try t.expectApproxEqAbs(x, g.player.pos[0], 1);
    try t.expectEqual(2, poisoned(&g));
}
