//! tests: Fallow: poison in its cuts, what it leaves lying, the row, the round, the heads

const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const entity_mob = @import("../../entity/mob.zig");
const Fallow = @import("Fallow.zig");
const combat = @import("../../fight/combat.zig");
const std = @import("std");
const fixed = @import("engine:fixed.zig");
const fallow_beats = @import("../../art/weapon/fallow/beats.zig");
const test_util = @import("../test_util.zig");
const recipe = @import("recipe");

const t = std.testing;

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
    for (1..4) |level| for ([_]entity_mob.Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 20);
        game.mobs.kind[0] = kind;
        game.skilltree.set_blade_level(.fallow, @intCast(level));
        const blow = test_util.blow(0, game.player.feet_middle());
        game.runs.fallow.cut(test_util.context(&game), blow);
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

// him at a level with the scythe, a foe that lives through all of it
fn armed(level: u8, ahead: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, ahead);
    game.player.weapon = .fallow;
    game.skilltree.set_blade_level(.fallow, @intCast(level));
    game.mobs.hp[0] = 2000;
    return game;
}

fn lie(game: *const Game) u32 {
    const fallow = &game.runs.fallow;
    var n: u32 = 0;
    for (&fallow.lying) |*one| {
        n += @intFromBool(one.until > fallow.clock and one.trodden == null);
    }
    return n;
}

fn stand(game: *const Game) u32 {
    const fallow = &game.runs.fallow;
    var n: u32 = 0;
    for (&fallow.standing) |*one| n += @intFromBool(one.until > fallow.clock);
    return n;
}

test "fallow: a light takes him a step back and leaves stalks across the way, at 3 six teasels" {
    for (1..4) |level| {
        var game = armed(@intCast(level), 200);
        const from = fixed.to_float(game.player.pos)[0];
        game.step(test_util.press(.attack));
        for (0..40) |_| game.step(.empty);
        const gone = fixed.to_float(game.player.pos)[0] - from;
        try t.expect(gone < -7 and gone > -20);
        if (level == 3) try t.expectEqual(6, lie(&game)) else try t.expect(lie(&game) >= 5);
        // it fades by itself
        for (0..400) |_| game.step(.empty);
        try t.expectEqual(0, lie(&game));
    }
}

test "fallow: who treads on a stalk pays with a stack, once while it crosses" {
    var game = armed(1, 200);
    const fallow = &game.runs.fallow;
    const feet = fixed.px_float(game.mobs.feet(0));
    for (fallow.lying[0..4]) |*one| one.* = .{
        .at = feet,
        .born = 0,
        .until = 400,
    };
    fallow.clock = 100;
    fallow.step(test_util.context(&game), null);
    try t.expectEqual(1, poisoned(&game));
    for (fallow.lying[0..4]) |*one| try t.expect(one.trodden != null);
    const paid = fallow.pays[0];
    fallow.step(test_util.context(&game), null);
    try t.expectEqual(paid, fallow.pays[0]);
}

test "fallow: level 3's heads cling to who treads, five at most, and burst at the hook" {
    var game = armed(3, 200);
    const fallow = &game.runs.fallow;
    const feet = fixed.px_float(game.mobs.feet(0));
    for (fallow.lying[0..7]) |*one| one.* = .{ .at = feet, .level = 2, .until = 400 };
    fallow.clock = 100;
    fallow.step(test_util.context(&game), null);
    try t.expectEqual(Fallow.most_heads, fallow.clings[0].n);
    game.player.move = .light3;
    const before = game.mobs.hp[0];
    fallow.cut(test_util.context(&game), test_util.blow(0, game.player.feet_middle()));
    for (0..60) |_| fallow.step(test_util.context(&game), null);
    try t.expectEqual(0, fallow.clings[0].n);
    try t.expect(game.mobs.hp[0] < before);
}

test "fallow: one heavy press reaps three times, then the row comes down on the foe" {
    for (1..4) |level| {
        var game = armed(@intCast(level), 24);
        game.step(test_util.press(.heavy));
        var hits: u32 = 0;
        var most: u32 = 0;
        var hp = game.mobs.hp[0];
        for (0..150) |_| {
            // it stands to it
            game.mobs.state[0] = .stagger;
            game.step(.empty);
            most = @max(most, stand(&game));
            if (game.mobs.hp[0] < hp) hits += 1;
            hp = game.mobs.hp[0];
        }
        try t.expect(most >= 8 and most < Fallow.standing_most);
        try t.expect(hits >= 4);
        for (0..200) |_| game.step(.empty);
        try t.expectEqual(0, stand(&game));
    }
}

test "fallow: struck before the row falls nothing stays standing" {
    var game = armed(2, 200);
    game.step(test_util.press(.heavy));
    for (0..60) |_| game.step(.empty);
    try t.expect(stand(&game) > 0);
    game.player.mode = .idle;
    for (0..260) |_| game.step(.empty);
    try t.expectEqual(0, stand(&game));
    try t.expectEqual(null, game.runs.fallow.comes);
}

test "fallow: the spin turns once more and goes farther a level, then the round falls outward" {
    for (1..4, fallow_beats.spin_px) |level, far| {
        var game = armed(@intCast(level), 400);
        for (0..combat.charge_full + 2) |_| game.step(test_util.press(.heavy));
        const from = fixed.to_float(game.player.pos)[0];
        var turns: u32 = 0;
        var most: u32 = 0;
        for (0..110) |_| {
            game.step(.empty);
            for (turn_words) |word| turns += @intFromBool(game.sounds.contains(word[level - 1]));
            most = @max(most, stand(&game));
        }
        try t.expectEqual(level + 1, turns);
        try t.expectApproxEqAbs(far, fixed.to_float(game.player.pos)[0] - from, 2);
        try t.expect(most >= 12);
    }
}

const turn_words = [_][3]recipe.Id{
    .{ .fallow_turn1_1, .fallow_turn1_2, .fallow_turn1_3 },
    .{ .fallow_turn2_1, .fallow_turn2_2, .fallow_turn2_3 },
    .{ .fallow_turn4_3, .fallow_turn3_2, .fallow_turn3_3 },
    .{ .fallow_turn4_3, .fallow_turn4_3, .fallow_turn4_3 },
};

// the ticks from now on a sound is first heard, null: never
fn heard_at(game: *Game, comptime ids: []const recipe.Id, ticks: usize) [ids.len]?usize {
    var out: [ids.len]?usize = @splat(null);
    for (0..ticks) |tick| {
        for (ids, &out) |id, *at| if (at.* == null and game.sounds.contains(id)) {
            at.* = tick;
        };
        game.step(.empty);
    }
    return out;
}

test "fallow: the heavy is heard blow by blow, then a breath, then the row as it goes over" {
    var game = armed(3, 400);
    game.mobs.n = 0;
    game.step(test_util.press(.heavy));
    const at = heard_at(&game, &.{
        .fallow_low_3,  .fallow_again_3, .fallow_hang_3, .fallow_reaps_3, .fallow_falls_3,
        .fallow_runs_3,
    }, 120);
    for (at[0..5], at[1..]) |before, after| try t.expect(before.? < after.?);
    try t.expect(at[4].? - at[3].? > 30);
    try t.expect(at[5].? - at[4].? >= Fallow.falls_ticks);
}

test "fallow: the heavy held gives a stage at a time, the round comes up, then falls" {
    var game = armed(2, 400);
    game.mobs.n = 0;
    var at: [3]?usize = @splat(null);
    const stages = [_]recipe.Id{ .fallow_stage1_2, .fallow_stage2_2, .fallow_stage3_2 };
    for (0..combat.charge_full + 2) |tick| {
        game.step(test_util.press(.heavy));
        for (stages, &at) |id, *own| if (game.sounds.contains(id)) {
            try t.expectEqual(null, own.*);
            own.* = tick;
        };
    }
    try t.expect(at[0].? < at[1].? and at[1].? < at[2].?);
    const then = heard_at(&game, &.{ .fallow_turn1_2, .fallow_stands_2, .fallow_round_2 }, 120);
    try t.expect(then[0].? < then[1].? and then[1].? < then[2].?);
}

test "fallow: however many tread a stalk is heard now and then, heads go off to the low one" {
    var game = armed(3, 30);
    for (0..4) |_| _ = test_util.mob_target(&game, 30);
    for (0..game.mobs.n) |i| game.mobs.hp[i] = 9000;
    const fallow = &game.runs.fallow;
    fallow.clock = 100;
    const feet = fixed.px_float(game.mobs.feet(0));
    for (fallow.lying[0..40]) |*one| one.* = .{ .at = feet, .level = 2, .until = 900 };
    const context = test_util.context(&game);
    var treads: u32 = 0;
    for (0..12) |_| {
        game.sounds = .empty;
        fallow.step(context, null);
        treads += words_of(&game, "clings");
    }
    try t.expect(treads >= 1 and treads <= 3);
    game.player.move = .light3;
    fallow.cut(context, test_util.blow(0, game.player.feet_middle()));
    var last: u32 = 0;
    for (0..50) |_| {
        game.sounds = .empty;
        fallow.step(context, null);
        // all five foes' heads go at once, as one
        try t.expect(words_of(&game, "pops") + words_of(&game, "pods") <= 1);
        if (game.sounds.contains(.fallow_pods_3)) last += 1;
    }
    try t.expectEqual(1, last);
}

fn words_of(game: *const Game, comptime word: []const u8) u32 {
    var n: u32 = 0;
    for (game.sounds.slice()) |one| {
        n += @intFromBool(std.mem.startsWith(u8, @tagName(one.sound), "fallow_" ++ word));
    }
    return n;
}

test "fallow: the strip stays two blows long, nothing lies or stands on solid ground" {
    var game = armed(3, 400);
    for (0..260) |tick| {
        game.vitals.stamina = 9000;
        game.step(if (tick % 8 == 0) test_util.press(.attack) else .empty);
        try t.expect(lie(&game) <= 11);
    }
    try t.expect(lie(&game) >= 6);
    for (0..400) |_| game.step(.empty);
    game.solid = .full;
    game.step(test_util.press(.attack));
    for (0..40) |_| game.step(.empty);
    try t.expectEqual(0, lie(&game));
    game.step(test_util.press(.heavy));
    for (0..60) |_| {
        game.step(.empty);
        try t.expectEqual(0, stand(&game));
    }
}

test "fallow: who carries heads sheds as it walks, the ground dies under it" {
    var game = armed(3, 60);
    const fallow = &game.runs.fallow;
    fallow.clock = 100;
    fallow.clings[0] = .{ .n = 3, .until = 900, .shed = fixed.px_float(game.mobs.feet(0)) };
    const context = test_util.context(&game);
    fallow.step(context, null);
    try t.expectEqual(0, dead(&game));
    for (0..4) |_| {
        game.mobs.pos[0] += fixed.from_px(.{ 10, 0 });
        fallow.step(context, null);
    }
    try t.expectEqual(4, dead(&game));
    try t.expectEqual(1, words_of(&game, "sheds"));
}

fn dead(game: *const Game) u32 {
    const fallow = &game.runs.fallow;
    var n: u32 = 0;
    for (&fallow.dead) |*one| n += @intFromBool(one.until > fallow.clock);
    return n;
}

test "fallow: the row falls the way and as far as it was let go, whatever he does by then" {
    for ([_]bool{ false, true }) |turns| {
        var game = Game.init_plain();
        const fallow = &game.runs.fallow;
        fallow.comes = .{
            .at = fallow.clock + 3,
            .middle = fixed.px_float(game.player.feet_middle()),
            .round = false,
            .level = 2,
            .dir = .right,
        };
        game.player.gain = 0;
        if (turns) game.player.dir = .left;
        for (0..4) |_| if (fallow.front == null) game.step(.{});
        try t.expectEqual([2]f32{ 1, 0 }, fallow.front.?.way);
    }
}
