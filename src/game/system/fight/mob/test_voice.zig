//! tests: every sound of the flesh mobs that have a voice is heard in whole fights

const std = @import("std");
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const signal = @import("engine:audio/made/signal.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const input_control = @import("../../../input/control.zig");
const fight_mob_cursed = @import("cursed.zig");
const fight_mob_headless = @import("headless.zig");
const fight_mob_gunslinger = @import("gunslinger.zig");
const fight_mob_hellhound = @import("hellhound.zig");
const fight_mob_imp = @import("imp.zig");
const fight_mob_cowboy = @import("cowboy.zig");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Loose = @import("../../../entity/Loose.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_hit = @import("../hit.zig");
const statue = @import("../statue.zig");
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

// how far from the first the others of a pack live
const pack_apart = [_][2]i32{ .{ 0, 0 }, .{ 34, 0 }, .{ 16, 26 } };

// alone, or the three of a pack; no wall anywhere
fn places(game: *Game, kind: entity_mob.Kind) void {
    const home = game_overworld.built.mob_homes[0];
    var homes: [pack_apart.len][2]i32 = undefined;
    for (&homes, pack_apart) |*one, off| one.* = .{ home[0] + off[0], home[1] + off[1] };
    const packed_in = kind == .imp or kind == .vultures or kind == .wolves;
    const n: usize = if (packed_in) homes.len else 1;
    const kinds: [pack_apart.len]entity_mob.Kind = @splat(kind);
    test_util.arena(game, homes[0..n], kinds[0..n]);
    game.solid = .empty;
    if (kind == .gargoyle) test_util.arena(game, &.{his_set()}, &.{kind});
}

// his statues stand in the land: he lives where they are
fn his_set() [2]i32 {
    const built = &game_overworld.built;
    return for (built.mob_homes, built.mob_kinds) |home, kind| {
        if (kind == .gargoyle) break home;
    } else unreachable;
}

// one fight from first sight to his end and after; `life` changes how the player fights
fn fight(kind: entity_mob.Kind, life: u32, heard: *Heard) void {
    var game = Game.init_plain();
    // what is rolled goes by the tick: from the same one, half the lives are one fight
    game.tick = life * 1009;
    places(&game, kind);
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
        for ([_]u16{ want.head, want.loop }) |id| {
            if (std.enums.fromInt(recipe.Id, id)) |sound| heard.insert(sound);
        }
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
        .gunslinger => leads_gunslinger,
        .hellhound => leads_hellhound,
        .imp => leads_imps,
        .vultures => leads_vultures,
        .wolves => leads_wolves,
        .beekeeper => leads_beekeeper,
        .cowboy => leads_cowboy,
        .mecha => leads_mecha,
        .ogre, .cobra, .suit, .demon => null,
        .gargoyle => leads_gargoyle,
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

// his slugs met by a blade, or between two walls; the open coat cut on some lives
fn leads_gunslinger(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const gunslinger = entity_mob.kind_file(.gunslinger);
    const mobs = &game.mobs;
    const things = &game.loose;
    const slug = for (things.kind[0..things.n], 0..) |kind, k| {
        if (kind == .slug and things.age[k] >= 8) break k;
    } else null;
    const kinds = things.kind[0..things.n];
    const one_is_back = std.mem.findScalar(Loose.Kind, kinds, .slug_sent) != null;
    const walled = life % 4 == 3;
    game.solid = .empty;
    if (walled) if (slug) |k| {
        const at = fixed.px(things.at[k]);
        const x = @divFloor(at[0], Mobs.tile_px);
        const y = @divFloor(at[1], Mobs.tile_px);
        for ([_]i32{ -1, 1 }) |side| {
            game.solid.set(Mobs.tile_index(.{ x + side, y }));
        }
    };
    test_util.feet_at(game, off_him(game, .{ 110, if (walled and slug != null) 90 else 0 }));
    // the first of a pair, then the second: what he has left is another each time
    const meets = life % 4 == 1 or (life % 4 == 2 and gunslinger.lit(mobs, 0) % 2 == 0);
    if (meets and !one_is_back) if (slug) |k| {
        const blade = fixed.box_about(things.at[k], .{ 24, 60 });
        fight_mob_gunslinger.cut_back(game.make_scene(), blade);
    };
    if (now % 170 == 169 and !mobs.shield[0].hot()) strikes_hard_things(game);
    if (gunslinger.does(mobs, 0, .loads) and mobs.timer[0] == 3 and opens(game, now, life))
        blow(game);
    return none;
}

// near him he leaps, far off he shoots; the neck cut on its turn, his heads on some lives
fn leads_hellhound(game: *Game, now: u32, life: u32) input_control.Actions {
    if (ends_him(game, now)) return none;
    const hellhound = entity_mob.kind_file(.hellhound);
    const mobs = &game.mobs;
    const things = &game.loose;
    const near_him = life % 5 == 4 or now / 240 % 2 == life % 2;
    // too far for a shot he only comes on
    const away: i32 = if (now % 240 < 50) 170 else 120;
    test_util.feet_at(game, off_him(game, .{ if (near_him) 26 else away, 0 }));
    const head = for (things.kind[0..things.n], 0..) |kind, k| {
        if (kind == .snout_hops or kind == .snout_rests) break k;
    } else null;
    if (head) |k| {
        const blade = fixed.box_about(things.at[k], .{ 40, 40 });
        if (life % 4 == 3) fight_mob_hellhound.cut(game.make_scene(), blade);
        // it is let come near, then stepped away from
        if (life % 4 == 1) test_util.feet_at(game, things.at[k] + fixed.from_px(.{ 12, 0 }));
    }
    const glows = hellhound.glowing(mobs, 0) > 0;
    if (now % 170 == 169 and !glows and !mobs.shield[0].hot()) strikes_hard_things(game);
    if (!glows or now % 40 != 0 or !opens(game, now, life)) return none;
    test_util.feet_at(game, mobs.feet(0) + fixed.scale(mobs.face[0], fixed.sub(24)));
    blow(game);
    return none;
}

// the fire met on its way, the holder struck, on some lives the one with empty hands
fn leads_imps(game: *Game, now: u32, life: u32) input_control.Actions {
    const imp = entity_mob.kind_file(.imp);
    const mobs = &game.mobs;
    const things = &game.loose;
    const from = game.player.feet_middle();
    const late = now >= life_ticks - 400;
    if (now % 700 == 0) test_util.feet_at(game, off_him(game, .{ 60, 20 }));
    const cracks = opens(game, now, life);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i)) continue;
        if (late) mobs.shield[i].heat();
        const holds = imp.does(mobs, i, .holds) and mobs.timer[i] == 6;
        // each of the three has his turn to be struck
        if (holds and (late or (cracks and (now / 60 + life) % mobs.n == i)))
            fight_hit.mob_blow(game.make_scene(), i, 1, from, 0);
        const empty = life % 3 == 0 and now % (210 + life) == 60 + 40 * i;
        if (empty and !imp.holds_fire(mobs, i))
            _ = fight_hit.hit_mob(game.make_scene(), i, .light, 1, 0, from, null);
    }
    if (life % 4 == 1 and !late) for (0..things.n) |k| {
        if (things.kind[k] != .hurled or things.age[k] < 8) continue;
        const box = fixed.box_about(things.at[k], .{ 90, 90 });
        fight_mob_imp.cut_back(game.make_scene(), box);
        break;
    };
    return none;
}

// dead still to them, or on his feet; whoever is on the ground struck on some lives
fn leads_vultures(game: *Game, now: u32, life: u32) input_control.Actions {
    const vultures = entity_mob.kind_file(.vultures);
    const mobs = &game.mobs;
    const late = now >= life_ticks - 900;
    const lies = now / stretch % 2 == life % 2 or late;
    if (now % stretch == 0) {
        test_util.feet_at(game, off_him(game, .{ 20, 20 }));
        // whole again on some lives: they pull up over him more often
        if (life % 4 != 3) for (mobs.shield[0..mobs.n]) |*shield| {
            shield.* = .{};
        };
    }
    const way: input_control.Action = if (now / 20 % 2 == 0) .right else .left;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or vultures.stoops(mobs, i)) continue;
        const goes_on = mobs.state[i] == .own or mobs.state[i] == .windup;
        // its walk and its peck are let come first
        if (now % 30 != 29 or (goes_on and now < life_ticks - 300)) continue;
        if (life % 2 == 1 or late)
            fight_hit.mob_blow(game.make_scene(), i, 1, game.player.feet_middle(), 0);
    }
    return if (lies) none else .initMany(&.{way});
}

// before him, one of his own behind: who leaps on some of them flies into him
fn leads_wolves(game: *Game, now: u32, life: u32) input_control.Actions {
    const wolves = entity_mob.kind_file(.wolves);
    const mobs = &game.mobs;
    const from = game.player.feet_middle();
    const late = now >= life_ticks - 700;
    if (late and mobs.alive(0)) {
        mobs.shield[0].heat();
        if (now >= life_ticks - 400) blow(game);
        return none;
    }
    if (!mobs.alive(0)) {
        // the young one on some lives, on others the old one gets away
        const i = 1 + life % 2;
        const runs = mobs.alive(i) and wolves.does(mobs, i, .flees);
        if (runs and mobs.timer[i] == wolves.flee_ticks - 20)
            fight_hit.mob_blow(game.make_scene(), i, 1, from, 0);
        return none;
    }
    // the last stretches of a life are hot, he leaps himself
    const near_him = life % 4 == 0 and now / stretch % 3 == 1;
    const steps = if (near_him) now % 100 == 0 else now == 0;
    // another side of him a life: another of them gets behind first
    const sides = [_][2]i32{ .{ 70, 0 }, .{ -70, 0 }, .{ 50, 50 }, .{ -50, 50 } };
    const side = sides[life / 2 % sides.len];
    if (steps) test_util.feet_at(game, off_him(game, if (near_him) .{ 24, 0 } else side));
    // they get round him by themselves: he only turns to the scarred one
    game.player.dir = if (mobs.feet(0)[0] < from[0]) .left else .right;
    for (1..mobs.n) |i| {
        const flies = mobs.state[i] == .lunge and wolves.leaps(mobs, i);
        if (flies and mobs.timer[i] == wolves.leap.active - 3 and life % 4 != 0)
            mobs.pos[0] = mobs.pos[i] + fixed.scale(mobs.aim[i], fixed.sub(6));
    }
    const struck = now / 170 % mobs.n;
    if (now % 170 == 169 and mobs.state[struck] != .lunge and !mobs.shield[struck].hot())
        fight_hit.mob_blow(game.make_scene(), struck, 1, from, 0);
    return none;
}

// led out by the swarm on some, stung on others, or gone from its sight
fn leads_beekeeper(game: *Game, now: u32, life: u32) input_control.Actions {
    const beekeeper = entity_mob.kind_file(.beekeeper);
    const mobs = &game.mobs;
    const bare = beekeeper.bare(mobs, 0);
    const late = now >= life_ticks - 400;
    if (late and bare) _ = ends_him(game, now);
    if (!mobs.alive(0)) return none;
    if (!bare) {
        test_util.feet_at(game, off_him(game, .{ 60, 0 }));
        if (late or life % 2 == 1 and now % 150 == 40) strikes_hard_things(game);
        return none;
    }
    const cracks = opens(game, now, life);
    if (cracks) {
        const things = &game.loose;
        const swarm = std.mem.findScalar(Loose.Kind, things.kind[0..things.n], .swarm) orelse
            return none;
        const out = things.at[swarm] + fixed.from_px(.{ 50, 0 });
        test_util.feet_at(game, out);
    } else if (life % 3 == 0) test_util.feet_at(game, off_him(game, .{ -150, 60 }));
    if (now % 90 == 89 and !mobs.shield[0].hot()) blow(game);
    return none;
}

// ridden down or passed, the loop let come or left; his rope cut, his bike sent home at the end
fn leads_cowboy(game: *Game, now: u32, life: u32) input_control.Actions {
    const cowboy = entity_mob.kind_file(.cowboy);
    const mobs = &game.mobs;
    if (!mobs.alive(0)) return none;
    const late = now >= life_ticks - 1500;
    const phase = cowboy.phase_of(mobs, 0);
    const from = game.player.feet_middle();
    const turn = now / stretch % 2 == life % 2;
    if (now % 400 == 0 and phase == .rides) test_util.feet_at(game, off_him(game, .{ 100, 10 }));
    if (now % 230 == 229 and phase == .rides) strikes_hard_things(game);
    switch (phase) {
        .flies => if (turn and life % 3 == 1 and mobs.timer[0] == 2)
            test_util.feet_at(game, from + fixed.from_px(.{ 0, 60 })),
        .slack => if (life % 4 == 3 and turn) return .initMany(&.{.attack}),
        .taut => {
            const part = mobs.timer[0] == 12;
            const tangled = cowboy.tangled(mobs, 0);
            if (tangled or part and (late or opens(game, now, life)))
                fight_mob_cowboy.cut_back(game.make_scene(), fixed.box_about(from, .{ 90, 90 }));
        },
        .crawls => if (late) {
            const things = &game.loose;
            const waits = std.mem.findScalar(Loose.Kind, things.kind[0..things.n], .bike_waits);
            const k = waits orelse return none;
            if (things.age[k] < 10) return none;
            const box = fixed.box_about(things.at[k], .{ 60, 60 });
            fight_mob_cowboy.cut_back(game.make_scene(), box);
        },
        .rides, .revs, .rams, .swings, .reels, .skids, .thrown, .calls, .met => {},
    }
    return none;
}

// his cuts met or not, on some lives none of them; out of reach for the dash
fn leads_mecha(game: *Game, now: u32, life: u32) input_control.Actions {
    const mecha = entity_mob.kind_file(.mecha);
    const mobs = &game.mobs;
    if (!mobs.alive(0)) return none;
    const phase = mecha.phase_of(mobs, 0);
    if (now >= life_ticks - 400) {
        mobs.shield[0].heat();
        const back = mobs.feet(0) - fixed.scale(mobs.face[0], fixed.sub(24));
        if (phase == .vents and mecha.since(mobs, 0) > 20)
            fight_hit.mob_blow(game.make_scene(), 0, 1, back, 0);
        return none;
    }
    const cutting = phase == .falls and mobs.state[0] == .lunge and mobs.timer[0] == 4;
    const meets = life % 4 != 0 and (now / 7 + life) % 5 != 0;
    if (cutting and meets) mecha.met_parry(mobs, 0, .{ 0, 0 });
    const away = now / 200 % 2 == life % 2;
    const slips = phase == .falls and life % 2 == 0;
    if (mobs.state[0] != .lunge)
        test_util.feet_at(game, off_him(game, .{ if (away or slips) 80 else 26, 0 }));
    if (now % 130 == 129) strikes_hard_things(game);
    if (life % 3 == 0 and now > 2 * stretch) mobs.hp[0] = @min(mobs.hp[0], mecha.row.hp / 2);
    return none;
}

// before his set by turns: he comes by himself, or a blow finds him or an empty one
fn leads_gargoyle(game: *Game, now: u32, life: u32) input_control.Actions {
    const gargoyle = entity_mob.kind_file(.gargoyle);
    const mobs = &game.mobs;
    if (!mobs.alive(0)) return none;
    const sits = gargoyle.in_stone(mobs, 0);
    const away = now / 200 % 2 == life % 2;
    test_util.feet_at(game, off_him(game, if (away) .{ 90, 40 } else .{ 24, 0 }));
    if (now % 170 == 169 and sits and life % 2 == 0)
        _ = statue.struck(game.make_scene(), gargoyle.statue_of(mobs, 0));
    if (now % 600 == 599 and (life % 3 != 0 or now > 2 * stretch)) for (statue.statues) |k| {
        const his = sits and gargoyle.statue_of(mobs, 0) == k;
        if (his or game.progress.gone.isSet(k) or statue.owner_of(mobs, k) == null) continue;
        _ = statue.struck(game.make_scene(), k);
        break;
    };
    // he may try to be stone as often as he likes, then it is over
    if (now >= life_ticks - 60 and !sits) blow(game);
    return none;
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
        .cowboy, .gargoyle => {},
        .grazer, .crab, .collie, .banger, .tripod, .kite, .pigeonhole => {},
    }
}

// no cue forgotten, none on a tick that never comes
fn all_heard(kinds: []const entity_mob.Kind) !void {
    var missing: usize = 0;
    for (kinds) |kind| {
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

test "each of their sounds is heard: ogre, cobra, suit, demon" {
    try all_heard(&.{ .ogre, .cobra, .suit, .demon });
}

test "each of their sounds is heard: butcher, berserker, sackman, lumberjack" {
    try all_heard(&.{ .butcher, .berserker, .sackman, .lumberjack });
}

test "each of their sounds is heard: skeleton, hag, cursed, headless" {
    try all_heard(&.{ .skeleton, .hag, .cursed, .headless });
}

test "each of their sounds is heard: gunslinger, hellhound, imp, vultures" {
    try all_heard(&.{ .gunslinger, .hellhound, .imp, .vultures });
}

test "each of their sounds is heard: wolves, beekeeper" {
    try all_heard(&.{ .wolves, .beekeeper });
}

test "each of their sounds is heard: cowboy, mecha, gargoyle" {
    try all_heard(&.{ .cowboy, .mecha, .gargoyle });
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

test "what tells their blows is all but over a roll before the blow" {
    const Case = struct { sounds: []const recipe.Id, windup: u16 };
    const hellhound = entity_mob.kind_file(.hellhound);
    const wolves = entity_mob.kind_file(.wolves);
    const cowboy = entity_mob.kind_file(.cowboy);
    const gargoyle = entity_mob.kind_file(.gargoyle);
    for ([_]Case{
        .{ .sounds = &.{
            .gunslinger_winds_1, .gunslinger_winds_2,   .gunslinger_winds_4,
            .gunslinger_winds_6, .gunslinger_winds_6_b,
        }, .windup = entity_mob.kind_file(.gunslinger).pair.windup },
        .{
            .sounds = &.{ .hellhound_gapes, .hellhound_gapes_b },
            .windup = hellhound.shoot.windup,
        },
        .{ .sounds = &.{
            .hellhound_coils,      .hellhound_coils_b,
            .hellhound_coils_ajar, .hellhound_coils_ajar_b,
        }, .windup = hellhound.leap.windup },
        .{
            .sounds = &.{ .imp_winds_1, .imp_winds_2, .imp_winds_3, .imp_winds_3_b },
            .windup = entity_mob.kind_file(.imp).throw.windup,
        },
        .{
            .sounds = &.{ .vultures_folds_1, .vultures_folds_2, .vultures_folds_3 },
            .windup = entity_mob.kind_file(.vultures).stoop.windup,
        },
        .{
            .sounds = &.{ .wolves_calls_1, .wolves_calls_1_b, .wolves_calls_2, .wolves_calls_3 },
            .windup = wolves.call_ticks + wolves.leap.windup,
        },
        .{ .sounds = &.{
            .gargoyle_raises_1, .gargoyle_raises_1_b,
        }, .windup = gargoyle.row.attacks[0].windup },
        .{ .sounds = &.{
            .gargoyle_raises_2, .gargoyle_raises_2_b,
        }, .windup = gargoyle.row.attacks[1].windup },
        .{ .sounds = &.{
            .gargoyle_raises_3, .gargoyle_raises_3_b,
        }, .windup = gargoyle.row.attacks[2].windup },
        .{ .sounds = &.{.cowboy_flogs_1}, .windup = cowboy.ram.windup },
        .{ .sounds = &.{.cowboy_flogs_2}, .windup = cowboy.ram.windup - cowboy.told_less },
        .{ .sounds = &.{.cowboy_flogs_3}, .windup = cowboy.ram.windup - 2 * cowboy.told_less },
    }) |case| for (case.sounds) |sound| {
        const samples = audio_sfx.bank.decoded(sound);
        const until = @as(f32, @floatFromInt(case.windup)) - roll_ticks;
        const over = @min(samples.len, signal.samples_in(until / 60));
        const late = power(samples[over..]) / power(samples);
        errdefer std.debug.print("{t}: {d:.2} of it comes late\n", .{ sound, late });
        try t.expect(late < 0.2);
    };
}

fn power(samples: []const i16) f64 {
    var total: f64 = 0;
    for (samples) |sample| {
        const value: f64 = @floatFromInt(sample);
        total += value * value;
    }
    return total;
}

test "the imps end with one voice, the vultures one by one, the last with another" {
    var game = Game.init_plain();
    for ([_]bool{ false, true }) |one_drowned| {
        places(&game, .imp);
        // near enough that they are awake
        test_util.feet_at(&game, off_him(&game, .{ 170, 0 }));
        game.step(none);
        if (one_drowned) game.mobs.drown(0);
        for (0..pack_apart.len) |i| game.mobs.shield[i].heat();
        entity_mob.kind_file(.imp).takes(&game.mobs, 1, 0);
        game.sounds = .empty;
        fight_hit.mob_blow(game.make_scene(), 1, 200, game.player.feet_middle(), 0);
        var said: usize = @intFromBool(game.sounds.contains(.imp_death));
        for (0..30) |_| {
            game.step(none);
            said += @intFromBool(game.sounds.contains(.imp_death));
        }
        for (0..pack_apart.len) |i| try t.expect(!game.mobs.alive(i));
        try t.expectEqual(1, said);
    }

    places(&game, .vultures);
    for ([_]recipe.Id{ .vultures_dies, .vultures_dies_b, .vultures_death }, 0..) |sound, i| {
        game.sounds = .empty;
        game.mobs.shield[i].heat();
        test_util.still(&game, i);
        fight_hit.mob_blow(game.make_scene(), i, 200, game.player.feet_middle(), 0);
        try t.expect(game.sounds.contains(sound));
    }
}

test "the pack in the hellhound barks while he waits and is still before he strikes" {
    var game = Game.init_plain();
    places(&game, .hellhound);
    var barked = false;
    var told = false;
    for (0..life_ticks) |_| {
        test_util.feet_at(&game, off_him(&game, .{ 170, 0 }));
        if (barked) test_util.feet_at(&game, off_him(&game, .{ 40, 0 }));
        game.mobs.state[0] = if (game.mobs.state[0] == .patrol) .chase else game.mobs.state[0];
        game.step(none);
        const silent = game.sounds.held[mob_voice_at].head == Held.none;
        if (game.mobs.state[0] == .chase) barked = barked or !silent;
        if (game.mobs.state[0] != .windup) continue;
        told = true;
        try t.expect(silent);
    }
    try t.expect(barked and told);
}
