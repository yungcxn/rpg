//! the pirate's flag in the run: its chain by level, the run, the call, the crew and its foes

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Flag = @import("Flag.zig");
const Crew = @import("Flag/Crew.zig");
const Skull = @import("Flag/Skull.zig");
const recipe = @import("recipe");
const fight_form_pirate_flag = @import("../../fight/form/pirate/flag.zig");
const health = @import("../../player/health.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const attack = test_util.press(.attack);
const heavy = test_util.press(.heavy);

fn pirate(level: u2) Game {
    var game = Game.init();
    _ = test_util.mob_target(&game, 30);
    game.player.form = .pirate;
    game.skilltree.set_blade_level(.flag, level);
    game.player.hats.levels.set(.tricorn, level);
    game.player.gain = level - 1;
    game.vitals.stamina = (health.Vitals{}).stamina;
    game.mobs.hp[0] = 4000;
    return game;
}

test "each level's chain, pressed on and on: two, three, four blows and over again" {
    const chains = [3][]const combat.Move{
        &.{ .light1, .light4, .light1 },
        &.{ .light1, .light2, .light4, .light1 },
        &.{ .light1, .light2, .light3, .light4, .light1 },
    };
    for (chains, 1..) |want, level| {
        var game = pirate(@intCast(level));
        var at: usize = 0;
        for (0..240) |tick| {
            game.vitals.stamina = (health.Vitals{}).stamina;
            game.step(if (tick % 6 < 2) attack else .empty);
            const started = game.player.events.started orelse continue;
            if (at < want.len) try t.expectEqual(want[at], started);
            at += 1;
        }
        try t.expect(at >= want.len);
    }
}

test "a blow that lands leaves a step of white, no more than the level holds" {
    for (1..4) |level| {
        var game = pirate(@intCast(level));
        const state = &game.runs.flag;
        const stood = game.player.pos;
        const beside = game.mobs.pos[0];
        game.step(attack);
        for (0..20) |_| game.step(.empty);
        try t.expectEqual(1, state.white);
        for (0..600) |tick| {
            game.player.pos = stood;
            game.vitals.stamina = (health.Vitals{}).stamina;
            game.mobs.pos[0] = beside;
            game.step(if (tick % 6 < 2) attack else .empty);
        }
        try t.expectEqual(Flag.white_full[level - 1], state.white);
        try t.expectApproxEqAbs(1, state.shown, 0.01);
    }
}

test "tapped with white: the skull bites, one man climbs out, fights and goes; without: nobody" {
    var game = pirate(1);
    const state = &game.runs.flag;
    state.white = 1;
    state.awake = true;
    var bit = false;
    var fought = false;
    const hp = game.mobs.hp[0];
    game.step(heavy);
    for (0..400) |_| {
        game.step(.empty);
        bit = bit or state.skull.phase == .bites;
        fought = fought or state.crew.men[0].deed == .cut;
    }
    try t.expect(bit and fought and game.mobs.hp[0] < hp);
    try t.expectEqual(0, state.white);
    try t.expect(!state.crew.any() and !state.skull.out());

    game.step(heavy);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(!state.crew.any());
    }
}

test "held: a man a stage while there is white, let go too soon it is the tap" {
    for (1..4) |level| {
        var game = pirate(@intCast(level));
        const state = &game.runs.flag;
        state.awake = true;
        state.white = @intCast(level);
        for (0..130) |_| game.step(heavy);
        try t.expectEqual(fight_form_pirate_flag.raises, game.player.move);
        try t.expectEqual(level, state.raised);
        var most: usize = 0;
        for (0..500) |_| {
            game.step(.empty);
            var men: usize = 0;
            for (&state.crew.men) |*man| men += @intFromBool(man.stands());
            most = @max(most, men);
        }
        try t.expectEqual(level, most);
        try t.expectEqual(0, state.white);
        try t.expect(!state.crew.any());
    }
    var game = pirate(3);
    game.runs.flag.white = 3;
    game.runs.flag.awake = true;
    for (0..24) |_| game.step(heavy);
    var tapped = false;
    for (0..20) |_| {
        game.step(.empty);
        tapped = tapped or game.player.move == .heavy;
    }
    try t.expect(tapped);
    try t.expectEqual(1, game.runs.flag.crew.called);
}

test "light held he runs, no farther than he may, and stands" {
    for (1..4) |level| {
        var game = pirate(@intCast(level));
        game.mobs.n = 0;
        const from = game.player.pos;
        var ran = false;
        for (0..200) |_| {
            game.vitals.stamina = (health.Vitals{}).stamina;
            game.step(attack);
            ran = ran or game.player.move == fight_form_pirate_flag.runs;
            if (game.player.move == fight_form_pirate_flag.brakes) break;
        }
        try t.expect(ran);
        const gone = fixed.distance(from, game.player.pos);
        try t.expect(gone > 20 * fixed.one and gone <= 130 * fixed.one);
    }
}

test "running and climbing out he and his men throw up turf, in water none" {
    for ([_]bool{ false, true }) |in_water| {
        var game = pirate(3);
        game.mobs.n = 0;
        if (in_water) test_util.feet_at(&game, test_util.open_sea());
        const scraps = &game.runs.flag.colours.scraps;
        var turf: usize = 0;
        for (0..60) |_| {
            game.vitals.stamina = (health.Vitals{}).stamina;
            game.step(attack);
            for (scraps.items[0..scraps.len]) |*scrap| turf += @intFromBool(scrap.kind == .turf);
        }
        try t.expectEqual(!in_water, turf > 0);
    }
}

test "a foe turns to the man beside it and one strike sends him off" {
    var game = pirate(1);
    const crew = &game.runs.flag.crew;
    game.runs.flag.awake = true;
    game.mobs.state[0] = .chase;
    crew.call(game.make_scene(), 1, true);
    crew.prey = 0;
    crew.life = 6000;
    // the axe never jumps back
    crew.men[0].kind = .axe;
    var fell = false;
    for (0..1500) |_| {
        game.vitals.hurt_cool = 60;
        game.step(.empty);
        fell = fell or crew.men[0].phase == .scatters;
    }
    try t.expect(fell);
}

test "a hold broken by a blow costs its white and leaves nobody for the next tap" {
    var game = pirate(3);
    const state = &game.runs.flag;
    state.awake = true;
    state.white = 2;
    for (0..70) |_| game.step(heavy);
    try t.expectEqual(2, state.raised);
    game.mob_hit(1, game.player.feet_middle() + fixed.from_px(.{ 8, 0 }));
    for (0..120) |_| game.step(.empty);
    try t.expectEqual(0, state.raised);
    game.step(heavy);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(!state.skull.lit and !state.crew.any());
    }
}

test "a dark skull goes a short way and falls, nobody comes" {
    var game = pirate(2);
    game.mobs.n = 0;
    const state = &game.runs.flag;
    var far: i32 = 0;
    var ticks: usize = 0;
    game.step(heavy);
    for (0..160) |_| {
        game.step(.empty);
        if (!state.skull.out()) continue;
        ticks += 1;
        far = @max(far, fixed.distance(state.skull.at, game.player.feet_middle()));
        try t.expect(!state.skull.lit and !state.crew.any());
    }
    try t.expect(ticks > Skull.home_ticks and far > 16 * fixed.one and far < 40 * fixed.one);
}

test "a new call sends the last one's men off, change of weapon too" {
    var game = pirate(3);
    const state = &game.runs.flag;
    state.awake = true;
    state.crew.call(game.make_scene(), 3, true);
    for (0..60) |_| game.step(.empty);
    try t.expect(state.crew.men[0].stands() and state.crew.men[2].phase != .none);
    state.crew.dismiss(game.make_scene());
    for (&state.crew.men) |*man| try t.expect(man.phase == .scatters or man.phase == .none);
    for (0..Crew.scatter_ticks + 2) |_| game.step(.empty);
    try t.expect(!state.crew.any());

    state.crew.call(game.make_scene(), 3, true);
    for (0..60) |_| game.step(.empty);
    game.player.hats.set = .bicorn;
    for (0..Crew.scatter_ticks + 2) |_| game.step(.empty);
    try t.expect(!state.crew.any());
}

test "each blow is heard once, its hit once however many it meets, the run as long as he runs" {
    var game = pirate(1);
    var heard = test_util.heard_over(&game, attack, 1);
    const rest = test_util.heard_over(&game, .empty, 60);
    for (std.enums.values(recipe.Id)) |id| heard.getPtr(id).* += rest.get(id);
    try t.expectEqual(1, heard.get(.flag_light_across_1));
    try t.expectEqual(1, heard.get(.flag_light_across_hit_1));

    game.mobs.n = 0;
    var ran: usize = 0;
    for (0..60) |_| {
        game.step(attack);
        ran += @intFromBool(game.sounds.held[0].head == @backingInt(recipe.Id.flag_run_start_1));
    }
    try t.expect(ran > 20);
    for (0..40) |_| game.step(.empty);
    try t.expect(game.sounds.held[0].head != @backingInt(recipe.Id.flag_run_start_1));
}

test "a respawn leaves nothing of it: no men, no skull, no hood, nothing in the air" {
    var game = pirate(3);
    const state = &game.runs.flag;
    state.awake = true;
    state.white = 4;
    state.crew.call(game.make_scene(), 3, true);
    for (0..80) |tick| game.step(if (tick % 6 < 2) attack else .empty);
    try t.expect(state.crew.any() and state.colours.scraps.len > 0);
    state.reset(test_util.context(&game));
    try t.expect(!state.awake and state.white == 0 and state.shown == 0);
    try t.expect(!state.crew.any() and !state.skull.out() and !state.colours.cloth.hung);
    try t.expectEqual(0, state.colours.scraps.len);
    for (&state.hoods) |*hood| try t.expectEqual(0, hood.left);
    for (&state.colours.marks) |*mark| try t.expect(!mark.live());
}
