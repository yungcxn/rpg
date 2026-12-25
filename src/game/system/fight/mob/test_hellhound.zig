//! tests: the hellhound in play: a head shot, its neck shut or grown anew, heads alone, his end

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_hellhound = @import("../../../entity/mob/hellhound.zig");
const fight_mob_hellhound = @import("hellhound.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const necks = entity_mob_hellhound.necks;

// him awake, the player so many px beside him
fn room(off: i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, &.{game_overworld.built.mob_homes[0]}, &.{.hellhound});
    game.solid = .empty;
    test_util.feet_at(&game, game.mobs.feet(0) + fixed.from_px(.{ off, 0 }));
    game.mobs.state[0] = .chase;
    return game;
}

fn step(game: *Game) void {
    game.vitals.health = 100;
    game.step(.empty);
}

fn thing(game: *const Game, kinds: []const Loose.Kind) ?usize {
    for (game.loose.kind[0..game.loose.n], 0..) |kind, k| {
        if (std.mem.findScalar(Loose.Kind, kinds, kind) != null) return k;
    }
    return null;
}

const alone = [_]Loose.Kind{
    .snout_flies, .snout_hops, .snout_squats, .snout_snaps, .snout_rests,
};

fn until_shot(game: *Game) !usize {
    for (0..600) |_| {
        step(game);
        if (thing(game, &.{.snout_flies})) |k| {
            if (game.loose.age[k] <= 1) return fight_mob_hellhound.snout_of(&game.loose, k).neck;
        }
    }
    return error.NeverShot;
}

fn blow(game: *Game, before: bool) void {
    const out = fixed.scale(game.mobs.face[0], fixed.sub(20));
    const middle = game.mobs.middle(0);
    fight_hit.mob_blow(game.make_scene(), 0, 30, if (before) middle + out else middle - out, 1);
}

test "a neck he shot from glows its time, buds and bears a head again; the old one drops" {
    var game = room(-110);
    const which = try until_shot(&game);
    for (0..Loose.life.get(.neck) - 2) |tick| {
        const now = entity_mob_hellhound.neck(&game.mobs, 0, which);
        const buds = tick + 1 >= fight_mob_hellhound.glows_ticks;
        try t.expectEqual(if (buds) entity_mob_hellhound.Neck.buds else .glows, now);
        try t.expect(thing(&game, &alone) != null);
        // his other heads stay on
        game.mobs.state[0] = .stagger;
        game.mobs.timer[0] = 9;
        step(&game);
    }
    for (0..3) |_| step(&game);
    try t.expectEqual(.whole, entity_mob_hellhound.neck(&game.mobs, 0, which));
    try t.expectEqual(null, thing(&game, &alone));
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "three cuts on three glowing necks and he bursts of his own fire" {
    var game = room(-110);
    for (1..necks + 1) |cracks| {
        const which = try until_shot(&game);
        blow(&game, false);
        try t.expectEqual(.glows, entity_mob_hellhound.neck(&game.mobs, 0, which));
        blow(&game, true);
        try t.expectEqual(.shut, entity_mob_hellhound.neck(&game.mobs, 0, which));
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        for (0..2) |_| step(&game);
        try t.expectEqual(null, thing(&game, &alone));
        try t.expectEqual(null, thing(&game, &.{.neck}));
    }
    for (0..entity_mob_hellhound.swells_ticks + 2) |_| step(&game);
    try t.expect(!game.mobs.alive(0));
    for (0..fight_mob_hellhound.End.bursts) |_| step(&game);
    try t.expect(thing(&game, &.{.scorch}) != null);
}

test "a head alone comes after you and bites; a blade ends it and the neck glows on" {
    var game = room(-110);
    const which = try until_shot(&game);
    test_util.feet_at(&game, game.player.feet_middle() + fixed.from_px(.{ 0, 40 }));
    var snapped = false;
    for (0..fight_mob_hellhound.glows_ticks - 4) |_| {
        step(&game);
        snapped = snapped or thing(&game, &.{.snout_snaps}) != null;
    }
    try t.expect(snapped);
    const k = thing(&game, &alone).?;
    const at = fixed.px(game.loose.at[k]);
    fight_mob_hellhound.cut(game.make_scene(), .{ at[0] - 8, at[1] - 16, 16, 20 });
    try t.expectEqual(null, thing(&game, &alone));
    try t.expectEqual(.glows, entity_mob_hellhound.neck(&game.mobs, 0, which));
}

test "a neck whose clock found no room among the things grows at once" {
    var game = room(-110);
    entity_mob_hellhound.becomes(&game.mobs, 0, 1, .glows);
    step(&game);
    try t.expectEqual(.whole, entity_mob_hellhound.neck(&game.mobs, 0, 1));
}
