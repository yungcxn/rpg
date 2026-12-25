//! tests: every sound of the flesh mobs that have a voice is heard in whole fights

const std = @import("std");
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Mobs = @import("../../../entity/Mobs.zig");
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
        if (led_by(kind)) |lead| {
            game.vitals.health = whole;
            lead(&game, now, life);
            hears(&game, heard);
            continue;
        }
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
        hears(&game, heard);
    }
}

fn hears(game: *Game, heard: *Heard) void {
    for (game.sounds.slice()) |entry| heard.insert(entry.sound);
    game.step(.empty);
    for (game.sounds.slice()) |entry| heard.insert(entry.sound);
    for (game.sounds.held) |want| {
        if (std.enums.fromInt(recipe.Id, want.head)) |sound| heard.insert(sound);
    }
}

const Lead = *const fn (*Game, u32, u32) void;

// whose shield only cracks by how the player leads him
fn led_by(kind: entity_mob.Kind) ?Lead {
    return switch (kind) {
        .butcher => leads_butcher,
        .berserker => leads_berserker,
        .sackman => leads_sackman,
        .lumberjack => leads_lumberjack,
        .ogre, .cobra, .suit, .demon, .headless, .imp, .hellhound, .gunslinger => null,
        .wolves, .vultures, .beekeeper, .hag, .skeleton, .cursed, .mecha, .cowboy => null,
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => null,
    };
}

fn off_him(game: *Game, off: [2]i32) @Vector(2, i32) {
    return game.mobs.feet(0) + fixed.from_px(off);
}

fn blow(game: *Game) void {
    fight_hit.mob_blow(game.make_scene(), 0, 1, game.player.feet_middle(), 0);
}

// a crack each second stretch, so every stage of him is met near and far
fn opens(game: *const Game, now: u32, life: u32) bool {
    const cracks: u32 = game.mobs.shield[0].cracks;
    return cracks < 3 and cracks * 2 < now / stretch + life % 4;
}

// at the end of a life he is undone and falls
fn ends_him(game: *Game, now: u32) bool {
    if (now < life_ticks - 400) return false;
    if (game.mobs.alive(0)) {
        game.mobs.shield[0].heat();
        blow(game);
    }
    return true;
}

fn wall(game: *Game, off: [2]i32, stands: bool) void {
    const at = fixed.px(off_him(game, off));
    const tile = Mobs.tile_index(.{
        @divFloor(at[0], Mobs.tile_px), @divFloor(at[1], Mobs.tile_px),
    });
    if (stands) game.solid.set(tile) else game.solid = .empty;
}

// far off for the hook, near for the horns; the belly cut on some of his rears
fn leads_butcher(game: *Game, now: u32, life: u32) void {
    if (ends_him(game, now)) return;
    const butcher = entity_mob.kind_file(.butcher);
    const phase = butcher.phase_of(&game.mobs, 0);
    const off: [2]i32 = if (now / stretch % 2 == life % 2) .{ 90, 0 } else .{ 24, 0 };
    if (phase == .stalks) test_util.feet_at(game, off_him(game, off));
    wall(game, .{ 40, 0 }, life % 4 == 3 and phase == .throws);
    const cuts = opens(game, now, life);
    if (cuts and butcher.gapes(&game.mobs, 0) and game.mobs.timer[0] == 12) blow(game);
}

// behind him as the axe is on its way down, on some of his blows
fn leads_berserker(game: *Game, now: u32, life: u32) void {
    const mobs = &game.mobs;
    if (now > stretch * (life % 4 + 1) and ends_him(game, now)) return;
    const his_turn = now / stretch > mobs.own.of(0).count;
    const behind = his_turn and mobs.state[0] == .windup and mobs.timer[0] < 8;
    const runs_off = life % 4 == 3 and mobs.own.of(0).count == 3;
    const way = fixed.scale(mobs.aim[0], fixed.sub(-24));
    const before = off_him(game, .{ if (runs_off) 100 else 30, 0 });
    test_util.feet_at(game, if (behind) mobs.feet(0) + way else before);
    if (now % 90 == 0 and life % 2 == 0 and !mobs.shield[0].hot()) blow(game);
}

// far off he runs, near he spins; a wall takes his blade on some of them
fn leads_sackman(game: *Game, now: u32, life: u32) void {
    if (ends_him(game, now)) return;
    const sackman = entity_mob.kind_file(.sackman);
    const mobs = &game.mobs;
    // too far to spin, too near to run: he walks
    const walks = life % 4 == 3;
    const out: i32 = if (walks) 66 else 110;
    const off: [2]i32 = if (now / stretch % 2 == life % 2) .{ out, 0 } else .{ 40, 0 };
    if (sackman.phase_of(mobs, 0) != .runs) test_util.feet_at(game, off_him(game, off));
    const spins = sackman.phase_of(mobs, 0) == .spins and mobs.timer[0] < 30;
    const cracks = opens(game, if (walks) now -| stretch else now, life + 1);
    wall(game, .{ 22, 0 }, spins and (cracks or mobs.shield[0].hot()));
}

// he is led at his trees, struck while one holds him, then at what is left of them
fn leads_lumberjack(game: *Game, now: u32, life: u32) void {
    if (ends_him(game, now)) return;
    const lumberjack = entity_mob.kind_file(.lumberjack);
    const mobs = &game.mobs;
    const phase = lumberjack.phase_of(mobs, 0);
    const strikes = if (life % 5 == 4) now > 5 * stretch else now / stretch % 4 >= life % 3;
    const open = life % 4 == 3;
    if (open) {
        const runs = phase == .runs and mobs.timer[0] < 62;
        const ahead: i32 = if (mobs.aim[0][0] < 0) -26 else 26;
        wall(game, .{ ahead, 0 }, runs);
    }
    if (strikes and (phase == .stuck or phase == .lies) and mobs.timer[0] == 30) blow(game);
    if (phase != .stalks or mobs.state[0] == .windup) return;
    const off = off_him(game, .{ if (now / stretch % 2 == 0) 100 else -100, 0 });
    const k = for (game.grove.state[0..game.grove.n], 0..) |state, tree| {
        if (state == .stands) break tree;
    } else now / 200 % @max(game.grove.n, 1);
    const at = if (open or game.grove.n == 0) off else game.grove.feet(k);
    test_util.feet_at(game, at);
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
    for ([_]entity_mob.Kind{
        .ogre, .cobra, .suit, .demon, .butcher, .berserker, .sackman, .lumberjack,
    }) |kind| {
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

// ticks until `kind`, led as in his first life, is in `phase`; what is held on the tick before
fn held_until(game: *Game, kind: entity_mob.Kind, phase: u8) !Held.Want {
    test_util.arena(game, game_overworld.built.mob_homes[0..1], &.{kind});
    game.solid = .empty;
    const whole = game.vitals.health;
    for (0..life_ticks) |tick| {
        const before = game.sounds.held[mob_voice_at];
        game.vitals.health = whole;
        led_by(kind).?(game, @intCast(tick), 1);
        game.step(.empty);
        if (game.mobs.own.of(0).phase == phase) return before;
    }
    return error.NeverCame;
}

const mob_voice_at = Held.max - 2;

test "what holds the blade ends the scream, a cut the horn's long note, a tree the snarl" {
    const Case = struct { kind: entity_mob.Kind, sound: recipe.Id, phase: u8 };
    const sackman = entity_mob.kind_file(.sackman);
    const butcher = entity_mob.kind_file(.butcher);
    const lumberjack = entity_mob.kind_file(.lumberjack);
    for ([_]Case{
        .{
            .kind = .sackman,
            .sound = .sackman_spin_1,
            .phase = @backingInt(sackman.Phase.stuck),
        },
        .{
            .kind = .butcher,
            .sound = .butcher_gapes_1,
            .phase = @backingInt(butcher.Phase.reels),
        },
        .{
            .kind = .lumberjack,
            .sound = .lumberjack_runs_1,
            .phase = @backingInt(lumberjack.Phase.stuck),
        },
    }) |case| {
        var game = Game.init_plain();
        const before = try held_until(&game, case.kind, case.phase);
        try t.expectEqual(@backingInt(case.sound), before.head);
        try t.expectEqual(Held.none, game.sounds.held[mob_voice_at].head);
    }
}
