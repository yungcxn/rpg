//! the punch driven through the real game: the ram by stage, its waves, the counter, its sounds

const std = @import("std");
const recipe = @import("recipe");
const Held = @import("engine:audio/Held.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const Game = @import("../../Game.zig");
const Punch = @import("Punch.zig");
const punch_grit = @import("../../art/form/cyborg/punch/grit.zig");
const palette = @import("palette");
const fixed = @import("engine:fixed.zig");
const input_control = @import("../../input/control.zig");
const load = @import("../../fight/form/cyborg/load.zig");
const stance = @import("../../art/form/cyborg/punch/stance.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const test_util = @import("../test_util.zig");
const t = std.testing;

const Foe = struct { ahead: i32, kind: entity_mob.Kind = .crab };

// him on open ground with the punch at `level`, still foes that far ahead of him
fn start(level: u2, comptime foes: []const Foe) Game {
    var game: Game = Game.init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.tools.insert(.overdrive_punch);
    game.skilltree.set_blade_level(.punch, level);
    game.player.arms.held = .punch;
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    game.player.dir = .right;
    var homes: [foes.len][2]i32 = undefined;
    var kinds: [foes.len]entity_mob.Kind = undefined;
    for (foes, &homes, &kinds) |one, *home, *kind| {
        const px = fixed.px(at);
        home.* = .{ px[0] + one.ahead - 8, px[1] - 12 };
        kind.* = one.kind;
    }
    test_util.arena(&game, &homes, &kinds);
    for (0..foes.len) |i| test_util.still(&game, i);
    return game;
}

fn run(game: *Game, action: ?input_control.Action, ticks: usize) void {
    for (0..ticks) |_| {
        for (0..game.mobs.n) |i| if (game.mobs.state[i] == .patrol) test_util.still(game, i);
        game.step(if (action) |own| .initOne(own) else .empty);
    }
}

fn let_go_at(game: *Game, stage: u3) void {
    run(game, .attack, if (stage == 0) 2 else load.at[stage - 1] + 1);
    run(game, null, 1);
}

fn live_waves(game: *const Game) usize {
    var n: usize = 0;
    for (&game.runs.punch.waves) |*wave| n += @intFromBool(wave.live);
    return n;
}

fn breath(game: *const Game, i: usize) u16 {
    return game.statuses.breath.left[@backingInt(Status.Carrier.mob(i))];
}

fn lift(game: *Game, i: usize, ticks: u16) void {
    game.mobs.state[i] = .windup;
    game.mobs.timer[i] = @intCast(ticks);
}

test "punch: a stage hits once more than its number and sends as many waves, more harm each" {
    inline for (.{ .crab, .banger }) |kind| {
        var before: u32 = 0;
        for (0..load.stages + 1) |stage| {
            var game = start(3, &.{.{ .ahead = 24, .kind = kind }});
            game.mobs.hp[0] = 60000;
            let_go_at(&game, @intCast(stage));
            var hits: usize = 0;
            var most: usize = 0;
            var harm: u32 = 0;
            for (0..stance.rows[stage].end * stance.frame_ticks) |_| {
                const old = game.mobs.hp[0];
                run(&game, null, 1);
                const taken = old - game.mobs.hp[0];
                harm += taken;
                hits += @intFromBool(taken > 0);
                most = @max(most, live_waves(&game));
            }
            try t.expectEqual(stage, most);
            try t.expect(hits >= stage + 1 or stage == 0 and hits == 2);
            try t.expect(harm > before);
            before = harm;
        }
    }
}

test "punch: a wave runs on and hits a crab the fist can not reach; a small foe flies far" {
    var game = start(1, &.{ .{ .ahead = 24 }, .{ .ahead = 74 } });
    for (0..2) |i| game.mobs.hp[i] = 60000;
    const stood = game.mobs.middle(0)[0];
    let_go_at(&game, 1);
    run(&game, null, 60);
    try t.expect(game.mobs.hp[1] < 60000);
    try t.expect(game.mobs.middle(0)[0] - stood > fixed.sub(15));
}

test "punch: into a lifted weapon it takes a second a level and the blow never comes, else one" {
    inline for (.{ .crab, .banger }) |kind| for (1..4) |level| {
        var game = start(@intCast(level), &.{.{ .ahead = 24, .kind = kind }});
        game.mobs.hp[0] = 60000;
        const whole = game.vitals.health;
        lift(&game, 0, 18);
        run(&game, .heavy, 1);
        run(&game, null, 15);
        const left = breath(&game, 0);
        try t.expect(left > level * 60 - 6 and left <= level * 60);
        for (0..level * 60 - 6) |_| {
            run(&game, null, 1);
            try t.expect(game.mobs.state[0] != .windup and game.mobs.state[0] != .lunge);
        }
        try t.expectEqual(whole, game.vitals.health);

        var early = start(@intCast(level), &.{.{ .ahead = 24, .kind = kind }});
        early.mobs.hp[0] = 60000;
        run(&early, .heavy, 1);
        run(&early, null, 15);
        try t.expect(breath(&early, 0) > 0 and breath(&early, 0) <= 60);
        try t.expect(early.mobs.hp[0] > game.mobs.hp[0]);
    };
}

test "punch: a press 14 ticks after the claw lifts still wins" {
    var game = start(3, &.{.{ .ahead = 24 }});
    game.mobs.hp[0] = 60000;
    const whole = game.vitals.health;
    lift(&game, 0, 20);
    run(&game, null, 14);
    run(&game, .heavy, 1);
    run(&game, null, 16);
    try t.expect(breath(&game, 0) > 120);
    try t.expectEqual(whole, game.vitals.health);
}

test "punch: the third level's gust takes a breath of who stands behind" {
    for (2..4) |level| {
        var game = start(@intCast(level), &.{ .{ .ahead = 24 }, .{ .ahead = 56 } });
        for (0..2) |i| game.mobs.hp[i] = 60000;
        lift(&game, 0, 18);
        run(&game, .heavy, 1);
        run(&game, null, 15);
        try t.expectEqual(level == 3, breath(&game, 1) > 0);
    }
}

test "under the raised fist he walks on every way, whole, and a tap never shows it" {
    const player_look = @import("../../player/look.zig");
    const arm_band = @import("../../art/form/cyborg/arm_band.zig");
    const ways = [_]input_control.Action{ .right, .left, .up, .down };
    for (ways) |way| {
        var game = start(3, &.{});
        run(&game, .attack, load.shown_from - 1);
        try t.expect(player_look.loading(&game.player) == null);
        run(&game, .attack, 1);
        try t.expectEqual(arm_band.cell, player_look.strip(&game.player).w);
        var frames: std.StaticBitSet(8) = .empty;
        for (0..60) |_| {
            game.step(.initMany(&.{ .attack, way }));
            try t.expect(player_look.loading(&game.player) != null);
            try t.expectEqual(way == .left, player_look.strip(&game.player).flip);
            frames.set(player_look.frame(&game.player));
        }
        try t.expectEqual(@as(usize, 8), frames.count());
    }
}

const Heard = std.EnumSet(recipe.Id);
const own_name = "cyborg_punch_";

// `run`, and every sound of it, the held ones too
fn hear(game: *Game, action: ?input_control.Action, ticks: usize, heard: *Heard) void {
    for (0..ticks) |_| {
        run(game, action, 1);
        for (game.sounds.slice()) |entry| heard.insert(entry.sound);
        for (game.sounds.held) |want| for ([_]u16{ want.head, want.loop }) |clip| {
            if (std.enums.fromInt(recipe.Id, clip)) |sound| heard.insert(sound);
        };
    }
}

fn whole_ram(game: *Game, stage: u3, heard: *Heard) void {
    hear(game, .attack, if (stage == 0) 2 else load.at[stage - 1] + 1, heard);
    hear(game, null, 110, heard);
}

const Fight = enum { stands, falls, air, counter, early };

fn fight(level: u2, stage: u3, how: Fight, heard: *Heard) void {
    var game = switch (how) {
        .stands => start(level, &.{ .{ .ahead = 24, .kind = .banger }, .{ .ahead = 84 } }),
        .falls, .counter, .early => start(level, &.{ .{ .ahead = 24 }, .{ .ahead = 56 } }),
        .air => start(level, &.{}),
    };
    const foes = game.mobs;
    const feet = game.player.feet_middle();
    // twice each, they stand before him again: a blow's takes go in turn
    for (0..2) |_| {
        game.mobs = foes;
        test_util.feet_at(&game, feet);
        for (0..game.mobs.n) |i| {
            game.mobs.hp[i] = 60000;
            if (how == .falls) game.mobs.shield[i].heat();
        }
        game.vitals.stamina = 200;
        switch (how) {
            .stands, .falls, .air => whole_ram(&game, stage, heard),
            .counter, .early => {
                if (how == .counter) lift(&game, 0, 18);
                hear(&game, .heavy, 1, heard);
                hear(&game, null, 40, heard);
                hear(&game, null, 160, heard);
            },
        }
    }
}

// the stage a sound needs: a level that does not open it never plays it
const stage_of_sound = std.StaticStringMap(u3).initComptime(.{
    .{ "let2", 2 }, .{ "let3", 3 }, .{ "let4", 4 },  .{ "let5", 5 }, .{ "hit2", 2 }, .{ "hit3", 3 },
    .{ "hit4", 4 }, .{ "hit5", 5 }, .{ "shell", 3 }, .{ "ride", 5 }, .{ "toss", 5 },
});

test "each sound of the punch is heard in its fights, a level its own ones only" {
    var missing: usize = 0;
    var all: Heard = .empty;
    for (1..4) |n| {
        const level: u2 = @intCast(n);
        var heard: Heard = .empty;
        for (0..load.cap(level) + 1) |stage| for ([_]Fight{ .stands, .falls, .air }) |how| {
            fight(level, @intCast(stage), how, &heard);
        };
        for ([_]Fight{ .counter, .early }) |how| fight(level, 0, how, &heard);
        all.setUnion(heard);
        for (std.enums.values(recipe.Id)) |sound| {
            const label, const own_level = named(sound) orelse continue;
            const needs = stage_of_sound.get(label) orelse 0;
            const plays = own_level == level and needs <= load.cap(level);
            if (plays == heard.contains(sound)) continue;
            const fault = if (plays) "never" else "has";
            std.debug.print("level {d} {s}: {t}\n", .{ level, fault, sound });
            missing += 1;
        }
    }
    for (1..load.stages + 1) |stage| for ([_][]const u8{ "", "_hold" }) |held| {
        var name: [40]u8 = undefined;
        const id = try std.fmt.bufPrint(&name, own_name ++ "load{d}{s}", .{ stage, held });
        try t.expect(all.contains(std.meta.stringToEnum(recipe.Id, id).?));
    };
    try t.expectEqual(0, missing);
}

// "hit2" and 3 of cyborg_punch_hit2_3_b; null: no sound of a level
fn named(sound: recipe.Id) ?struct { []const u8, u8 } {
    const name = @tagName(sound);
    if (!std.mem.startsWith(u8, name, own_name)) return null;
    const rest = std.mem.trimEnd(u8, name[own_name.len..], "_b");
    const cut = std.mem.findScalarLast(u8, rest, '_') orelse return null;
    if (cut + 2 != rest.len or !std.ascii.isDigit(rest[cut + 1])) return null;
    return .{ rest[0..cut], rest[cut + 1] - '0' };
}

fn punch_sounds(game: *const Game) usize {
    var n: usize = 0;
    for (game.sounds.slice()) |entry| {
        n += @intFromBool(std.mem.startsWith(u8, @tagName(entry.sound), own_name));
    }
    return n;
}

test "punch: a stroke through three foes is one sound on its contact tick, turned down" {
    var game = start(3, &.{ .{ .ahead = 20 }, .{ .ahead = 24 }, .{ .ahead = 26 } });
    for (0..3) |i| game.mobs.hp[i] = 60000;
    let_go_at(&game, 5);
    try t.expect(game.sounds.contains(.cyborg_punch_let5_3));
    var strokes: usize = 0;
    for (0..stance.rows[5].end * stance.frame_ticks) |_| {
        const before = game.mobs.hp[0];
        run(&game, null, 1);
        for (game.sounds.slice()) |entry| if (named(entry.sound) != null) {
            try t.expect(entry.gain < Mixer.full / 2);
        };
        if (game.mobs.hp[0] == before or game.sounds.len == 0) continue;
        try t.expectEqual(1, punch_sounds(&game));
        strokes += 1;
    }
    try t.expectEqual(stance.rows[5].hits.len, strokes);
}

test "punch: the engine turns over as the fist goes up, and the let go cuts it on its tick" {
    for (0..load.stages + 1) |stage| {
        var game = start(3, &.{});
        run(&game, .attack, load.shown_from - 1);
        try t.expectEqual(Held.silent, game.sounds.held);
        run(&game, .attack, 1);
        try t.expectEqual(@backingInt(recipe.Id.cyborg_punch_lift_3), game.sounds.held[0].head);
        try t.expectEqual(Held.none, game.sounds.held[0].loop);
        if (stage > 0) run(&game, .attack, load.at[stage - 1] - load.shown_from);
        try t.expectEqual(stage, game.sounds.held[0].take);
        try t.expectEqual(stage > 0, game.sounds.held[0].loop != Held.none);
        run(&game, null, 1);
        try t.expectEqual(Held.silent, game.sounds.held);
        const lets = [_]recipe.Id{
            .cyborg_punch_let_3,  .cyborg_punch_let1_3, .cyborg_punch_let2_3,
            .cyborg_punch_let3_3, .cyborg_punch_let4_3, .cyborg_punch_let5_3,
        };
        try t.expect(game.sounds.contains(lets[stage]));
    }
}

test "punch: the breath goes out after the counter, then it pants, its own blow falls flat" {
    const words = [_]recipe.Id{
        .cyborg_punch_swing_3, .cyborg_punch_hit_great_3, .cyborg_punch_gust_3,
        .cyborg_punch_gasp_3,  .cyborg_punch_hit2_3_b,    .cyborg_punch_pant_3,
        .cyborg_punch_flop_3,
    };
    // the banger holds its hammer up through the blow: no flop then, nor does it lift it again
    inline for (.{ .crab, .banger }) |kind| {
        const behind: Foe = .{ .ahead = 56, .kind = .banger };
        var game = start(3, &.{ .{ .ahead = 24, .kind = kind }, behind });
        for (0..2) |i| game.mobs.hp[i] = 60000;
        lift(&game, 0, 18);
        run(&game, .heavy, 1);
        var first: [words.len]usize = @splat(0);
        for (1..180) |tick| {
            run(&game, null, 1);
            for (words, &first) |word, *at| {
                if (at.* == 0 and game.sounds.contains(word)) at.* = tick;
            }
            // the frame the wisps leave it (view/form/cyborg/wisps.zig)
            if (game.sounds.contains(.cyborg_punch_pant_3)) {
                try t.expectEqual(0, breath(&game, 0) % 30);
            }
        }
        try t.expectEqual(stance.gut.dive * stance.frame_ticks, first[0]);
        try t.expectEqual(stance.gut.hit * stance.frame_ticks, first[1]);
        for (first[0..5], first[1..6]) |a, b| try t.expect(a < b);
        try t.expect(if (kind == .crab) first[6] > first[4] else first[6] == 0);
    }
}

// the middle height of a shell as it is drawn, its shade left out
const Middle = struct {
    sum: f64 = 0,
    px: f64 = 0,

    pub fn put(self: *Middle, _: f64, y: f64, color: palette.Color) void {
        if (color == .wine) return;
        self.sum += y;
        self.px += 1;
    }
};

// px over the ground the frame shows it
fn drawn_up(mark: *const Punch.Mark, frame: usize) f64 {
    var middle: Middle = .{};
    const at = [2]f64{ mark.at[0] - 8, mark.at[1] - 3 };
    punch_grit.shell(&middle, at, mark.floor, frame - 3, mark.nth);
    return mark.floor - middle.sum / middle.px;
}

test "punch: a hot shell is heard on the frame it is drawn down" {
    var game = start(2, &.{});
    let_go_at(&game, 3);
    var landed: usize = 0;
    var heard: usize = 0;
    for (0..100) |_| {
        run(&game, null, 1);
        heard += @intFromBool(game.sounds.contains(.cyborg_punch_shell_2));
        for (&game.runs.punch.marks) |*mark| {
            const ticks = game.tick -% mark.tick;
            if (!mark.live or mark.last or ticks != Punch.shell_lands(mark) * 2) continue;
            const frame = ticks / stance.frame_ticks;
            try t.expect(game.sounds.contains(.cyborg_punch_shell_2));
            try t.expect(drawn_up(mark, frame) < 1 and drawn_up(mark, frame - 2) > 2);
            landed += 1;
        }
    }
    try t.expectEqual(3, landed);
    try t.expectEqual(3, heard);
}
