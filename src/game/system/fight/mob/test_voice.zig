//! tests: every sound of the ogre, the cobra, the suit and the demon is heard in whole fights

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const Heard = std.EnumSet(recipe.Id);

const far = [2]i32{ 100, 0 };
const near = [2]i32{ 24, 0 };
const life_ticks = 3200;
// ticks a stretch of a fight goes on near or far
const stretch = 500;
const lives = 14;

// one fight from first sight to his end and after; `life` changes how the player fights
fn fight(kind: entity_mob.Kind, life: u32, heard: *Heard) void {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{kind});
    game.solid = .empty;
    const mobs = &game.mobs;
    const whole = game.vitals.health;
    const steps_back = life % 2 == 1;
    const cut_every: u32 = if (life % 3 == 0) 9 else 70;
    var spot = mobs.feet(0);
    var stood = mobs.pos[0];
    for (0..life_ticks) |tick| {
        const now: u32 = @intCast(tick);
        const state = mobs.state[0];
        const away = now / stretch % 2 == life % 2 or (steps_back and state == .lunge);
        if (now % stretch == 0) {
            spot = mobs.feet(0) + fixed.from_px(near);
            stood = mobs.pos[0];
        }
        // led round, his blows fall on one spot of ground
        if (kind == .ogre and !away and state == .recover) mobs.pos[0] = stood;
        test_util.feet_at(&game, if (away) mobs.feet(0) + fixed.from_px(far) else spot);
        game.vitals.health = whole;
        way_of_its_own(&game, now);
        const ends = now > life_ticks - 400;
        const holds = mobs.shield[0].hot() and !ends;
        const led = kind == .ogre and !away and !ends;
        if (now > 200 and now % cut_every == 0 and !holds and !led)
            fight_hit.mob_blow(game.make_scene(), 0, 1, game.player.feet_middle(), 0);
        if (ends) mobs.shield[0].heat();
        for (game.sounds.slice()) |entry| heard.insert(entry.sound);
        game.step(.empty);
        for (game.sounds.slice()) |entry| heard.insert(entry.sound);
    }
}

// what cracks the cobra and the demon needs the player's feet work: a pool under her, a fire
// that found only turf
fn way_of_its_own(game: *Game, now: u32) void {
    const mobs = &game.mobs;
    if (now % 700 != 699) return;
    switch (mobs.kind[0]) {
        .cobra => game.loose.add(.{ .kind = .pool, .at = mobs.feet(0), .by = 0 }),
        .demon => mobs.shield[0].crack(),
        .ogre, .suit, .berserker, .butcher, .sackman, .lumberjack => {},
        .headless, .imp, .hellhound, .gunslinger, .wolves, .vultures, .beekeeper, .hag => {},
        .skeleton => {},
        .cursed => {},
        .mecha => {},
        .cowboy => {},
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
    }
}

test "each of their sounds is heard: no cue forgotten, none on a tick that never comes" {
    var missing: usize = 0;
    for ([_]entity_mob.Kind{ .ogre, .cobra, .suit, .demon }) |kind| {
        var heard: Heard = .empty;
        for (0..lives) |life| fight(kind, @intCast(life), &heard);
        for (std.enums.values(recipe.Id)) |sound| {
            const name = @tagName(sound);
            if (!std.mem.startsWith(u8, name, @tagName(kind)) or heard.contains(sound)) continue;
            std.debug.print("never heard: {s}\n", .{name});
            missing += 1;
        }
    }
    try t.expectEqual(0, missing);
}
