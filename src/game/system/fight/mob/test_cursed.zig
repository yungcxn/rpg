//! tests: the cursed swordsman in play: into the air he hungers, fed he is calm, three take himself

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const Shield = @import("../../../entity/mob/Shield.zig");
const entity_mob_cursed = @import("../../../entity/mob/cursed.zig");
const fight_mob_cursed = @import("cursed.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const thirst = entity_mob_cursed.thirst;
const near = [2]i32{ 34, 0 };
const far = [2]i32{ 100, 0 };

fn field(level: u8) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.cursed});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    entity_mob_cursed.comes_as(&game.mobs, 0, level - 1);
    return game;
}

fn step(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
    game.vitals.health = 100;
    game.step(.empty);
}

fn is_out(game: *const Game, kind: Loose.Kind) bool {
    return std.mem.findScalar(Loose.Kind, game.loose.kind[0..game.loose.n], kind) != null;
}

// near him until he draws back and his cut is over, out of its way as it comes or not
fn cut(game: *Game, dodged: bool) !void {
    for (0..300) |_| {
        step(game, near);
        if (game.mobs.lunging(0)) break;
        // quickened he may take two of his ticks in one
        if (game.mobs.state[0] == .windup and game.mobs.timer[0] <= 2 and dodged) break;
    } else return error.NeverCut;
    for (0..40) |_| {
        step(game, if (dodged) far else near);
        if (game.mobs.state[0] == .recover or game.mobs.state[0] == .own) return;
    }
    return error.CutsForEver;
}

fn blow(game: *Game, damage: u16) bool {
    const from = game.mobs.middle(0) + fixed.from_px(.{ 0, 20 });
    return fight_hit.hit_mob(game.make_scene(), 0, .light, damage, 0, from, .clank);
}

test "who stands there is cut and poisoned and never cracks him, whichever level he is" {
    for (1..entity_mob_cursed.levels + 1) |level| {
        var game = field(@intCast(level));
        for (0..4) |_| {
            game.statuses.clear(.player);
            try cut(&game, false);
            try t.expect(game.statuses.stacks(.player, .poison) > 0);
            for (0..2) |_| step(&game, far);
            try t.expectEqual(0, entity_mob_cursed.hunger(&game.mobs, 0));
        }
        try t.expectEqual(0, game.mobs.shield[0].cracks);
        try t.expect(!is_out(&game, .gash));
    }
}

test "each cut dodged scars the turf and quickens him; the third is his own, a crack" {
    var game = field(1);
    for (1..Shield.hot_at + 1) |cracks| {
        for (1..thirst) |count| {
            try cut(&game, true);
            try t.expectEqual(count, entity_mob_cursed.hunger(&game.mobs, 0));
            try t.expectEqual(count, game.statuses.stacks(.mob(0), .agility));
        }
        try cut(&game, true);
        try t.expect(is_out(&game, .gash));
        for (0..entity_mob_cursed.turn_ticks + 2) |_| step(&game, far);
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        try t.expectEqual(0, game.statuses.stacks(.mob(0), .agility));
        try t.expect(is_out(&game, .gore));
        for (0..entity_mob_cursed.knees_ticks) |_| step(&game, far);
        try t.expect(game.mobs.state[0] != .own);
    }
    try t.expect(game.mobs.shield[0].hot());
}

test "a blow on him between two cuts feeds the blade: the count and his quickness are gone" {
    var game = field(1);
    for (0..2) |_| try cut(&game, true);
    try t.expect(blow(&game, 1));
    try t.expect(game.mobs.shield[0].fresh(.glint));
    // the blow holds the world a moment
    for (0..8) |_| step(&game, far);
    try t.expectEqual(0, entity_mob_cursed.hunger(&game.mobs, 0));
    try t.expectEqual(0, game.statuses.stacks(.mob(0), .agility));
    try cut(&game, true);
    try t.expectEqual(1, entity_mob_cursed.hunger(&game.mobs, 0));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "hot any blow ends him: his own blade comes down, what he had on him lies about" {
    for (1..entity_mob_cursed.levels + 1) |level| {
        var game = field(@intCast(level));
        game.mobs.shield[0].heat();
        try t.expect(blow(&game, 1) and !game.mobs.alive(0));
        var ticks: usize = 0;
        while (game.mobs.timer[0] > 0) : (ticks += 1) {
            step(&game, far);
            if (game.mobs.timer[0] == entity_mob_cursed.row.death - fight_mob_cursed.End.breaks - 5)
                try t.expectEqual(level != 2, is_out(&game, .relic));
        }
        try t.expect(ticks >= entity_mob_cursed.row.death and is_out(&game, .gore));
    }
}

test "asleep and awake again one of the three stands there, each comes in some of the wakings" {
    var game = field(1);
    var seen: [entity_mob_cursed.levels]bool = @splat(false);
    for (0..24) |_| {
        game.mobs.rest(0);
        step(&game, far);
        const level = entity_mob_cursed.level_of(&game.mobs, 0);
        seen[level - 1] = true;
        step(&game, far);
        try t.expectEqual(level, entity_mob_cursed.level_of(&game.mobs, 0));
    }
    for (seen) |came| try t.expect(came);
}
