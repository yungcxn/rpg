//! tests: the vampire's talons: the rake chain, its smear and cuts, the wounds and what bleeds

const std = @import("std");
const Status = @import("../../entity/Status.zig");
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
    kinds: std.EnumSet(particle_kind.Id) = .empty,
    most_wounds: u3 = 0,
};

// the light key pressed `presses` times, each as the last move's chain opens
fn rake(game: *Game, presses: usize) Seen {
    var seen: Seen = .{};
    for (0..presses) |_| {
        game.step(test_util.press(.attack));
        for (0..14) |_| {
            if (game.player.mode == .attack) seen.motions.insert(game.player.spec().motion);
            for (0..game.parts.n) |i| seen.kinds.insert(game.parts.kind[i]);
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

test "talons: the wind up glints, each rake smears its hands' path and tears four cuts" {
    var game = raking();
    const seen = rake(&game, 1);
    try t.expect(seen.kinds.contains(.talon_glint));
    try t.expect(seen.kinds.contains(.talon_smear));
    try t.expect(seen.kinds.contains(.talon_cut));
}

test "talons: a machine bleeds oil, never blood; each landed rake a wound up to three" {
    var game = raking();
    const seen = rake(&game, 6);
    try t.expect(seen.kinds.contains(.oil_drop));
    try t.expect(!seen.kinds.contains(.blood_drop) and !seen.kinds.contains(.blood_drip));
    try t.expectEqual(Status.max_for(game.mobs.kind[0], .wound), seen.most_wounds);
    try t.expectEqual(@as(u3, 3), seen.most_wounds);
}

test "talons: the wounds darken the mob, drip what it bleeds, and close one by one" {
    var game = raking();
    _ = rake(&game, 2);
    try t.expectEqual(@as(u3, 2), wounds(&game));
    try t.expectEqual(
        .dark,
        view_fight_status.tint(&game.statuses, game.tick, 0),
    );
    var dripped = false;
    var fell = false;
    var last = wounds(&game);
    for (0..Status.rules.get(.wound).ticks + 30) |_| {
        game.step(.empty);
        for (0..game.parts.n) |i| dripped = dripped or game.parts.kind[i] == .oil_drip;
        const now = wounds(&game);
        try t.expect(now <= last);
        fell = fell or now == last - 1;
        last = now;
    }
    try t.expect(dripped and fell);
    try t.expectEqual(@as(u3, 0), wounds(&game));
}

test "talons: a whiff tears nothing and wounds nothing" {
    var game = raking();
    game.player.dir = .left;
    const seen = rake(&game, 3);
    try t.expect(!seen.kinds.contains(.talon_cut) and !seen.kinds.contains(.oil_drop));
    try t.expect(seen.kinds.contains(.talon_smear));
    try t.expectEqual(@as(u3, 0), seen.most_wounds);
}

// the heavy key pressed once, the move watched to its end
const Bitten = struct {
    clung: bool = false,
    most_lift: f32 = 0,
    sipped: bool = false,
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
        for (0..game.parts.n) |i| seen.sipped = seen.sipped or game.parts.kind[i] == .oil_sip;
        game.step(.empty);
    }
    return seen;
}

test "talons: the bite leaps onto a mob ahead, clings and sips, then kicks it away" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    _ = test_util.mob_target(&game, 30);
    const seen = bite_once(&game);
    try t.expect(seen.clung and seen.held and seen.sipped and seen.thrown);
    try t.expect(seen.most_lift >= 9);
    try t.expect(game.mobs.hp[0] < 1000);
    try t.expectEqual(@as(u3, 1), wounds(&game));
    try t.expectEqual(@as(f32, 0), game.player.hop_lift());
    try t.expectEqual(@as(u3, 3), game.player.blood.stacks);
}

test "talons: a bite with no mob in its leap lands and bites air: no cling, no hold" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    _ = test_util.mob_target(&game, 30);
    game.player.dir = .left;
    const from = game.player.pos;
    const seen = bite_once(&game);
    try t.expect(!seen.clung and !seen.sipped);
    try t.expect(seen.most_lift > 0 and seen.most_lift < 13);
    try t.expect(game.player.pos[0] < from[0]);
    try t.expectEqual(@as(u3, 0), wounds(&game));
}

test "talons: the bite fills the blood stacks no further than three, the drain's share above" {
    var game = Game.init_plain();
    game.player.form = .vampire;
    game.mobs.hp[0] = 1000;
    game.player.blood.stacks = 4;
    _ = test_util.mob_target(&game, 30);
    _ = bite_once(&game);
    try t.expectEqual(@as(u3, 4), game.player.blood.stacks);
}
