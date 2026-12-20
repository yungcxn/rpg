//! tests: Ebur: arrows, fan, volley, drawn walk, back step, piercing, perfect release, slowness

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const Ebur = @import("Ebur.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const fight_weapon_ebur = @import("../../fight/weapon/ebur.zig");
const test_util = @import("../test_util.zig");
const Shots = @import("../../entity/Shots.zig");
const layout = @import("engine:shader/layout.zig");
const recipe = @import("recipe");
const game_overworld = @import("../../overworld.zig");
const particle_kind = @import("../../fx/particle/kind.zig");

const t = std.testing;
const tile = layout.tile_px;

fn bow_game(dx: i32, level: u2) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, dx);
    game.mobs.hp[0] = 1000;
    game.solid = @splat(false);
    game.player.weapon = .ebur;
    game.skilltree.set_blade_level(.ebur, level);
    return game;
}

// steps until an arrow flies, at most a second
fn until_shot(game: *Game) !void {
    for (0..60) |_| {
        if (game.shots.n > 0) return;
        game.step(.empty);
    }
    return error.NoArrow;
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

fn taken(game: *const Game) u16 {
    return 1000 - game.mobs.hp[0];
}

fn slowed(game: *const Game) u3 {
    return game.statuses.stacks(.mob(0), .slow);
}

test "ebur: a light looses one arrow that strikes a far mob for the move's damage" {
    var game = bow_game(7 * tile, 1);
    game.step(test_util.press(.attack));
    try until_shot(&game);
    try t.expectEqual(@as(u8, 1), game.shots.n);
    try t.expectEqual(Shots.Kind.arrow, game.shots.kind[0]);
    run(&game, 40);
    try t.expectEqual(class.spec(.ebur, .light1).damage, taken(&game));
}

// px an arrow of `move` flies before it is spent, nothing in its way
fn flown(level: u2, move: combat.Move) !f32 {
    var game = bow_game(-4 * tile, level);
    run(&game, 2);
    game.step(test_util.press(if (move == .heavy) .heavy else .attack));
    try until_shot(&game);
    const from = game.shots.pos[0][0];
    var last = from;
    while (game.shots.n > 0) {
        last = game.shots.pos[0][0];
        game.step(.empty);
    }
    return fixed.float_of(last - from);
}

test "ebur: an arrow reaches about its range, a tile further each level" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        const reach = try flown(level, .light1);
        const range = fight_weapon_ebur.range + tile * @as(f32, @floatFromInt(level - 1));
        try t.expect(reach <= range and reach >= range - 2 * Shots.arrow_speed);
    }
}

// arrows the move looses at once (a fan after the first two lights)
fn loosed(level: u2, move: combat.Move) !u8 {
    const game = try loose(level, move);
    return game.shots.n;
}

// the game once `move` has loosed its arrows facing right, no mob ahead
fn loose(level: u2, move: combat.Move) !Game {
    var game = bow_game(-4 * tile, level);
    run(&game, 2);
    const key = test_util.press(if (move == .heavy) .heavy else .attack);
    const presses: usize = if (move == .light3) 3 else 1;
    for (0..presses) |_| {
        const player = &game.player;
        while (player.mode == .attack and player.mode_ticks < player.spec().chain_from)
            game.step(.empty);
        game.shots.n = 0;
        game.step(key);
    }
    try until_shot(&game);
    return game;
}

test "ebur: the fan looses 3 arrows and the volley 5; each level two more" {
    for ([_]u2{ 1, 2, 3 }, [_]u8{ 3, 5, 7 }, [_]u8{ 5, 7, 9 }) |level, fan, volley| {
        try t.expectEqual(fan, try loosed(level, .light3));
        try t.expectEqual(volley, try loosed(level, .heavy));
    }
}

test "ebur: the fan's and the volley's arrows spread evenly over their arc" {
    for ([_]combat.Move{ .light3, .heavy }) |move| {
        const game = try loose(1, move);
        const count = game.shots.n;
        const ways = game.shots.dir[0..count];
        try t.expectEqual(@Vector(2, i32){ fixed.one, 0 }, ways[count / 2]);
        const degrees = fight_weapon_ebur.spread(move, 0).degrees;
        const last: f32 = @floatFromInt(count - 1);
        const apart = std.math.degreesToRadians(degrees) / last;
        for (ways, 0..) |way, k| {
            try t.expectEqual(way[0], ways[count - 1 - k][0]);
            try t.expectEqual(way[1], -ways[count - 1 - k][1]);
            const turn = (@as(f32, @floatFromInt(k)) - last / 2) * apart;
            try t.expectApproxEqAbs(turn, fixed.angle_of(way), 1.0 / 64.0);
        }
    }
}

test "ebur: a level's arrows as far apart as the last's, the top a quarter and a half circle" {
    for ([_]combat.Move{ .light3, .heavy }, [_]f32{ 90, 180 }) |move, top| {
        const first = fight_weapon_ebur.spread(move, 0);
        const apart = first.degrees / @as(f32, @floatFromInt(first.arrows - 1));
        for ([_]u2{ 1, 2 }) |gain| {
            const wider = fight_weapon_ebur.spread(move, gain);
            const gaps: f32 = @floatFromInt(wider.arrows - 1);
            try t.expectApproxEqAbs(apart, wider.degrees / gaps, 1e-4);
        }
        try t.expectEqual(top, fight_weapon_ebur.spread(move, 2).degrees);
    }
}

test "ebur: an arrow is first seen on the bow, a few px ahead of the feet" {
    var game = bow_game(-4 * tile, 1);
    run(&game, 2);
    game.step(test_util.press(.attack));
    try until_shot(&game);
    const ground = game.shots.ground(0) - game.player.feet_middle();
    try t.expectEqual(@Vector(2, i32){ fixed.sub(6), 0 }, ground);
}

test "ebur: the held light keeps the draw, walking slowly facing ahead; let go it looses" {
    var game = bow_game(-4 * tile, 1);
    var held = test_util.press(.attack);
    game.step(held);
    for (0..60) |_| if (game.player.move != .flurry) game.step(held);
    game.shots.n = 0;
    const from = game.player.feet_middle();
    held.insert(.down);
    for (0..60) |_| game.step(held);
    try t.expectEqual(combat.Move.flurry, game.player.move);
    try t.expectEqual(.right, game.player.dir);
    try t.expectEqual(@as(u8, 0), game.shots.n);
    const walked = game.player.feet_middle()[1] - from[1];
    const most = 60 * class.spec(.ebur, .flurry).niche.walk + fixed.one;
    try t.expect(walked > fixed.sub(10) and walked <= most);
    game.step(.empty);
    try t.expectEqual(combat.Move.light2, game.player.move);
    game.shots.n = 0;
    try until_shot(&game);
}

test "ebur: the second heavy steps a tile back as it shoots" {
    var game = bow_game(-4 * tile, 1);
    game.step(test_util.press(.heavy));
    while (game.player.mode_ticks < game.player.spec().chain_from) game.step(.empty);
    game.step(test_util.press(.heavy));
    try t.expectEqual(combat.Move.heavy2, game.player.move);
    const from = fixed.to_float(game.player.feet_middle())[0];
    while (game.player.mode == .attack) game.step(.empty);
    try t.expectApproxEqAbs(from - tile, fixed.to_float(game.player.feet_middle())[0], 2);
}

// the piercing shot let go after `draw` ticks of the held heavy at two mobs in a row
fn pierce(draw: u32, level: u2) Game {
    var game = bow_game(4 * tile, level);
    game.mobs.n = 2;
    game.mobs.pos[1] = game.mobs.pos[0] + fixed.from_floats(.{ 3 * tile, 0 });
    test_util.still(&game, 1);
    game.mobs.hp[1] = 1000;
    const held = test_util.press(.heavy);
    for (0..draw) |_| game.step(held);
    while (game.player.move == .charge) game.step(.empty);
    return game;
}

test "ebur: the piercing shot strikes every mob on its line" {
    var game = pierce(combat.charge_full + Ebur.perfect_ticks + 4, 1);
    try t.expectEqual(combat.Move.charged, game.player.move);
    run(&game, 40);
    const damage = class.spec(.ebur, .charged).damage;
    try t.expectEqual(damage, taken(&game));
    try t.expectEqual(damage, 1000 - game.mobs.hp[1]);
}

test "ebur: let go in the flash at full draw, the piercing shot strikes double and holds" {
    var game = pierce(combat.charge_full + 2, 1);
    try t.expectEqual(combat.Move.charged, game.player.move);
    try t.expect(game.juice.hit_stop > 0);
    run(&game, 60);
    const damage = class.spec(.ebur, .charged).damage;
    try t.expectEqual(Ebur.perfect_damage * damage, taken(&game));
}

test "ebur: slowness: none at level 1, the volley and the piercing shot at 2, every arrow at 3" {
    const cases = [_]struct { level: u2, move: combat.Move, slows: bool }{
        .{ .level = 1, .move = .heavy, .slows = false },
        .{ .level = 1, .move = .charged, .slows = false },
        .{ .level = 2, .move = .light1, .slows = false },
        .{ .level = 2, .move = .heavy, .slows = true },
        .{ .level = 2, .move = .charged, .slows = true },
        .{ .level = 3, .move = .light1, .slows = true },
    };
    for (cases) |case| {
        const kind = Ebur.arrow_of(case.move, case.level - 1);
        try t.expectEqual(case.slows, Shots.specs.get(kind).status != null);
    }
    var game = bow_game(3 * tile, 1);
    game.step(test_util.press(.heavy));
    run(&game, 30);
    try t.expect(taken(&game) > 0);
    try t.expectEqual(@as(u3, 0), slowed(&game));
    game.skilltree.set_blade_level(.ebur, 3);
    run(&game, 30);
    game.step(test_util.press(.attack));
    run(&game, 30);
    try t.expectEqual(@as(u3, 1), slowed(&game));
}

// steps with `input` held until `sound` is heard, at most `ticks`
fn heard(game: *Game, sound: recipe.Id, ticks: usize, input: Input) bool {
    for (0..ticks) |_| {
        game.step(input);
        if (game.sounds.contains(sound)) return true;
    }
    return false;
}

const Input = @TypeOf(test_util.press(.heavy));

// a light loosed at a wall 3 tiles ahead
fn into_wall(level: u2) Game {
    var game = bow_game(-4 * tile, level);
    const feet = fixed.px(game.player.feet_middle());
    game.solid[game_overworld.tile_index(feet + @Vector(2, i32){ 3 * tile, 0 })] = true;
    game.step(test_util.press(.attack));
    return game;
}

fn parts_of(game: *const Game, kind: particle_kind.Id) usize {
    var found: usize = 0;
    for (game.parts.kind[0..game.parts.n]) |each| found += @intFromBool(each == kind);
    return found;
}

test "ebur: the ivory arrow sticks in a wall where it struck, still, then goes" {
    var game = into_wall(1);
    try until_shot(&game);
    while (game.shots.n > 0 and !game.shots.lodged(0)) game.step(.empty);
    try t.expect(game.shots.n == 1 and game.shots.lodged(0));
    const stuck = game.shots.pos[0];
    run(&game, Shots.specs.get(.arrow).lodge - 1);
    try t.expectEqual(stuck, game.shots.pos[0]);
    run(&game, 2);
    try t.expectEqual(@as(u8, 0), game.shots.n);
}

test "ebur: the arrow of light never sticks: its star pops in a puff of light where it strikes" {
    var game = into_wall(3);
    try until_shot(&game);
    while (game.shots.n > 0) {
        try t.expect(!game.shots.lodged(0));
        game.step(.empty);
    }
    try t.expect(parts_of(&game, .light_star) == 1 and parts_of(&game, .arrow_puff) == 1);
    try t.expect(parts_of(&game, .light_mote) >= 8);
}

test "ebur: arrows shed their look's trail in flight: chalk, embers, a line of light" {
    for ([_]u2{ 1, 2, 3 }, [_]combat.Move{ .light1, .heavy, .light1 }) |level, move| {
        var game = bow_game(-4 * tile, level);
        run(&game, 2);
        game.step(test_util.press(if (move == .heavy) .heavy else .attack));
        try until_shot(&game);
        const trail = Shots.specs.get(game.shots.kind[0]).trail;
        run(&game, 10);
        try t.expect(parts_of(&game, trail) >= 4);
    }
}

test "ebur sounds: a light looses its level's string and the arrow's flight, the hit on the mob" {
    for (fight_weapon_ebur.bows, 0..) |bow, gain| {
        var game = bow_game(4 * tile, @intCast(gain + 1));
        const arrow = Shots.specs.get(Ebur.arrow_of(.light1, @intCast(gain)));
        game.step(test_util.press(.attack));
        try t.expect(heard(&game, bow.loose, 20, .empty));
        try t.expect(game.sounds.contains(arrow.launch.?));
        try t.expect(heard(&game, arrow.hit.?, 30, .empty));
    }
}

test "ebur sounds: the held draw breathes, rings once at full; let go there the perfect rings" {
    const bow = fight_weapon_ebur.bows[0];
    var game = bow_game(4 * tile, 1);
    const held = test_util.press(.heavy);
    var breathed = false;
    for (0..combat.charge_full - 1) |_| {
        game.step(held);
        breathed = breathed or game.sounds.contains(bow.breath);
        try t.expect(!game.sounds.contains(bow.ready));
    }
    try t.expect(breathed);
    try t.expect(heard(&game, bow.ready, 3, held));
    try t.expect(!heard(&game, bow.ready, 4, held));
    try t.expect(heard(&game, bow.perfect, 10, .empty));
    try t.expect(game.sounds.contains(bow.loose_heavy));

    var late = bow_game(4 * tile, 1);
    _ = heard(&late, bow.perfect, combat.charge_full + Ebur.perfect_ticks + 4, held);
    try t.expect(!heard(&late, bow.perfect, 10, .empty));
}

test "ebur sounds: an arrow into a wall makes its wall sound, not its hit" {
    var game = bow_game(-4 * tile, 1);
    const feet = fixed.px(game.player.feet_middle());
    game.solid[game_overworld.tile_index(feet + @Vector(2, i32){ 3 * tile, 0 })] = true;
    game.step(test_util.press(.attack));
    try t.expect(heard(&game, Shots.specs.get(.arrow).wall.?, 40, .empty));
    try t.expect(!heard(&game, Shots.specs.get(.arrow).hit.?, 20, .empty));
}

test "ebur sounds: the lantern in hand goes down with a sound at a shot, up with one at rest" {
    var game = bow_game(4 * tile, 1);
    _ = game.inventory.add(.lantern, 1);
    try t.expect(heard(&game, .lantern_set, 2, test_util.press(.attack)));
    try t.expect(heard(&game, .lantern_lift, 90, .empty));
}
