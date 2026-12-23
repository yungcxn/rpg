//! tests: the vampire's talons: the rake chain, its sweep and marks, the wounds and what bleeds

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const fight_form_vampire = @import("../../fight/form/vampire.zig");
const Status = @import("../../entity/Status.zig");
const Talons = @import("Talons.zig");
const input_control = @import("../../input/control.zig");
const Game = @import("../../Game.zig");
const combat = @import("../../fight/combat.zig");
const test_util = @import("../test_util.zig");
const particle_kind = @import("../../fx/particle/kind.zig");
const view_fight_status = @import("../../view/fight/status.zig");

const t = std.testing;

fn wounds(game: *const Game) u3 {
    return game.statuses.stacks(Status.Carrier.mob(0), .wound);
}

// the vampire facing a still crab of 1000 hp, its talons out
fn raking() Game {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, 20);
    return game;
}

const Seen = struct {
    motions: std.EnumSet(combat.Motion) = .empty,
    most_wounds: u3 = 0,
};

// the light key pressed `presses` times, each as the last move's chain opens
fn rake(game: *Game, presses: usize) Seen {
    var seen: Seen = .{};
    for (0..presses) |_| {
        game.step(test_util.press(.attack));
        for (0..14) |_| {
            if (game.player.mode == .attack) seen.motions.insert(game.player.spec().motion);
            seen.most_wounds = @max(seen.most_wounds, wounds(game));
            game.step(.empty);
        }
    }
    return seen;
}

test "talons: the rake chain swings right, left, then both hands, on the vampire's strips" {
    var game = raking();
    try t.expectEqual(combat.Weapon.talons, game.player.fighter());
    const seen = rake(&game, 3);
    for ([_]combat.Motion{ .talon_right, .talon_left, .talon_both }) |m| {
        try t.expect(seen.motions.contains(m));
    }
    try t.expect(game.mobs.hp[0] < 1000);
}

fn marks_on(game: *const Game, mob: u8) usize {
    var n: usize = 0;
    for (game.runs.talons.marks) |mark| n += @intFromBool(mark.live and mark.mob == mob);
    return n;
}

test "talons: each rake keeps its hands' sweep and, landed, a mark on the body it tore" {
    var game = raking();
    _ = rake(&game, 1);
    try t.expect(game.runs.talons.sweep.hands == 1);
    try t.expectEqual(@as(usize, 1), marks_on(&game, 0));
    _ = rake(&game, 2);
    try t.expect(game.runs.talons.sweep.hands == 2);
    try t.expectEqual(@as(usize, 3), marks_on(&game, 0));
}

test "talons: a machine bleeds oil, never blood; each landed rake a wound up to three" {
    var game = raking();
    const seen = rake(&game, 6);
    for (game.runs.talons.marks) |mark| if (mark.live) {
        try t.expectEqual(particle_kind.Bleed.oil, mark.bleeds);
    };
    try t.expectEqual(Status.max_for(game.mobs.kind[0], .wound), seen.most_wounds);
    try t.expectEqual(@as(u3, 3), seen.most_wounds);
}

test "talons: the wounds darken the mob and close one by one" {
    var game = raking();
    _ = rake(&game, 2);
    try t.expectEqual(@as(u3, 2), wounds(&game));
    try t.expectEqual(
        .dark,
        view_fight_status.tint(&game.statuses, game.tick, .mob(0)),
    );
    var fell = false;
    var last = wounds(&game);
    for (0..Status.rules.get(.wound).ticks + 30) |_| {
        game.step(.empty);
        const now = wounds(&game);
        try t.expect(now <= last);
        fell = fell or now == last - 1;
        last = now;
    }
    try t.expect(fell);
    try t.expectEqual(@as(u3, 0), wounds(&game));
}

test "talons: a whiff sweeps the hands but marks and wounds nothing" {
    var game = raking();
    game.player.dir = .left;
    const seen = rake(&game, 3);
    try t.expectEqual(@as(usize, 0), marks_on(&game, 0));
    try t.expect(game.runs.talons.sweep.hands > 0);
    try t.expectEqual(@as(u3, 0), seen.most_wounds);
}

// the heavy key pressed once, the move watched to its end
const Bitten = struct {
    clung: bool = false,
    most_lift: f32 = 0,
    // a blood stack gained while it clung
    drank: bool = false,
    // the bitten mob stood where it was caught as long as he clung
    held: bool = true,
    thrown: bool = false,
};

fn bite_once(game: *Game) Bitten {
    var seen: Bitten = .{};
    game.step(test_util.press(.heavy));
    var caught: ?@Vector(2, i32) = null;
    while (game.player.mode == .attack) {
        const move_spec = game.player.spec();
        const kick_off = move_spec.windup + move_spec.active + combat.hop_wait;
        if (game.player.niche.clings and game.player.mode_ticks < kick_off) {
            const at = caught orelse game.mobs.pos[0];
            caught = at;
            seen.held = seen.held and @reduce(.And, at == game.mobs.pos[0]);
        }
        seen.clung = seen.clung or game.player.niche.clings;
        seen.most_lift = @max(seen.most_lift, game.player.hop_lift());
        seen.thrown = seen.thrown or game.runs.knocks.flying.isSet(0);
        const before = game.player.blood.stacks;
        game.step(.empty);
        seen.drank = seen.drank or (seen.clung and game.player.blood.stacks > before);
    }
    return seen;
}

test "talons: the bite leaps onto a mob ahead, clings and drinks, then kicks it away" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, 30);
    const seen = bite_once(&game);
    try t.expect(seen.clung and seen.held and seen.drank and seen.thrown);
    try t.expect(seen.most_lift >= 9);
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expectEqual(@as(u3, 1), wounds(&game));
    try t.expectEqual(@as(f32, 0), game.player.hop_lift());
    try t.expectEqual(@as(u3, 1), game.player.blood.stacks);
}

test "talons: the bite crunches in, then each time the head sinks again, never one sound twice" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, 30);
    const bites = [_]recipe.Id{
        .vamp_bite_crunch, .vamp_bite_chew_a, .vamp_bite_chew_b, .vamp_bite_chew_c,
    };
    // out of his own body: never off to a side
    const own = bites[1..] ++ [_]recipe.Id{ .vamp_bite_leap, .vamp_bite_gulp, .vamp_bite_shove };
    var heard: [bites.len]u8 = @splat(0);
    var last: usize = 0;
    game.step(test_util.press(.heavy));
    while (game.player.mode == .attack) : (game.step(.empty)) {
        for (bites, &heard, 0..) |sound, *times, k| {
            if (!game.sounds.contains(sound)) continue;
            const sinks = fight_form_vampire.sunk(game.player.mode_ticks);
            try t.expect(k == 0 or (k == last + 1 and sinks));
            last = k;
            times.* += 1;
        }
        for (own) |sound| {
            const played = game.sounds.of(sound) orelse continue;
            try t.expectEqual(@as(i8, 0), played.pan);
        }
    }
    try t.expectEqual([bites.len]u8{ 1, 1, 1, 1 }, heard);
}

test "talons: a bite with no mob in its leap lands and bites air: no cling, no hold" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    _ = test_util.mob_target(&game, 30);
    game.player.dir = .left;
    const from = game.player.pos;
    const seen = bite_once(&game);
    try t.expect(!seen.clung and !seen.drank);
    try t.expect(seen.most_lift > 0 and seen.most_lift < 13);
    try t.expect(game.player.pos[0] < from[0]);
    try t.expectEqual(@as(u3, 0), wounds(&game));
}

test "talons: the bite drinks a stack a wound on its mob, its own bite one, three at most" {
    for ([_]usize{ 0, 1, 2, 3 }, [_]u3{ 1, 2, 3, 3 }) |cuts, drunk| {
        var game = Game.init_plain();
        game.player.form = .vampire;
        game.mobs.hp[0] = 1000;
        _ = test_util.mob_target(&game, 30);
        _ = game.statuses.inflict(0, .wound, 3, cuts);
        _ = bite_once(&game);
        try t.expectEqual(drunk, game.player.blood.stacks);
    }
}

// the vampire facing a still crab of 1000 hp `dx` px ahead with `cuts` wounds, hurt
fn drainable(dx: i32, cuts: usize) Game {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, dx);
    _ = game.statuses.inflict(0, .wound, 3, cuts);
    game.vitals.health = 40;
    return game;
}

fn holding(also: ?input_control.Action) input_control.Actions {
    var acts = test_util.press(.heavy);
    if (also) |action| acts.insert(action);
    return acts;
}

test "talons: the bite held drains a wounded mob ahead: held still, healing, stacks, mana" {
    var game = drainable(40, 3);
    const mana = game.vitals.mana;
    const at = game.mobs.pos[0];
    for (0..120) |_| {
        game.step(holding(null));
        try t.expect(@reduce(.And, game.mobs.pos[0] == at));
    }
    try t.expectEqual(combat.Move.charge, game.player.move);
    try t.expectEqual(@as(u8, 0), game.runs.talons.drained);
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expect(game.vitals.health > 40);
    try t.expect(game.vitals.mana < mana);
    try t.expect(game.player.blood.stacks > 0);
    for (0..30) |_| game.step(.empty);
    try t.expect(game.player.mode != .attack or game.player.move == .charged);
}

test "talons: the drain is heard as one slow pull after another, none with nothing to drink" {
    for ([_]usize{ 3, 0 }) |cuts| {
        var game = drainable(40, cuts);
        var pulls: usize = 0;
        for (0..Talons.pull_every * 3) |_| {
            game.step(holding(null));
            pulls += @intFromBool(game.sounds.contains(.vamp_pull));
        }
        try t.expectEqual(@as(usize, if (cuts > 0) 3 else 0), pulls);
    }
}

// steps the bursts' hit stops hold the tick still, at most
const frozen = 60;

fn taut(node: @import("../../skilltree/node.zig").Id) Game {
    var game = drainable(40, 3);
    game.skilltree.owned.insert(node);
    for (0..Talons.taut_from + 20) |_| game.step(holding(null));
    return game;
}

test "talons: at level 3 a long drain let go grips: a blow a wound, all closed, fed and healed" {
    var game = taut(.drain_3);
    try t.expect(game.player.niche.taut);
    const before = game.mobs.hp[0];
    game.player.blood = .{};
    game.vitals.health = 10;
    const at = game.mobs.pos[0];
    game.step(.empty);
    try t.expectEqual(combat.Move.finisher, game.player.move);
    var bursts: usize = 0;
    for (0..Talons.burst_ticks + frozen) |_| {
        game.step(.empty);
        bursts += @intFromBool(game.sounds.contains(.vamp_grip_burst));
    }
    try t.expectEqual(@as(usize, 3), bursts);
    try t.expectEqual(@as(u3, 0), wounds(&game));
    try t.expect(game.mobs.hp[0] + 3 * 12 <= before);
    try t.expect(game.mobs.pos[0][0] > at[0]);
    try t.expect(game.player.blood.stacks >= 2 and game.vitals.health > 10);
    try t.expect(!game.runs.talons.burst.live and !game.player.niche.taut);
}

test "talons: a grip that fells its mob still sends the blood of every wound home" {
    var game = taut(.drain_3);
    game.mobs.hp[0] = 2;
    game.mobs.shield[0].heat();
    game.player.blood = .{};
    game.vitals.health = 10;
    for (0..Talons.burst_ticks + frozen) |_| game.step(.empty);
    try t.expect(!game.mobs.alive(0));
    try t.expect(game.player.blood.stacks >= 2 and game.vitals.health >= 10 + 3 * 4);
}

test "talons: no grip below level 3, nor from a drain let go before its threads are taut" {
    var second = taut(.vampire_drain);
    try t.expect(!second.player.niche.taut);
    second.step(.empty);
    try t.expectEqual(combat.Move.charged, second.player.move);
    var early = drainable(40, 3);
    early.skilltree.owned.insert(.drain_3);
    for (0..Talons.taut_from / 2) |_| early.step(holding(null));
    early.step(.empty);
    try t.expectEqual(combat.Move.charged, early.player.move);
    try t.expectEqual(@as(u3, 3), wounds(&early));
}

test "talons: what he claws, bites or drains down throws no balls, its wounds burst instead" {
    for ([_]input_control.Action{ .attack, .heavy, .heavy }, 0..) |action, k| {
        const drains = k == 2;
        var game = drainable(if (action == .attack) 20 else 40, 3);
        game.mobs.hp[0] = 5;
        game.mobs.shield[0].heat();
        if (action == .heavy and !drains) game.mobs.pos[0][0] -= fixed.from_px(.{ 10, 0 })[0];
        var burst = false;
        for (0..150) |tick| {
            const held = drains or tick < 2;
            game.step(if (held) test_util.press(action) else .empty);
            burst = burst or game.runs.talons.burst.live;
            for ([_]particle_kind.Id{ .oil, .scrap }) |ball| {
                try t.expectEqual(@as(usize, 0), game.parts.count(ball));
            }
        }
        try t.expect(burst and !game.mobs.alive(0));
    }
}

test "talons: the drain drinks faster the more wounds, nothing from an unwounded mob" {
    var hp_after: [4]u16 = undefined;
    for (0..4) |cuts| {
        var game = drainable(40, cuts);
        for (0..120) |_| game.step(holding(null));
        hp_after[cuts] = game.mobs.hp[0];
    }
    try t.expectEqual(@as(u16, 1000), hp_after[0]);
    try t.expect(hp_after[1] > hp_after[2] and hp_after[2] > hp_after[3]);
}

test "talons: the drain stands rooted at its level 1 and walks from level 2" {
    for ([_]bool{ false, true }) |second| {
        var game = drainable(40, 3);
        if (second) game.skilltree.owned.insert(.vampire_drain);
        for (0..20) |_| game.step(holding(null));
        const from = game.player.pos;
        for (0..30) |_| game.step(holding(.down));
        try t.expectEqual(combat.Move.charge, game.player.move);
        try t.expectEqual(second, game.player.pos[1] != from[1]);
    }
}
