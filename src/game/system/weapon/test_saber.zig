//! the saber in the real game: bites through a body, the saw, the four heavies and their holds

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../fight/combat.zig");
const hurt = @import("../fight/hurt.zig");
const health = @import("../../player/health.zig");
const fight_form_cyborg_saber = @import("../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../art/form/cyborg/saber/bite_ticks.zig");
const input_control = @import("../../input/control.zig");
const world_grid = @import("../../world/grid.zig");
const game_overworld = @import("../../overworld.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Saber = @import("Saber.zig");
const Context = @import("Context.zig");
const biting = @import("Saber/biting.zig");
const fight_hit = @import("../fight/hit.zig");

const dirs = std.enums.values(SheetStrip.Dir);
const levels = [_]u2{ 1, 2, 3 };
const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);
pub const none: input_control.Actions = .empty;
pub const long_hold = 26 + bite_ticks.notches[2] + 12;

pub fn armed(level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.set_blade_level(.saber, level);
    game.player.form = .cyborg;
    game.player.arms.held = .saber;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(none);
    return game;
}

pub fn wait(game: *Game, down: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(down);
}

pub fn towards(dir: SheetStrip.Dir) input_control.Actions {
    return test_util.press(switch (dir) {
        .right => .right,
        .left => .left,
        .down => .down,
        .up => .up,
    });
}

fn runs(game: *const Game, move: combat.Move) bool {
    return game.player.mode == .attack and game.player.move == move;
}

pub fn until(game: *Game, down: input_control.Actions, move: combat.Move) !void {
    for (0..200) |_| {
        if (runs(game, move)) return;
        game.step(down);
    }
    std.debug.print("never {t}, still {t} {t}\n", .{ move, game.player.mode, game.player.move });
    return error.NeverRan;
}

pub fn done(game: *Game) !void {
    for (0..300) |_| {
        if (game.player.mode != .attack) return;
        game.step(none);
    }
    return error.NeverEnds;
}

fn count(game: *const Game, kind: Saber.Kind) usize {
    var n: usize = 0;
    for (game.runs.saber.marks) |mark| n += @intFromBool(mark.live and mark.kind == kind);
    return n;
}

fn reaches(game: *Game, kind: Saber.Kind, n: usize) !void {
    for (0..300) |_| {
        if (count(game, kind) >= n) return;
        game.step(none);
    }
    std.debug.print("never {d} {t}, still {t}\n", .{ n, kind, game.player.move });
    return error.NeverMarked;
}

pub const heavies = [_]combat.Move{
    fight_form_cyborg_saber.cleaves,
    fight_form_cyborg_saber.rises,
    fight_form_cyborg_saber.winds,
    fight_form_cyborg_saber.hews,
};

// px to the right of his feet
pub fn walls(game: *Game, px: i32) void {
    const at = fixed.px(game.player.feet_middle()) + @Vector(2, i32){ px, 0 };
    game.solid.set(game_overworld.tile_index(at));
}

pub fn dashes(game: *Game) void {
    game.step(test_util.press(.roll));
    while (game.player.mode == .roll) game.step(none);
}

pub const held_moves = [_]combat.Move{
    fight_form_cyborg_saber.sinks,  fight_form_cyborg_saber.crouches, fight_form_cyborg_saber.coils,
    fight_form_cyborg_saber.twists, fight_form_cyborg_saber.saws,
};

// its key down till the hold `held` runs
pub fn presses(game: *Game, held: combat.Move) !void {
    for (heavies, held_moves[0..heavies.len]) |move, own| {
        if (held != own) continue;
        try begins(game, move);
        return until(game, heavy, held);
    }
    try until(game, light, held);
}

// what he does that calls the heavy, then its key down for `held` ticks
pub fn calls(game: *Game, move: combat.Move, held: usize) !void {
    try begins(game, move);
    if (held > 1) wait(game, heavy, held - 1);
    game.step(none);
}

fn begins(game: *Game, move: combat.Move) !void {
    var down = heavy;
    if (move == fight_form_cyborg_saber.hews) down = heavy.unionWith(towards(game.player.dir));
    if (move == fight_form_cyborg_saber.winds and game.player.since_roll > 1) dashes(game);
    if (move == fight_form_cyborg_saber.rises) {
        game.player.mode = .attack;
        game.player.move = .light3;
        game.player.mode_ticks = game.player.spec().chain_from;
    }
    game.step(down);
    try t.expectEqual(move, game.player.move);
}

// off: px ahead of where he will strike from
pub fn faced(level: u2, dir: SheetStrip.Dir, move: combat.Move, kind: anytype, off: i32) Game {
    var game = armed(level, dir);
    if (move == fight_form_cyborg_saber.winds) dashes(&game);
    test_wheel.placed(&game, kind, 1, .{.{ off, 0 }});
    // the feet of a bigger picture stand elsewhere in it
    const ahead = dir.way() * @as(@Vector(2, i32), @splat(off * fixed.one));
    game.mobs.pos[0] += game.player.feet_middle() + ahead - game.mobs.feet(0);
    return game;
}

test "saber: a cut bites as often as its level says, one stop a bite, his body still" {
    for (levels, 0..) |level, gain| for (dirs) |dir| {
        var game = armed(level, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
        const full = game.mobs.hp[0];
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        game.step(light);
        var bites: usize = 0;
        var stopped: usize = 0;
        var stands: ?@Vector(2, i32) = null;
        while (runs(&game, .light1)) {
            const before = game.runs.saber.nth;
            const held = game.juice.hit_stop > 0;
            if (stands != null and before < bite_ticks.chop[gain].len) {
                try t.expectEqual(stands.?, game.player.pos);
            }
            game.step(none);
            if (held) {
                stopped += 1;
                continue;
            }
            if (game.player.mode == .attack and game.runs.saber.nth > before) {
                bites += 1;
                try t.expect(game.juice.hit_stop >= bite_ticks.stop);
                stands = game.player.pos;
            }
        }
        try t.expectEqual(bite_ticks.chop[gain].len, bites);
        // some more where one of them breaks its guard
        const stops = bites * bite_ticks.stop + 2;
        try t.expect(stopped >= stops and stopped <= stops + 2 * bite_ticks.stop);
        const harm = fight_form_cyborg_saber.chop_harm[gain];
        const whole = harm.small * @as(u16, @intCast(bites - 1)) + harm.last;
        try t.expectEqual(whole, full - game.mobs.hp[0]);
        try t.expectEqual(1, count(&game, .last));
        try t.expectEqual(bites - 1, count(&game, .bite));
    };
    try t.expectEqual(fight_hit.hit_stop_ticks, bite_ticks.stop);
}

test "saber: a cut that meets nobody is one swing, no bites, no stop" {
    for (levels, 0..) |level, gain| {
        var game = armed(level, .right);
        game.step(light);
        for (0..bite_ticks.chop[gain][0] + 1) |_| game.step(none);
        try t.expectEqual(bite_ticks.chop[gain].len, game.runs.saber.nth);
        try t.expectEqual(0, game.runs.saber.fed);
        try t.expect(game.player.mode_ticks > bite_ticks.chop[gain][bite_ticks.chop[gain].len - 1]);
        try t.expectEqual(0, count(&game, .bite) + count(&game, .last));
        try t.expectEqual(0, game.juice.hit_stop);
    }
}

test "saber: a foe that dies on the blade frees it, the cut goes on to its end" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
    game.step(light);
    try reaches(&game, .bite, 2);
    game.mobs.state[0] = .down;
    wait(&game, none, 40);
    try t.expectEqual(.idle, game.player.mode);
    try t.expectEqual(0, count(&game, .last));
}

test "saber: chop, back chop, lance; he runs through under a small foe, never past a big one" {
    for ([_]@TypeOf(test_util.big){ .crab, test_util.big }) |kind| for (dirs) |dir| {
        var game = armed(2, dir);
        test_wheel.placed(&game, kind, 1, .{.{ 24, 0 }});
        errdefer std.debug.print("{t} {t}\n", .{ kind, dir });
        for ([_]combat.Move{ .light1, .light2, .light3 }) |move| {
            game.step(light);
            game.step(none);
            // the chop back tears a guard open, then it is run through where it stands
            try t.expect(runs(&game, move) or (move != .light1 and runs(&game, .riposte)));
            const last = game.player.spec().chain_from;
            while (runs(&game, move) and game.player.mode_ticks + 1 < last) game.step(none);
        }
        try done(&game);
        const off = fixed.px(game.mobs.feet(0) - game.player.feet_middle());
        const along = @reduce(.Add, off * dir.way());
        if (kind == .crab) try t.expect(along < 0) else try t.expect(along >= 12);
    };
}

test "saber: held it saws a beat at a time for stamina, let go it tears free, he slides once" {
    for (levels, 0..) |level, gain| {
        var game = armed(level, .right);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 22, 0 }});
        wait(&game, light, 12);
        try until(&game, light, fight_form_cyborg_saber.saws);
        const from = game.mobs.hp[0];
        const spent = game.vitals.stamina;
        const at = game.player.pos;
        wait(&game, light, 5 * (bite_ticks.saw_beat + bite_ticks.stop));
        const harm = fight_form_cyborg_saber.saw_harm[gain];
        try t.expect(from - game.mobs.hp[0] >= 4 * harm.small);
        try t.expect(from - game.mobs.hp[0] <= 6 * harm.small);
        try t.expect(game.vitals.stamina < spent);
        try t.expectEqual(at, game.player.pos);
        const before = game.mobs.hp[0];
        try until(&game, none, fight_form_cyborg_saber.tears);
        try done(&game);
        try t.expectEqual(harm.last, before - game.mobs.hp[0]);
        const slid = @divFloor(at[0] - game.player.pos[0], fixed.one);
        try t.expectEqual(bite_ticks.slides_px, slid);
    }
}

test "saber: sawing nobody he stands where he is when he lets go" {
    var game = armed(1, .right);
    wait(&game, light, 60);
    const at = game.player.pos;
    try done(&game);
    try t.expectEqual(at, game.player.pos);
    try t.expectEqual(0, count(&game, .bite) + count(&game, .last));
}

test "saber: what he does calls the heavy, each has a hold of its own that comes back to it" {
    for (heavies, held_moves[0..heavies.len]) |move, held| for (dirs) |dir| {
        errdefer std.debug.print("{t} {t}\n", .{ move, dir });
        var tapped = armed(1, dir);
        try calls(&tapped, move, 1);
        try t.expectEqual(0, tapped.runs.saber.notch);
        try done(&tapped);
        var game = armed(1, dir);
        try presses(&game, held);
        wait(&game, heavy, bite_ticks.notches[2]);
        try t.expectEqual(held, game.player.move);
        game.step(none);
        try t.expectEqual(move, game.player.move);
        try t.expectEqual(bite_ticks.full_notch, game.runs.saber.notch);
        try t.expect(game.player.mode_ticks >= game.player.spec().windup - bite_ticks.swings);
        try done(&game);
    };
}

test "saber: in the light chain the stick ahead calls the hew, the lance alone the rise" {
    for ([_]combat.Move{ .light1, .light2, .light3 }) |move| for ([_]bool{ false, true }) |pushed| {
        var game = armed(1, .right);
        game.step(light);
        game.player.move = move;
        game.player.mode_ticks = game.player.spec().chain_from;
        game.step(if (pushed) heavy.unionWith(towards(.right)) else heavy);
        const stands: combat.Move = if (pushed) heavies[3] else heavies[0];
        const want: combat.Move = if (move == .light3) heavies[1] else stands;
        try t.expectEqual(want, game.player.move);
    };
}

test "saber: each heavy strikes small and big in every facing, held to the full harder" {
    for (heavies) |move| for (dirs) |dir| {
        for ([_]@TypeOf(test_util.big){ .crab, test_util.big }) |kind| {
            var before: [2]u16 = .{ 15, 15 };
            for (levels) |level| {
                errdefer std.debug.print("{t} {t} level {d} {t}\n", .{ move, dir, level, kind });
                var taken: [2]u16 = undefined;
                for (&taken, [_]usize{ 1, long_hold }) |*harm, held| {
                    var game = faced(level, dir, move, kind, 24);
                    const full = game.mobs.hp[0];
                    try calls(&game, move, held);
                    try done(&game);
                    harm.* = full - game.mobs.hp[0];
                    try t.expectEqual(0, game.runs.saber.lift);
                }
                errdefer std.debug.print("taken {any} after {any}\n", .{ taken, before });
                for (before, taken) |less, harm| try t.expect(harm >= less);
                try t.expect(taken[1] > taken[0]);
                before = taken;
            }
        }
    };
}

test "saber: a big foe is never lifted, never passed, never stood on" {
    for (heavies) |move| for (levels) |level| for (dirs) |dir| for ([_]bool{ false, true }) |full| {
        const held: usize = if (full) long_hold else 1;
        var game = faced(level, dir, move, test_util.big, 24);
        errdefer std.debug.print("{t} {t} level {d} held {d}\n", .{ move, dir, level, held });
        try calls(&game, move, held);
        while (game.player.mode == .attack) {
            game.step(none);
            const off = fixed.px(game.mobs.feet(0) - game.player.feet_middle());
            try t.expect(@reduce(.Add, off * dir.way()) >= 8);
            try t.expectEqual(0, game.runs.saber.height(0, game.tick));
        }
    };
}

test "saber: the cleave's splinters: none, spears for the next in line, a crown handed on" {
    for (levels, [_]usize{ 0, 3, 3 }) |level, more| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 4, .{ .{ 22, 0 }, .{ 58, 0 }, .{ 88, 0 }, .{ 118, 0 } });
        try calls(&game, heavies[0], long_hold);
        wait(&game, none, 90);
        errdefer std.debug.print("level {d}\n", .{level});
        var struck: usize = 0;
        for (1..4) |i| struck += @intFromBool(game.mobs.hp[i] < 10_000);
        try t.expectEqual(more, struck);
        try t.expectEqual(if (level == 3) @as(usize, 2) else 0, count(&game, .burst));
    }
}

test "saber: up and down: thrown far, nailed from above, held at the last level hammered down" {
    for (levels) |level| for ([_]usize{ 1, long_hold }) |held| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 22, 0 }, .{ 62, 0 } });
        errdefer std.debug.print("level {d} held {d}\n", .{ level, held });
        try calls(&game, heavies[1], held);
        var highest: f32 = 0;
        var hammered = false;
        var nailed_from: f32 = 0;
        while (game.player.mode == .attack) {
            game.step(none);
            highest = @max(highest, game.runs.saber.height(0, game.tick));
            hammered = hammered or runs(&game, fight_form_cyborg_saber.hammers);
            const falls = runs(&game, fight_form_cyborg_saber.falls);
            if (!falls or game.player.mode_ticks != bite_ticks.nails[2]) continue;
            nailed_from = game.runs.saber.lift;
        }
        try t.expect(highest > 8);
        // he kneels on it, his blade through it
        try t.expectEqual(level > 1, nailed_from > 8);
        try t.expectEqual(level == 3 and held > 1, hammered);
        try t.expectEqual(level > 1, count(&game, .torn) + count(&game, .ring) > 0);
        if (hammered) try t.expect(game.mobs.hp[1] < 10_000);
        try t.expectEqual(null, game.runs.saber.leap.carried);
    };
}

test "saber: after a real lance he turns to the one that comes down behind him and lifts it" {
    for (dirs) |dir| for ([_]usize{ 1, long_hold }) |held| {
        var game = armed(2, dir);
        test_wheel.placed(&game, .crab, 1, .{.{ 24, 0 }});
        errdefer std.debug.print("{t} held {d}\n", .{ dir, held });
        game.player.since_roll = 0;
        game.step(light);
        try t.expect(runs(&game, .light3));
        while (game.player.mode_ticks + 1 < game.player.spec().chain_from) game.step(none);
        const before = game.mobs.hp[0];
        wait(&game, heavy, held);
        try until(&game, none, heavies[1]);
        try until(&game, none, fight_form_cyborg_saber.falls);
        try t.expectEqual(@as(?u8, 0), game.runs.saber.leap.carried);
        try done(&game);
        try t.expect(before - game.mobs.hp[0] >= 30);
    };
}

test "saber: a riposte ends the light chain as the lance does: the heavy after it is the rise" {
    for (levels) |level| for ([_]usize{ 1, long_hold }) |held| for ([_]bool{ false, true }) |big| {
        var game = armed(level, .right);
        if (big)
            test_wheel.placed(&game, test_util.big, 1, .{.{ 22, 0 }})
        else
            test_wheel.placed(&game, .crab, 1, .{.{ 22, 0 }});
        errdefer std.debug.print("level {d} held {d} big {}\n", .{ level, held, big });
        game.mobs.state[0] = .open;
        game.mobs.timer[0] = 90;
        game.step(light);
        try t.expect(runs(&game, .riposte));
        while (game.player.mode_ticks + 1 < game.player.spec().chain_from) game.step(none);
        wait(&game, heavy, held);
        try until(&game, none, heavies[1]);
        const before = game.mobs.hp[0];
        for (0..90) |_| {
            if (game.runs.saber.leap.carried != null or game.runs.saber.leap.back) break;
            game.step(none);
        }
        try t.expectEqual(big, game.runs.saber.leap.back);
        if (!big) try t.expectEqual(@as(?u8, 0), game.runs.saber.leap.carried);
        try done(&game);
        try t.expect(before - game.mobs.hp[0] >= 17);
    };
}

test "saber: up and down on a big foe: he goes back, its foot stays where it was nailed" {
    for ([_]usize{ 1, long_hold }) |held| {
        var game = faced(2, .right, heavies[1], test_util.big, 24);
        try calls(&game, heavies[1], held);
        try until(&game, none, fight_form_cyborg_saber.falls);
        const from = game.player.pos[0];
        try reaches(&game, .pin, 1);
        try t.expect(game.player.pos[0] < from - 10 * fixed.one);
        const at = game.mobs.pos[0];
        const ticks = game.runs.saber.pins.left[0];
        const freed = game.tick + ticks;
        while (true) {
            // it is up and wants to go, the splinter alone holds it
            if (game.juice.hit_stop == 0) game.mobs.state[0] = .chase;
            game.step(none);
            if (game.runs.saber.pins.feet.count() == 0) break;
            try t.expectEqual(at, game.mobs.pos[0]);
            // it may lift its weapon in the splinter's last tick
            const lifts = game.mobs.state[0] == .windup and game.runs.saber.pins.left[0] > 1;
            try t.expect(!lifts and game.mobs.state[0] != .lunge);
        }
        try t.expect(game.tick >= freed);
        try t.expectEqual(1, count(&game, .freed));
    }
}

test "saber: a nailed foe that dies frees the splinter" {
    var game = faced(2, .right, heavies[1], test_util.big, 24);
    try calls(&game, heavies[1], 1);
    try reaches(&game, .pin, 1);
    game.mobs.state[0] = .down;
    wait(&game, none, 12);
    try t.expectEqual(0, game.runs.saber.pins.feet.count());
    try t.expectEqual(0, count(&game, .freed));
}

test "saber: the wheel: on the first small one, then through the row, those behind him" {
    for (levels) |level| for (dirs) |dir| {
        var game = armed(level, dir);
        dashes(&game);
        test_wheel.placed(&game, .crab, 2, .{ .{ 20, 0 }, .{ 44, 0 } });
        errdefer std.debug.print("{t} level {d}\n", .{ dir, level });
        try calls(&game, heavies[2], long_hold);
        try done(&game);
        const off = fixed.px(game.mobs.feet(0) - game.player.feet_middle());
        try t.expect(@reduce(.Add, off * dir.way()) < 0);
        if (level > 1) try t.expect(game.mobs.hp[1] < 10_000);
    };
}

test "saber: a big foe throws the wheel off, held at the last level into a chop that bites twice" {
    for (levels) |level| for ([_]usize{ 1, long_hold }) |held| {
        var game = faced(level, .right, heavies[2], test_util.big, 24);
        errdefer std.debug.print("level {d} held {d}\n", .{ level, held });
        try calls(&game, heavies[2], held);
        var highest: f32 = 0;
        while (game.player.mode == .attack) {
            game.step(none);
            highest = @max(highest, game.runs.saber.lift);
        }
        const far = held > 1;
        try t.expectEqual(1, count(&game, .thrown_off));
        try t.expect(highest > if (far and level == 3) @as(f32, 30) else 8);
        const teeth: usize = if (far) bite_ticks.grind_full.len else bite_ticks.grind_tap.len;
        const twice: usize = @intFromBool(far and level == 3);
        // and the one that throws him off
        try t.expectEqual(teeth + 1 + twice, count(&game, .bite));
        // the chop has a light of its own
        var own: usize = 0;
        for (&game.runs.saber.smears) |*one| {
            own += @intFromBool(one.live and one.move == fight_form_cyborg_saber.splits);
        }
        try t.expectEqual(1, own);
    };
}

test "saber: the wheel rolls on to its end with nobody there, a wall opens it" {
    var game = armed(1, .right);
    try calls(&game, heavies[2], 1);
    try until(&game, none, fight_form_cyborg_saber.rolls);
    const from = game.player.pos[0];
    try until(&game, none, fight_form_cyborg_saber.splits);
    try t.expect(@divFloor(game.player.pos[0] - from, fixed.one) >= 38);
    var walled = armed(1, .right);
    walled.step(test_util.press(.roll));
    while (walled.player.mode == .roll) walled.step(none);
    walls(&walled, 32);
    const before = walled.player.pos[0];
    walled.step(heavy);
    try until(&walled, none, fight_form_cyborg_saber.splits);
    try t.expect(@divFloor(walled.player.pos[0] - before, fixed.one) < 30);
    try done(&walled);
}

test "saber: the boot: they fly, a ball down the row, then a turn through all about him" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 4, .{ .{ 24, 0 }, .{ 64, 0 }, .{ 96, 0 }, .{ -26, 0 } });
        errdefer std.debug.print("level {d}\n", .{level});
        try calls(&game, heavies[3], 1);
        var turned = false;
        for (0..140) |_| {
            game.step(none);
            turned = turned or runs(&game, fight_form_cyborg_saber.turns);
        }
        try t.expectEqual(1, count(&game, .boot));
        try t.expectEqual(level == 3, turned);
        try t.expectEqual(level == 3, game.mobs.hp[3] < 10_000);
        if (level == 2) {
            try t.expectEqual(2, count(&game, .ball));
            try t.expect(game.mobs.hp[1] < 10_000 and game.mobs.hp[2] < 10_000);
            const near = fixed.px(game.mobs.feet(0) - game.mobs.feet(2));
            try t.expect(@abs(near[0]) > 16);
        }
    }
}

test "saber: a big foe stands the boot, he takes it into the turn, who is behind it flies" {
    for (levels) |level| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 24, 0 }, .{ 52, 0 } });
        test_util.become(&game, 0, test_util.big);
        errdefer std.debug.print("level {d}\n", .{level});
        const before = game.mobs.feet(1)[0];
        try calls(&game, heavies[3], 1);
        try until(&game, none, fight_form_cyborg_saber.turns);
        while (count(&game, .rip) == 0 and game.player.mode == .attack) game.step(none);
        try t.expect(game.mobs.open(0) or game.mobs.state[0] == .stagger);
        try done(&game);
        try t.expect(game.mobs.hp[1] < 10_000);
        try t.expect(game.mobs.feet(1)[0] > before + 20 * fixed.one);
    }
}

test "saber: a blade that sticks in nobody boots nobody" {
    var game = armed(3, .right);
    try calls(&game, heavies[3], long_hold);
    while (game.player.mode == .attack) {
        try t.expect(!runs(&game, fight_form_cyborg_saber.turns));
        game.step(none);
    }
    try t.expectEqual(0, count(&game, .boot));
}

fn beside(game: *const Game) @Vector(2, i32) {
    return game.player.feet_middle() + @Vector(2, i32){ 9, 0 };
}

const Break = enum { hurt, hurt_buffered, change, roll, dies };

// what breaks into any tick of any move: nobody stays on the blade, he stands on the ground
test "saber: a hurt, one with a press waiting, a change back, a roll, its death: all is let go" {
    for (heavies) |move| for ([_]usize{ 1, long_hold }) |held| for (std.enums.values(Break)) |how| {
        for (0..12) |k| {
            var game = faced(3, .right, move, .crab, 22);
            errdefer std.debug.print("{t} held {d} {t} at {d}\n", .{ move, held, how, k });
            try calls(&game, move, held);
            wait(&game, none, 4 + k * 7);
            if (game.player.mode != .attack) continue;
            while (game.juice.hit_stop > 0) game.step(none);
            switch (how) {
                .hurt => hurt.take(game.make_scene(), 1, beside(&game)),
                .hurt_buffered => {
                    hurt.take(game.make_scene(), 1, beside(&game));
                    game.player.buffered = .light;
                },
                .roll => {
                    const cancel = game.player.spec().cancel_from;
                    if (cancel > game.player.spec().total()) continue;
                    for (0..2 * cancel) |tick| {
                        if (game.player.mode != .attack) break;
                        game.vitals.stamina = 25 * health.part;
                        game.step(if (tick % 2 == 0) test_util.press(.roll) else none);
                    }
                    if (game.player.mode == .attack) continue;
                    try t.expectEqual(.roll, game.player.mode);
                },
                .dies => game.mobs.state[0] = .down,
                .change => {
                    game.player.set_mode(.idle);
                    game.player.form = .human;
                },
            }
            while (game.juice.hit_stop > 0) game.step(none);
            wait(&game, none, 2);
            const saber = &game.runs.saber;
            try t.expectEqual(null, saber.leap.carried);
            try t.expectEqual(0, saber.stuck.count());
            // he himself goes on when it is the foe that ends
            if (how != .dies) try t.expectEqual(0, saber.lift);
            for (saber.smears) |smear| if (smear.live and smear.ended == null) {
                try t.expectEqual(game.player.move, smear.move);
            };
            wait(&game, none, 90);
            try t.expectEqual(0, saber.height(0, game.tick));
        }
    };
}

test "saber: a wall before him or behind him: every heavy ends, he is never in it" {
    for (heavies) |move| for ([_]i32{ 1, -1 }) |way| for ([_]bool{ false, true }) |foes| {
        var game = faced(3, .right, move, test_util.big, 22);
        if (!foes) game.mobs.n = 0;
        errdefer std.debug.print("{t} wall {d} foes {}\n", .{ move, way, foes });
        walls(&game, way * 40);
        try calls(&game, move, long_hold);
        for (0..400) |_| {
            if (game.player.mode != .attack) break;
            game.step(none);
            const feet = world_grid.Tiles.first_solid_in(&game.solid, game.player.feet());
            try t.expectEqual(null, feet);
        } else return error.NeverEnds;
    };
}

// a ledge and deep water are closed tiles as a wall is
test "saber: a closed tile beside the one on the blade: lifted, nailed, thrown, never in it" {
    for (levels) |level| for ([_]usize{ 1, long_hold }) |held| for ([_]i32{ 44, 60, -24 }) |px| {
        var game = armed(level, .right);
        test_wheel.placed(&game, .crab, 1, .{.{ 20, 0 }});
        errdefer std.debug.print("level {d} held {d} closed at {d}\n", .{ level, held, px });
        walls(&game, px);
        try calls(&game, heavies[1], held);
        var lifted = false;
        for (0..260) |_| {
            game.step(none);
            lifted = lifted or game.runs.saber.leap.carried != null;
            // its middle may touch the edge
            const edge = @Vector(2, i32){ if (px > 0) 2 else -2, 0 };
            const at = game_overworld.tile_index(fixed.px(game.mobs.feet(0)) - edge);
            try t.expect(!game.solid.isSet(at));
        }
        try t.expect(lifted and game.player.mode != .attack);
    };
}

test "saber: a respawn leaves nothing over" {
    for (heavies) |move| {
        var game = faced(3, .right, move, .crab, 22);
        try calls(&game, move, long_hold);
        wait(&game, none, 20);
        game.runs.saber.reset(test_util.context(&game));
        try t.expectEqual(0, count(&game, .bite) + count(&game, .last));
        try t.expect(!game.runs.saber.awake);
    }
    // each thing it can leave behind, alone
    for (std.enums.values(enum { spear, ball, toss, smear, pin })) |what| {
        const move = switch (what) {
            .spear, .smear => heavies[0],
            .toss, .pin => heavies[1],
            .ball => heavies[3],
        };
        const level: u2 = if (what == .toss) 1 else 2;
        var game = armed(level, .right);
        const two = .{ .{ 22, 0 }, .{ 90, 0 } };
        test_wheel.placed(&game, if (what == .pin) test_util.big else .crab, 2, two);
        errdefer std.debug.print("{t}\n", .{what});
        try calls(&game, move, 1);
        const saber = &game.runs.saber;
        for (0..200) |_| {
            if (leaves(saber, what)) break;
            game.step(none);
        } else return error.NeverThere;
        saber.reset(test_util.context(&game));
        try t.expect(!leaves(saber, what));
    }
}

fn leaves(saber: *const Saber, what: anytype) bool {
    switch (what) {
        .spear => for (saber.splinters.spears) |one| if (one.live) return true,
        .ball => return saber.row.ball != null,
        .toss => for (saber.tosses.list) |one| if (one.live) return true,
        .smear => for (saber.smears) |one| if (one.live and one.ended != null) return true,
        .pin => return saber.pins.feet.count() > 0,
    }
    return false;
}

test "saber: whom it threw does him no harm as they come down" {
    for (heavies) |move| for (levels) |level| for ([_]usize{ 1, long_hold }) |held| {
        var game = faced(level, .right, move, .crab, 22);
        errdefer std.debug.print("{t} level {d} held {d}\n", .{ move, level, held });
        const hearts = game.vitals.health;
        try calls(&game, move, held);
        try done(&game);
        try t.expectEqual(hearts, game.vitals.health);
    };
}

test "saber: every kind of foe before every heavy: he ends on his feet, none hangs on" {
    for (std.enums.values(@TypeOf(@as(Game, undefined).mobs.kind[0]))) |kind| for (heavies) |move| {
        var game = faced(3, .right, move, kind, 24);
        errdefer std.debug.print("{t} {t}\n", .{ kind, move });
        try calls(&game, move, long_hold);
        for (0..400) |_| {
            if (game.player.mode != .attack) break;
            game.step(none);
            // what it does by itself in this tick is seen in the next one
            const mob = game.runs.saber.leap.carried;
            const slips = mob != null and !game.mobs.reeling(mob.?);
            if (slips and game.juice.hit_stop == 0) {
                game.step(none);
                try t.expectEqual(null, game.runs.saber.leap.carried);
            }
        } else return error.NeverEnds;
        wait(&game, none, 60);
        try t.expectEqual(0, game.runs.saber.stuck.count());
        try t.expectEqual(0, game.runs.saber.height(0, game.tick));
    };
}

test "saber: one smear a cut, fed by its bites, let go by the last; its sweep is known" {
    var game = armed(3, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 21, 0 }});
    game.step(light);
    var most: usize = 0;
    while (runs(&game, .light1)) {
        game.step(none);
        var live: usize = 0;
        for (game.runs.saber.smears) |smear| live += @intFromBool(smear.live);
        most = @max(most, live);
    }
    try t.expectEqual(1, most);
    const smear = game.runs.saber.smears[0];
    try t.expectEqual(bite_ticks.chop[2].len, smear.fed);
    try t.expect(smear.ended.? > smear.born and smear.ended.? == smear.bitten);
    try t.expectEqual(bite_ticks.chop[2][3], smear.tick);
}

test "saber: a heavy held on wakes no light until it is let go and cuts" {
    var game = faced(1, .right, fight_form_cyborg_saber.cleaves, .crab, 24);
    for (0..60) |_| {
        game.step(.initOne(.heavy));
        for (&game.runs.saber.smears) |*smear| {
            if (smear.live) try t.expect(smear.move == fight_form_cyborg_saber.sinks);
        }
    }
    try done(&game);
    var cuts: usize = 0;
    for (&game.runs.saber.smears) |*smear| {
        cuts += @intFromBool(smear.live and smear.move == fight_form_cyborg_saber.cleaves);
    }
    try t.expectEqual(1, cuts);
}

test "saber: held on he stays drawn back, no picture of the swing; the blade grows by the notches" {
    const player_look = @import("../../player/look.zig");
    for (heavies) |move| {
        var game = armed(2, .right);
        if (move == fight_form_cyborg_saber.winds) dashes(&game);
        if (move == fight_form_cyborg_saber.rises) {
            game.player.mode = .attack;
            game.player.move = .light3;
            game.player.mode_ticks = game.player.spec().chain_from;
        }
        const down = if (move == fight_form_cyborg_saber.hews)
            heavy.unionWith(towards(.right))
        else
            heavy;
        errdefer std.debug.print("{t} {t} {d}\n", .{
            move, game.player.move, game.player.mode_ticks,
        });
        var cells: [4]u32 = undefined;
        var n: usize = 0;
        var grown: [bite_ticks.full_notch + 1]bool = @splat(false);
        for (0..long_hold) |_| {
            game.step(down);
            const cell = player_look.sprite_at(&game.player, 0).cell;
            grown[Saber.notch_now(&game.player)] = true;
            if (std.mem.indexOfScalar(u32, cells[0..n], cell) == null) {
                cells[n] = cell;
                n += 1;
            }
        }
        try t.expect(n <= @as(usize, if (move == fight_form_cyborg_saber.cleaves) 2 else 1));
        try t.expectEqual(@as(@TypeOf(grown), @splat(true)), grown);
        try done(&game);
        try t.expectEqual(.none, game.player.arms.stance);
    }
}

test "saber: another form's heavy goes by the same moves: no notch, no light of his" {
    for ([_]combat.Move{
        fight_form_cyborg_saber.sinks, fight_form_cyborg_saber.crouches,
        fight_form_cyborg_saber.coils, fight_form_cyborg_saber.twists,
    }) |move| {
        var game = armed(3, .right);
        game.player.mode = .attack;
        game.player.move = move;
        game.player.mode_ticks = long_hold;
        try t.expect(Saber.held_for(&game.player) != null);
        game.player.form = .pirate;
        try t.expectEqual(null, Saber.held_for(&game.player));
    }
}

test "saber: laid open, a foe is run through and stays down" {
    var game = armed(1, .right);
    test_wheel.placed(&game, .crab, 1, .{.{ 20, 0 }});
    game.mobs.state[0] = .open;
    game.mobs.timer[0] = 90;
    game.step(light);
    try t.expectEqual(.riposte, game.player.move);
    const full = game.mobs.hp[0];
    wait(&game, light, 60);
    try t.expect(full - game.mobs.hp[0] > 40);
    try t.expect(!runs(&game, fight_form_cyborg_saber.saws) or game.player.mode_ticks < 40);
}

test "saber: a wall a tile thick keeps whom it hides from every cut, thrown or booted" {
    for (levels) |level| for (heavies ++ [_]combat.Move{.light1}) |move| for (dirs) |dir| {
        for ([_]bool{ true, false }) |walled| {
            const off: i32 = 24;
            var game = faced(level, dir, move, .crab, off);
            errdefer std.debug.print("level {d} {t} {t} {}\n", .{ level, move, dir, walled });
            const way = dir.way();
            const him = fixed.px(game.player.feet_middle());
            const tile = @divFloor(him, @as(@Vector(2, i32), @splat(16)));
            // all across his way the next row of tiles
            if (walled) for (0..5) |k| {
                const aside: i32 = @as(i32, @intCast(k)) - 2;
                const across = @Vector(2, i32){ way[1] * aside, way[0] * aside };
                const at = (tile + way + across) * @as(@Vector(2, i32), @splat(16));
                game.solid.set(game_overworld.tile_index(at + @as(@Vector(2, i32), @splat(8))));
            };
            // close behind it
            const near = him + way * @as(@Vector(2, i32), @splat(off + 4));
            game.mobs.pos[0] += fixed.from_px(near) - game.mobs.feet(0);
            const full_hp = game.mobs.hp[0];
            if (move == .light1) wait(&game, light, 60) else try calls(&game, move, long_hold);
            for (0..200) |_| game.step(none);
            if (walled) try t.expectEqual(full_hp, game.mobs.hp[0]);
            const met = game.mobs.hp[0] < full_hp or !game.mobs.alive(0);
            if (!walled and move != .light1) try t.expect(met);
        }
    };
}

test "saber: the bag open while a key is held is no key let go" {
    const holds = [_]combat.Move{
        fight_form_cyborg_saber.sinks, fight_form_cyborg_saber.crouches,
        fight_form_cyborg_saber.coils, fight_form_cyborg_saber.twists,
        fight_form_cyborg_saber.saws,
    };
    for (holds, 0..) |held, k| {
        var game = armed(3, .right);
        errdefer std.debug.print("{t}\n", .{held});
        const key = if (k == 4) light else heavy;
        if (k < 4) {
            var down = heavy;
            if (k == 3) down = heavy.unionWith(towards(.right));
            if (k == 2) dashes(&game);
            if (k == 1) {
                game.player.mode = .attack;
                game.player.move = .light3;
                game.player.mode_ticks = game.player.spec().chain_from;
            }
            game.step(down);
        }
        for (0..80) |_| if (!runs(&game, held)) game.step(key);
        try t.expect(runs(&game, held));
        game.step(key.unionWith(test_util.press(.bag)));
        for (0..8) |_| {
            game.step(key);
            try t.expect(game.player.hold and runs(&game, held));
        }
    }
}

test "saber: a light leaves a big one at its own, one thrown into it costs it no poise" {
    var game = armed(3, .right);
    test_wheel.placed(&game, test_util.big, 1, .{.{ 20, 0 }});
    game.mobs.state[0] = .windup;
    game.mobs.timer[0] = 90;
    game.mobs.poise[0] = 200;
    game.step(light);
    for (0..40) |_| {
        game.step(none);
        try t.expectEqual(.windup, game.mobs.state[0]);
    }
    try t.expect(count(&game, .last) == 1);

    // his boot sends a small one into the big one behind it, no harm meant for that
    game = armed(1, .right);
    const feet = fixed.px(game.player.feet_middle()) - @Vector(2, i32){ 16, 23 };
    test_util.arena(
        &game,
        &.{ .{ feet[0] + 20, feet[1] }, .{ feet[0] + 66, feet[1] } },
        &.{ .crab, test_util.big },
    );
    for (0..2) |i| {
        game.mobs.hp[i] = 10_000;
        test_util.still(&game, i);
    }
    game.mobs.poise[1] = 200;
    const context: Context = .of(game.make_scene(), &game.runs.knocks);
    game.runs.saber.awake = true;
    biting.throw(&game.runs.saber, context, 0, .{ .px = 58, .up = 11, .ticks = 32 });
    for (0..40) |_| {
        game.step(none);
        try t.expectEqual(200, game.mobs.poise[1]);
        try t.expect(game.mobs.state[1] != .open and game.mobs.state[1] != .flipped);
    }
}
