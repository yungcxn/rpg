//! tests: Kittygun: the bursts and their pull, full auto, the blasts, the recoil hop, the pounce

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const health = @import("../../player/health.zig");
const Kittygun = @import("Kittygun.zig");
const aim = @import("aim.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const test_util = @import("../test_util.zig");
const art_player = @import("../../art/player.zig");
const player_look = @import("../../player/look.zig");
const Shots = @import("../../entity/Shots.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const game_overworld = @import("../../overworld.zig");
const recipe = @import("recipe");
const fight_weapon_kittygun = @import("../../fight/weapon/kittygun.zig");

const t = std.testing;

fn kitty_game(dx: i32) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 1000;
    game.player.weapon = .kittygun;
    return game;
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

fn taken(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

test "kittygun: a light fires its burst's rounds, each striking for the move's damage" {
    var game = kitty_game(40);
    game.step(test_util.press(.attack));
    run(&game, 40);
    const light = class.spec(.kittygun, .light1);
    try t.expectEqual(light.niche.rounds * light.damage, taken(&game));
}

test "kittygun: a mob within the pull's angle draws the round, one past it is missed" {
    for ([_]f32{ 12, 40 }, [_]bool{ true, false }) |off, struck| {
        var game = kitty_game(48);
        game.mobs.pos[0][1] += fixed.from_float(off);
        game.step(test_util.press(.attack));
        run(&game, 40);
        try t.expectEqual(struck, taken(&game) > 0);
    }
}

test "kittygun: the light held after the burst fires on, walking slowly with the stick" {
    var game = kitty_game(200);
    var held = test_util.press(.attack);
    game.step(held);
    while (game.player.move != .flurry) game.step(held);
    const from = game.player.feet_middle();
    held.insert(.down);
    var shots: u32 = 0;
    for (0..30) |_| {
        game.step(held);
        const ages = game.shots.age[0..game.shots.n];
        shots += @intFromBool(std.mem.indexOfScalar(u16, ages, 1) != null);
    }
    try t.expectEqual(combat.Move.flurry, game.player.move);
    try t.expect(shots >= 3);
    const walked = game.player.feet_middle()[1] - from[1];
    const most = 30 * class.spec(.kittygun, .flurry).niche.walk + fixed.one;
    try t.expect(walked > fixed.sub(4) and walked < most);
}

test "kittygun: the heavy blasts its pellets at once in a cone" {
    var game = kitty_game(200);
    game.step(test_util.press(.heavy));
    while (game.shots.n == 0) game.step(.empty);
    try t.expectEqual(@as(u8, Kittygun.pellets), game.shots.n);
    const first = game.shots.dir[0];
    const last = game.shots.dir[Kittygun.pellets - 1];
    try t.expect(first[1] * last[1] < 0);
    for (game.shots.kind[0..game.shots.n]) |kind| try t.expectEqual(.pellet, kind);
}

test "kittygun: the second heavy's kick hops the player back" {
    var game = kitty_game(200);
    game.step(test_util.press(.heavy));
    while (game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
    game.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.heavy2, game.player.move);
    const from = fixed.to_float(game.player.feet_middle())[0];
    while (game.player.mode == .attack) game.step(.empty);
    const back = fixed.float_of(class.spec(.kittygun, .heavy2).niche.back_hop);
    try t.expectApproxEqAbs(from - back, fixed.to_float(game.player.feet_middle())[0], 2);
}

test "kittygun: the pounce leaps on the mob ahead, rakes it, springs home; the arms stay bare" {
    var game = kitty_game(48);
    const held = test_util.press(.heavy);
    for (0..combat.charge_full + 2) |_| game.step(held);
    while (game.runs.kittygun.leap == .home) game.step(.empty);
    try t.expectEqual(@as(?aim.Prey, .{ .mob = 0 }), game.runs.kittygun.prey);
    while (game.player.mode == .attack) game.step(.empty);
    game.step(test_util.press(.attack));
    try t.expect(game.player.mode != .attack);
    while (game.runs.kittygun.leap != .home) game.step(.empty);
    const rake = class.spec(.kittygun, .charged).damage;
    try t.expectEqual(Kittygun.rakes * rake, taken(&game));
}

// an open field, the player holding Kittygun `below` px under the dummy and `across` px right
// of it, facing up, no mobs
fn dummy_field(below: i32, across: i32) Game {
    var game = Game.init_plain();
    game.solid = .empty;
    game.progress.gone = .full;
    game.mobs.n = 0;
    const dummy: @Vector(2, i32) = game_overworld.built.dummy;
    test_util.feet_at(&game, fixed.from_px(dummy + @Vector(2, i32){ across, below }));
    game.player.weapon = .kittygun;
    game.player.dir = .up;
    return game;
}

test "kittygun: the pounce leaps at the training dummy and rakes it" {
    var game = dummy_field(3 * layout.tile_px, 0);
    const held = test_util.press(.heavy);
    for (0..combat.charge_full + 2) |_| game.step(held);
    while (game.runs.kittygun.leap == .home) game.step(.empty);
    try t.expectEqual(@as(?aim.Prey, .dummy), game.runs.kittygun.prey);
    while (game.runs.kittygun.leap != .home) game.step(.empty);
    try t.expectEqual(@as(u32, Kittygun.rakes), game.dummy.hits);
}

test "kittygun: the pull draws a round onto the training dummy off the facing" {
    var game = dummy_field(4 * layout.tile_px, 20);
    game.step(test_util.press(.attack));
    run(&game, 40);
    try t.expect(game.dummy.hits > 0);
}

test "kittygun: the arms show the cat's bodies while it is home, the plain ones while it is out" {
    var game = kitty_game(48);
    game.step(.empty);
    const dir = game.player.dir;
    try t.expectEqual(art_player.kitty.idle_body.get(dir), player_look.strip(&game.player));
    const held = test_util.press(.heavy);
    for (0..combat.charge_full + 2) |_| game.step(held);
    while (game.runs.kittygun.leap == .home) game.step(.empty);
    try t.expectEqual(dir, game.runs.kittygun.dir);
    while (game.player.mode == .attack) game.step(.empty);
    try t.expectEqual(art_player.idle.get(dir), player_look.strip(&game.player));
    while (game.runs.kittygun.leap != .home) game.step(.empty);
    game.step(.empty);
    try t.expectEqual(art_player.kitty.idle_body.get(dir), player_look.strip(&game.player));
}

test "kittygun: a pounce with nothing ahead leaps out and comes home" {
    var game = kitty_game(-48);
    const held = test_util.press(.heavy);
    for (0..combat.charge_full + 2) |_| game.step(held);
    while (game.runs.kittygun.leap == .home) game.step(.empty);
    try t.expectEqual(@as(?aim.Prey, null), game.runs.kittygun.prey);
    for (0..120) |_| game.step(.empty);
    try t.expectEqual(Kittygun.Leap.home, game.runs.kittygun.leap);
    try t.expectEqual(@as(u16, 0), taken(&game));
}

test "kittygun: a burst a level up fires more rounds over a longer active part" {
    const light = class.spec(.kittygun, .light1);
    const top = combat.volleyed(light, 2);
    try t.expectEqual(light.niche.rounds + 2 * light.niche.more_rounds, top.niche.rounds);
    const long = class.spec(.kittygun, .light3);
    try t.expectEqual(@as(?combat.Move, .light1), combat.volleyed(long, 1).chain);
    try t.expectEqual(@as(?combat.Move, .finisher), combat.volleyed(long, 2).chain);
    const heavy_round = class.spec(.kittygun, .finisher);
    try t.expectEqual(@as(?combat.Move, .light1), heavy_round.chain);
}

test "kittygun: with the cat out another class in hand still fights" {
    var game = kitty_game(48);
    const held = test_util.press(.heavy);
    for (0..combat.charge_full + 2) |_| game.step(held);
    while (game.runs.kittygun.leap == .home) game.step(.empty);
    while (game.player.mode == .attack) game.step(.empty);
    game.player.weapon = .hedgecutter;
    game.step(test_util.press(.attack));
    try t.expectEqual(.attack, game.player.mode);
}

fn rounds_fired(level: u2, move: combat.Move) u32 {
    var game = kitty_game(200);
    game.skilltree.set_blade_level(.kittygun, level);
    run(&game, 2);
    game.step(test_util.press(if (move == .heavy) .heavy else .attack));
    var fired: u32 = 0;
    for (0..40) |_| {
        const before = game.shots.n;
        game.step(.empty);
        fired += @intFromBool(game.shots.n > before);
    }
    return fired;
}

test "kittygun: each level's bursts fire more rounds" {
    const light = class.spec(.kittygun, .light1).niche;
    for ([_]u2{ 1, 2, 3 }) |level| {
        const more: u32 = light.more_rounds * @as(u32, level - 1);
        try t.expectEqual(light.rounds + more, rounds_fired(level, .light1));
    }
}

test "kittygun: the pull widens a level, a mob 42 degrees off draws the round from level 2" {
    for ([_]u2{ 1, 2 }, [_]bool{ false, true }) |level, struck| {
        var game = kitty_game(48);
        game.skilltree.set_blade_level(.kittygun, level);
        game.mobs.pos[0][1] += fixed.sub(30);
        game.step(test_util.press(.attack));
        run(&game, 40);
        try t.expectEqual(struck, taken(&game) > 0);
    }
}

fn blast_spread(level: u2) [2]f32 {
    var game = kitty_game(200);
    game.skilltree.set_blade_level(.kittygun, level);
    run(&game, 2);
    game.step(test_util.press(.heavy));
    while (game.shots.n == 0) game.step(.empty);
    const edge = game.shots.dir[0];
    var flown: u16 = 0;
    while (game.shots.n > 0) : (flown += 1) game.step(.empty);
    return .{ @floatFromInt(@abs(edge[1])), @floatFromInt(flown) };
}

test "kittygun: the shotgun's cone tightens and reaches further a level" {
    var last = blast_spread(1);
    for ([_]u2{ 2, 3 }) |level| {
        const now = blast_spread(level);
        try t.expect(now[0] < last[0] and now[1] > last[1]);
        last = now;
    }
}

test "kittygun: at level 3 a light after the long burst fires the heavy round, then bursts" {
    var game = kitty_game(200);
    game.skilltree.set_blade_level(.kittygun, 3);
    run(&game, 2);
    game.step(test_util.press(.attack));
    for ([_]combat.Move{ .light2, .light3, .finisher, .light1 }) |next| {
        while (game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
        game.vitals.stamina = health.in_parts(game.skilltree.vessel);
        game.step(test_util.press(.attack));
        try t.expectEqual(next, game.player.move);
    }
    var slugs: usize = 0;
    for (game.shots.kind[0..game.shots.n]) |kind| slugs += @intFromBool(kind == .slug);
    try t.expectEqual(@as(usize, 1), slugs);
}

test "kittygun: the last round is fresh on each tick a round goes out (the muzzle flash)" {
    for ([_]combat.Move{ .light1, .heavy }) |move| {
        const blast = move == .heavy;
        var game = kitty_game(200);
        var flashes: u32 = 0;
        for (0..40) |tick| {
            const before = game.shots.n;
            const button = test_util.press(if (blast) .heavy else .attack);
            game.step(if (tick == 0) button else .empty);
            const fired = game.shots.n > before;
            const last = Kittygun.last_round(&game.player);
            try t.expectEqual(fired, last != null and last.?.ticks == 0);
            flashes += @intFromBool(fired);
            if (fired) try t.expectEqual(blast, last.?.kind == .pellet);
        }
        try t.expectEqual(class.spec(.kittygun, move).niche.rounds, flashes);
    }
}

test "kittygun: a round that strikes pops where it hit" {
    var game = kitty_game(40);
    game.step(test_util.press(.attack));
    var popped = false;
    for (0..30) |_| {
        game.step(.empty);
        popped = popped or game.parts.count(.round_hit) > 0;
    }
    try t.expect(taken(&game) > 0 and popped);
}

test "kittygun: a round leaves the cat's mouth, from the back it rises from behind the head" {
    for ([_]SheetStrip.Dir{ .right, .up }) |facing| {
        var game = kitty_game(200);
        game.player.dir = facing;
        game.step(test_util.press(.attack));
        while (game.shots.n == 0) game.step(.empty);
        const speed = Shots.specs.get(.bullet).speeds[0];
        const flown = @as(i32, game.shots.age[0]) * speed;
        const from = game.shots.pos[0] - fixed.scale(game.shots.dir[0], flown);
        const mouth = Kittygun.mouth(&game.player, 0);
        if (facing == .right) try t.expectEqual(mouth, from) else try t.expect(from[1] > mouth[1]);
    }
}

test "kittygun: the level's cat growls in the charge, yowls on the leap, chirps home, purrs idle" {
    var game = kitty_game(48);
    game.skilltree.set_blade_level(.kittygun, 3);
    const kitten = fight_weapon_kittygun.calls[2];
    const charge = test_util.heard_over(&game, test_util.press(.heavy), combat.charge_full);
    try t.expect(charge.get(kitten.growl) > 1);
    const pounce = test_util.heard_over(&game, .empty, 200);
    for ([_]recipe.Id{ kitten.yowl, kitten.chirp }) |sound| try t.expectEqual(1, pounce.get(sound));
    try t.expectEqual(Kittygun.rakes, pounce.get(.kitty_rake));
    try t.expectEqual(0, pounce.get(fight_weapon_kittygun.calls[0].yowl));
    try t.expect(test_util.heard_over(&game, .empty, 4 * 60).get(kitten.purr) > 0);
}

test "kittygun: the blast's spit rides on its report, a burst's rounds report bare" {
    var game = kitty_game(200);
    game.step(test_util.press(.heavy));
    const blast = test_util.heard_over(&game, .empty, 30);
    try t.expectEqual(1, blast.get(.kitty_blast));
    try t.expectEqual(1, blast.get(.kitty_hiss_1));
    run(&game, 60);
    game.step(test_util.press(.attack));
    const burst = test_util.heard_over(&game, .empty, 30);
    try t.expect(burst.get(.kitty_bullet) >= 3);
    try t.expectEqual(0, burst.get(.kitty_hiss_1));
}

test "kittygun: a mob past the seek but under the leap's end is raked: it rakes what it lands on" {
    for ([_]i32{ 68, 76 }) |away| {
        var game = kitty_game(away);
        game.mobs.pos[0][0] += game.player.feet_middle()[0] + fixed.from_px(.{ away, 0 })[0] -
            game.mobs.feet(0)[0];
        const held = test_util.press(.heavy);
        for (0..90) |_| {
            game.mobs.state[0] = .recover;
            game.mobs.timer[0] = 900;
            game.step(held);
        }
        try t.expectEqual(0, taken(&game));
        for (0..200) |_| game.step(.empty);
        try t.expect(taken(&game) > 0);
        try t.expectEqual(Kittygun.Leap.home, game.runs.kittygun.leap);
    }
}
