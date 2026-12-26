//! tests: every sound of the flesh mobs that have a voice is heard in whole fights

const std = @import("std");
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const input_control = @import("../../../input/control.zig");
const fight_mob_cursed = @import("cursed.zig");
const fight_mob_headless = @import("headless.zig");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const Heard = std.EnumSet(recipe.Id);
const none: input_control.Actions = .empty;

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
            hears(&game, heard, lead(&game, now, life));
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
        hears(&game, heard, none);
    }
}

fn hears(game: *Game, heard: *Heard, held: input_control.Actions) void {
    for (game.sounds.slice()) |entry| heard.insert(entry.sound);
    game.step(held);
    for (game.sounds.slice()) |entry| heard.insert(entry.sound);
    for (game.sounds.held) |want| {
        if (std.enums.fromInt(recipe.Id, want.head)) |sound| heard.insert(sound);
    }
}

const Lead = *const fn (*Game, u32, u32) input_control.Actions;

// whose shield only cracks by how the player leads him
fn led_by(kind: entity_mob.Kind) ?Lead {
    return switch (kind) {
        .butcher => leads_butcher,
        .berserker => leads_berserker,
        .sackman => leads_sackman,
        .lumberjack => leads_lumberjack,
        .skeleton => leads_skeleton,
        .hag => leads_hag,
        .cursed => leads_cursed,
        .headless => leads_headless,
        .ogre, .cobra, .suit, .demon, .imp, .hellhound, .gunslinger => null,
        .wolves, .vultures, .beekeeper, .mecha, .cowboy => null,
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
fn leads_butcher(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const butcher = entity_mob.kind_file(.butcher);
    const phase = butcher.phase_of(&game.mobs, 0);
    const off: [2]i32 = if (now / stretch % 2 == life % 2) .{ 90, 0 } else .{ 24, 0 };
    if (phase == .stalks) test_util.feet_at(game, off_him(game, off));
    wall(game, .{ 40, 0 }, life % 4 == 3 and phase == .throws);
    const cuts = opens(game, now, life);
    if (cuts and butcher.gapes(&game.mobs, 0) and game.mobs.timer[0] == 12) blow(game);
    return none;
}

// behind him as the axe is on its way down, on some of his blows
fn leads_berserker(game: *Game, now: u32, life: u32) input_control.Actions {
    const mobs = &game.mobs;
    if (now > stretch * (life % 4 + 1) and ends_him(game, now)) return none;
    const his_turn = now / stretch > mobs.own.of(0).count;
    const behind = his_turn and mobs.state[0] == .windup and mobs.timer[0] < 8;
    const runs_off = life % 4 == 3 and mobs.own.of(0).count == 3;
    const way = fixed.scale(mobs.aim[0], fixed.sub(-24));
    const before = off_him(game, .{ if (runs_off) 100 else 30, 0 });
    test_util.feet_at(game, if (behind) mobs.feet(0) + way else before);
    if (now % 90 == 0 and life % 2 == 0 and !mobs.shield[0].hot()) blow(game);
    return none;
}

// far off he runs, near he spins; a wall takes his blade on some of them
fn leads_sackman(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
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
    return none;
}

// he is led at his trees, struck while one holds him, then at what is left of them
fn leads_lumberjack(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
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
    if (phase != .stalks or mobs.state[0] == .windup) return none;
    const off = off_him(game, .{ if (now / stretch % 2 == 0) 100 else -100, 0 });
    const k = for (game.grove.state[0..game.grove.n], 0..) |state, tree| {
        if (state == .stands) break tree;
    } else now / 200 % @max(game.grove.n, 1);
    const at = if (open or game.grove.n == 0) off else game.grove.feet(k);
    test_util.feet_at(game, at);
    return none;
}

// felled every so often; on some of his heaps a foot comes down on a bone
fn leads_skeleton(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const mobs = &game.mobs;
    const off: [2]i32 = if (now / 150 % 2 == life % 2) .{ 100, 0 } else .{ 24, 0 };
    test_util.feet_at(game, off_him(game, off));
    if (mobs.state[0] != .own) {
        if (now % 450 == 400) {
            fight_hit.mob_blow(game.make_scene(), 0, 200, game.player.feet_middle(), 0);
        } else if (now % 70 == 69 and !mobs.shield[0].hot()) blow(game);
        return none;
    }
    if (now % 40 == 0) strikes_hard_things(game);
    if (!opens(game, now, life)) return none;
    const things = &game.loose;
    // his sword arm first on some lives, last on the others
    const arm_first = life % 3 == 0;
    var under: ?usize = null;
    for (things.kind[0..things.n], things.look[0..things.n], 0..) |kind, look, k| {
        if (kind != .bone_creeps) continue;
        const arm = look == @backingInt(entity_mob.kind_file(.skeleton).Part.arm);
        if (under == null or arm == arm_first) under = k;
    }
    if (under) |k| test_util.feet_at(game, things.at[k]);
    return .initMany(&.{.right});
}

// a blade on what it does not go into
fn strikes_hard_things(game: *Game) void {
    const from = game.player.feet_middle();
    _ = fight_hit.hit_mob(game.make_scene(), 0, .light, 1, 0, from, null);
}

// his back to her till her claw is up; on some lives he turns too soon, too late or never
fn leads_hag(game: *Game, now: u32, life: u32) input_control.Actions {
    const hag = entity_mob.kind_file(.hag);
    const mobs = &game.mobs;
    const hot = mobs.shield[0].hot();
    const goes = mobs.state[0] == .windup or mobs.state[0] == .lunge;
    if (!goes) test_util.feet_at(game, off_him(game, .{ if (hot) 100 else 40, 0 }));
    const leaps = mobs.state[0] == .lunge and hot and life % 2 == 0;
    // out from under her
    if (mobs.state[0] == .lunge and hot and life % 4 == 1)
        test_util.feet_at(game, off_him(game, .{ 40, 90 }));
    const glances = !goes and now % 200 < 8;
    const turns = hag.claw_up(mobs, 0) and !hot and opens(game, now, life);
    const holds = hag.stone(mobs, 0) > 0 and now % 60 < 30;
    const late = now > life_ticks - 400;
    game.player.dir = if ((leaps or turns or holds or glances) and !late) .left else .right;
    if (hag.stone(mobs, 0) > 0 and now % 20 == 0) strikes_hard_things(game);
    _ = ends_him(game, now);
    return none;
}

// out of the way of his cuts, but for some of them, and struck while he hungers on some lives
fn leads_cursed(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const cursed = entity_mob.kind_file(.cursed);
    const mobs = &game.mobs;
    if (now == 0) cursed.comes_as(mobs, 0, life);
    const comes = mobs.lunging(0) or (mobs.state[0] == .windup and mobs.timer[0] <= 2);
    const stays = life % 4 == 3 and now / stretch % 2 == 0;
    const walks = now < 60;
    const away = walks or (comes and !stays);
    test_util.feet_at(game, off_him(game, .{ if (away) 100 else 34, 0 }));
    const struck = life % 4 == 2 and now % 160 == 0 and !mobs.shield[0].hot();
    if (struck and cursed.phase_of(mobs, 0) == .stalks) blow(game);
    return none;
}

// a run he hears, then silence: beside it on some, still there on others; his head cut back
fn leads_headless(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const mobs = &game.mobs;
    const beat = now % 250;
    // hot he feels him anywhere near: only far off he listens again
    const lost = mobs.shield[0].hot() and life % 4 == 1;
    const heard_at: i32 = if (now / 250 % 2 == life % 2) 110 else 12;
    const out = if (lost) 195 else heard_at;
    const leaves = opens(game, now, life);
    if (beat == 0) test_util.feet_at(game, off_him(game, .{ out, 0 }));
    if (beat == 14 and leaves) test_util.feet_at(game, off_him(game, .{ -out, 60 }));
    // it tells him where one is
    if (life % 2 == 0 and now % 230 == 200 and !mobs.shield[0].hot()) blow(game);
    if (life % 4 == 3) {
        const things = &game.loose;
        for (0..things.n) |k| {
            const at = things.at[k];
            if (things.kind[k] != .head or things.age[k] < 4) continue;
            fight_mob_headless.cut_back(game.make_scene(), fixed.box_about(at, .{ 40, 40 }));
            break;
        }
    }
    return if (beat < 12) .initMany(&.{ .right, .run }) else none;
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
        .ogre,       .cobra,    .suit, .demon,  .butcher,  .berserker, .sackman,
        .lumberjack, .skeleton, .hag,  .cursed, .headless,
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
        game.step(led_by(kind).?(game, @intCast(tick), 1));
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

test "her claw is cut in the middle by a look" {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.hag});
    game.solid = .empty;
    const hag = entity_mob.kind_file(.hag);
    for (0..life_ticks) |_| {
        test_util.feet_at(&game, off_him(&game, .{ 40, 0 }));
        game.player.dir = .right;
        game.step(.empty);
        if (hag.claw_up(&game.mobs, 0)) break;
    } else return error.NeverCame;
    try t.expectEqual(@backingInt(recipe.Id.hag_raise_1), game.sounds.held[mob_voice_at].head);
    game.player.dir = .left;
    game.step(.empty);
    try t.expectEqual(Held.none, game.sounds.held[mob_voice_at].head);
}

// ticks from the end of what tells a blow to the blow
const roll_ticks: f32 = 16;

test "each draught of the cursed is over as long before its cut as a roll needs" {
    const cursed = entity_mob.kind_file(.cursed);
    for (0..cursed.levels) |level| for (0..cursed.thirst) |hunger| {
        const cut = cursed.row.attacks[level * cursed.thirst + hunger];
        const windup: f32 = @floatFromInt(cut.windup);
        const quick: f32 = @floatFromInt(4 + hunger);
        const blow_at = windup * 4 / quick / 60;
        const steel_rings = 0.06;
        const sound = fight_mob_cursed.winds[hunger][level];
        const over = recipe.sounds.get(sound).made.seconds - steel_rings;
        try t.expectApproxEqAbs(blow_at - roll_ticks / 60, over, 0.01);
    };
}
