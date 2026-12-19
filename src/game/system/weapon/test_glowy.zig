//! tests: Glowy: the throw, the recall, the way home, the catch

const Shots = @import("../../entity/Shots.zig");
const fixed = @import("engine:fixed.zig");
const Status = @import("../../entity/Status.zig");
const Game = @import("../../Game.zig");
const health = @import("../../player/health.zig");
const Glowy = @import("Glowy.zig");
const layout = @import("engine:shader/layout.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const recipe = @import("recipe");
const std = @import("std");
const test_util = @import("../test_util.zig");
const game_overworld = @import("../../overworld.zig");

const t = std.testing;

// an open field, the player holding Glowy facing right four tiles under the dummy, no mobs
fn field() Game {
    var game = Game.init_plain();
    game.solid = @splat(false);
    game.progress.gone = .full;
    game.mobs.n = 0;
    const below_dummy = @Vector(2, i32){ 0, 4 * layout.tile_px };
    test_util.feet_at(&game, fixed.from_px(game_overworld.built.dummy + below_dummy));
    game.player.weapon = .glowy;
    game.player.dir = .right;
    return game;
}

fn throw(game: *Game) !void {
    for (0..combat.charge_full + 2) |_| game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expect(Glowy.thrown(&game.shots) != null);
}

fn out_px(game: *const Game) f32 {
    const at = game.shots.pos[Glowy.thrown(&game.shots).?];
    return fixed.float_of(at[0] - Glowy.hand(&game.player)[0]);
}

test "glowy: the full charge throws it 3.5 tiles, fast then slowing, it rests and comes home" {
    var game = field();
    try throw(&game);
    const first = out_px(&game);
    var far: f32 = first;
    var ticks: usize = 0;
    while (!game.shots.homing(Glowy.thrown(&game.shots).?)) : (ticks += 1) {
        game.step(.empty);
        far = @max(far, out_px(&game));
    }
    try t.expect(far > 56 and far < 56 + Glowy.throw_lead + 4);
    const spec = Shots.specs.get(.glowy);
    try t.expect(spec.speeds[1] > 4 * spec.speeds[spec.speeds.len - 1]);
    try t.expectEqual(spec.speeds.len - 1 + spec.hang, ticks);

    var home: usize = 0;
    while (Glowy.thrown(&game.shots) != null and home < 60) : (home += 1) game.step(.empty);
    try t.expect(Glowy.thrown(&game.shots) == null and home < 20);
    try t.expectEqual(combat.Move.caught, game.player.move);
}

fn listen(game: *const Game, heard: *std.EnumSet(recipe.Id)) void {
    for (std.enums.values(recipe.Id)) |sound| if (game.sounds.contains(sound)) heard.insert(sound);
}

test "glowy: from level 2 fire burns under its swing and its spinning blade, none at level 1" {
    const swing_fires = [_]recipe.Id{ .glowy_fire_swing_2, .glowy_fire_swing_3 };
    const spin_fires = [_]recipe.Id{ .glowy_fire_spin_2, .glowy_fire_spin_3 };
    for (1..4) |level| {
        var game = field();
        game.skilltree.set_blade_level(.glowy, @intCast(level));
        var heard: std.EnumSet(recipe.Id) = .empty;
        game.step(test_util.press(.attack));
        for (0..3) |_| {
            listen(&game, &heard);
            game.step(.empty);
        }
        try t.expect(heard.contains(.swing_glowy));
        for (swing_fires, 2..) |burning, at| {
            try t.expectEqual(level == at, heard.contains(burning));
        }

        var throw_game = field();
        throw_game.skilltree.set_blade_level(.glowy, @intCast(level));
        try throw(&throw_game);
        heard = .empty;
        for (0..20) |_| {
            listen(&throw_game, &heard);
            throw_game.step(.empty);
        }
        try t.expect(heard.contains(.glowy_spin));
        for (spin_fires, 2..) |burning, at| {
            try t.expectEqual(level == at, heard.contains(burning));
        }
    }
}

test "glowy: the swing sheds light glints at level 1, fire from 2, more fire at 3, all ahead" {
    var flames: [3]usize = undefined;
    for (1..4) |level| {
        var game = field();
        game.skilltree.set_blade_level(.glowy, @intCast(level));
        game.step(test_util.press(.attack));
        const spec = game.player.spec();
        while (game.player.mode_ticks < spec.windup + spec.active) game.step(.empty);
        const parts = &game.parts;
        flames[level - 1] = parts.count(.flame);
        try t.expectEqual(level == 1, parts.count(.glint) > parts.count(.flame));
        for (parts.kind[0..parts.n], 0..) |kind, i| {
            const feet_x = fixed.float_of(game.player.feet_middle()[0]);
            if (kind == .flame) try t.expect(parts.ground(i)[0] > feet_x);
        }
    }
    try t.expect(flames[0] == 0);
    try t.expect(flames[1] > 0);
    try t.expect(flames[2] > flames[1] * 3 / 2);

    var other = field();
    other.player.weapon = .hedgecutter;
    other.step(test_util.press(.attack));
    for (0..20) |_| other.step(.empty);
    try t.expectEqual(@as(usize, 0), other.parts.count(.glint) + other.parts.count(.flame));
}

test "glowy: while it flies the hands are bare, a light calls it home at once" {
    var game = field();
    try throw(&game);
    const throw_spec = class.spec(.glowy, .charged);
    const throw_ticks = throw_spec.total() - throw_spec.windup;
    for (0..throw_ticks) |_| game.step(.empty);
    try t.expect(game.player.mode != .attack);
    game.step(test_util.press(.heavy));
    game.step(.empty);
    try t.expect(game.player.mode != .attack and !game.shots.homing(Glowy.thrown(&game.shots).?));
    game.step(test_util.press(.attack));
    try t.expect(game.shots.homing(Glowy.thrown(&game.shots).?) and game.player.mode != .attack);
}

test "glowy: switched away while it flies, a light still calls it home, the catch only lands" {
    var game = field();
    try throw(&game);
    const throw_spec = class.spec(.glowy, .charged);
    for (0..throw_spec.total() - throw_spec.windup) |_| game.step(.empty);
    game.player.weapon = .hedgecutter;
    game.step(test_util.press(.attack));
    try t.expect(game.player.mode != .attack);
    try t.expect(game.shots.homing(Glowy.thrown(&game.shots).?));
    var landed = false;
    while (Glowy.thrown(&game.shots) != null) {
        game.step(.empty);
        landed = landed or game.sounds.contains(.glowy_catch);
        try t.expect(!game.sounds.contains(.glowy_catch_cut));
    }
    try t.expect(landed and game.player.mode != .attack);
    game.step(test_util.press(.attack));
    try t.expect(game.player.mode == .attack and game.player.fighter() == .hedgecutter);
}

// caught after a light `before` ticks ahead of the catch (null: none): the move it lands in, the
// stamina it gains on the catch and whether the catch rang the cut's chime
fn caught_after(before: ?usize) !struct { combat.Move, i64, bool } {
    var game = field();
    try throw(&game);
    var probe = game;
    var ticks: usize = 0;
    while (Glowy.thrown(&probe.shots) != null) : (ticks += 1) probe.step(.empty);
    const press_at = if (before) |early| ticks - early else ticks + 1;
    var stamina: u32 = 0;
    for (0..ticks) |k| {
        stamina = game.vitals.stamina;
        game.step(if (k == press_at) test_util.press(.attack) else .empty);
    }
    try t.expect(Glowy.thrown(&game.shots) == null);
    try t.expect(game.sounds.contains(.glowy_catch_cut) != game.sounds.contains(.glowy_catch));
    const chimed = game.sounds.contains(.glowy_catch_cut);
    return .{ game.player.move, @as(i64, game.vitals.stamina) - stamina, chimed };
}

test "glowy: a light just before the catch cuts at once and gives the stamina back, early misses" {
    const cut, const gained, const chimed = try caught_after(Glowy.cut_window / 2);
    try t.expectEqual(combat.Move.catch_cut, cut);
    const back = health.in_parts(class.spec(.glowy, .charged).stamina);
    try t.expect(gained >= back - health.part and chimed);
    const early, _, const early_chimed = try caught_after(Glowy.cut_window + 6);
    try t.expectEqual(combat.Move.caught, early);
    const plain, _, const plain_chimed = try caught_after(null);
    try t.expectEqual(combat.Move.caught, plain);
    try t.expect(!early_chimed and !plain_chimed);
}

test "glowy: each half turn at speed whooshes past, often while fast, never at rest" {
    var game = field();
    try throw(&game);
    const spec = Shots.specs.getPtrConst(.glowy);
    var early: usize = 0;
    var at_rest: usize = 0;
    var ticks: usize = 0;
    while (Glowy.thrown(&game.shots)) |i| : (ticks += 1) {
        const before = Shots.speed_at(spec, game.shots.age[i]);
        game.step(.empty);
        const heard = @intFromBool(game.sounds.contains(.glowy_spin));
        if (ticks < 8) early += heard;
        const after = if (Glowy.thrown(&game.shots)) |j| Shots.speed_at(
            spec,
            game.shots.age[j],
        ) else before;
        if (before == 0 and after == 0) at_rest += heard;
    }
    try t.expect(early >= 2 and at_rest == 0);
}

test "glowy: its spin count stays inside one turn (at rest it overflowed after ~64 h)" {
    var game = field();
    try throw(&game);
    game.runs.glowy.flown = fixed.sub(Glowy.turn_px) - 1;
    for (0..4) |_| game.step(.empty);
    const flown = game.runs.glowy.flown;
    try t.expect(flown >= 0 and flown < fixed.sub(Glowy.turn_px));
}

test "glowy: it stops at the first mob, a heavy blow, and home strikes each it passes once" {
    var game = field();
    _ = test_util.mob_target(&game, 30);
    const mob_x = game.mobs.middle(0)[0];
    game.player.weapon = .glowy;
    game.mobs.n = 2;
    game.mobs.kind[1] = game.mobs.kind[0];
    game.mobs.hp[1] = game.mobs.hp[0];
    test_util.still(&game, 1);
    game.mobs.pos[1] = game.mobs.pos[0] + fixed.from_px(.{ 20, 0 });
    const hp = game.mobs.hp[0];
    try throw(&game);
    for (0..10) |_| game.step(.empty);
    const blow = game.shots.damage[Glowy.thrown(&game.shots).?];
    try t.expectEqual(hp - blow, game.mobs.hp[0]);
    try t.expectEqual(hp, game.mobs.hp[1]);
    try t.expect(game.shots.pos[Glowy.thrown(&game.shots).?][0] < mob_x + 8 * fixed.one);

    game.mobs.pos[1] = game.mobs.pos[0] - fixed.from_px(.{ 16, 0 });
    for (0..40) |_| game.step(.empty);
    try t.expect(Glowy.thrown(&game.shots) == null);
    try t.expectEqual(hp - blow, game.mobs.hp[0]);
    try t.expectEqual(hp - blow / Shots.home_share, game.mobs.hp[1]);
}

test "glowy: a wall stops it going out, home it passes walls" {
    var game = field();
    const tile = layout.tile_px;
    try throw(&game);
    const at = fixed.px(game.shots.ground(Glowy.thrown(&game.shots).?));
    game.solid[game_overworld.tile_index(at + @Vector(2, i32){ 2 * tile, 0 })] = true;
    const spec = Shots.specs.get(.glowy);
    var clang = false;
    while (game.shots.age[Glowy.thrown(&game.shots).?] < spec.speeds.len) {
        game.step(.empty);
        clang = clang or game.sounds.contains(.glowy_wall);
    }
    const stopped = fixed.px(game.shots.pos[Glowy.thrown(&game.shots).?]);
    try t.expect(stopped[0] < at[0] + 2 * tile and clang);
    const ahead = fixed.px(Glowy.hand(&game.player)) + @Vector(2, i32){ tile, 0 };
    game.solid[game_overworld.tile_index(ahead)] = true;
    for (0..60) |_| game.step(.empty);
    try t.expect(Glowy.thrown(&game.shots) == null);
}

// the blade's height after a throw to the right with down held while it flies out
fn steered_y(level: u2) !f32 {
    var game = field();
    game.skilltree.set_blade_level(.glowy, level);
    try throw(&game);
    const from_y = game.shots.pos[Glowy.thrown(&game.shots).?][1];
    for (0..10) |_| game.step(test_util.press(.down));
    return fixed.float_of(game.shots.pos[Glowy.thrown(&game.shots).?][1] - from_y);
}

test "glowy: from level 2 the stick steers the thrown blade, below it flies straight" {
    try t.expectEqual(@as(f32, 0), try steered_y(1));
    try t.expect(try steered_y(2) > 8);
}

fn burn_after_throw(level: u2) !u3 {
    var game = field();
    _ = test_util.mob_target(&game, 30);
    game.player.weapon = .glowy;
    game.mobs.hp[0] = 1000;
    game.skilltree.set_blade_level(.glowy, level);
    try throw(&game);
    for (0..10) |_| game.step(.empty);
    return game.statuses.stacks(Status.Carrier.mob(0), .burn);
}

test "glowy: at level 3 what the thrown blade strikes burns" {
    try t.expectEqual(@as(u3, 0), try burn_after_throw(2));
    try t.expect(try burn_after_throw(3) > 0);
}
