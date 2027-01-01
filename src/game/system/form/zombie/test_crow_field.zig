//! tests: the field of crows lets the zombie by from both sides, and drives off who has a heart

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Kind = @import("../../../entity/mob.zig").Kind;
const Form = @import("../../../fight/form.zig").Id;
const shambles = @import("../../../overworld/things/shambles.zig");
const world_grid = @import("../../../world/grid.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const test_heard = @import("../../weapon/test_heard.zig");
const CrowField = @import("CrowField.zig");

const t = std.testing;
const box = shambles.way.box;
const north = test_util.press(.up);
const south = test_util.press(.down);

// px off its foot that the middle of his feet stands on
fn stands(form: Form, off: [2]i32) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.step(.empty);
    game.player.form = form;
    moved(&game, off);
    game.player.dir = if (off[1] > 0) .up else .down;
    return game;
}

fn moved(game: *Game, off: [2]i32) void {
    const at = [2]i32{ CrowField.foot[0] + off[0], CrowField.foot[1] + off[1] };
    test_util.feet_at(game, fixed.from_px(at));
}

fn down_of(game: *const Game) i32 {
    return fixed.px(game.player.feet_middle())[1] - CrowField.foot[1];
}

fn is_shut(game: *const Game) bool {
    return world_grid.Tiles.first_solid_in(&game.solid, box) != null;
}

fn all_home(game: *const Game) bool {
    for (&game.crow_field.birds) |*bird| {
        if (bird.act != .sits or bird.aside != 0) return false;
    }
    return true;
}

test "they look at the zombie, make room, let him by either way and close up behind him" {
    for (0..12) |way| {
        const from: i32 = if (way % 2 == 0) 70 else -60;
        const across = ([_]i32{ 0, -32, 30 })[way / 2 % 3];
        const lurches = way >= 6;
        var game = stands(.zombie, .{ across, from });
        const side = std.math.sign(from);
        const keys = if (from > 0) north else south;
        var rode = false;
        for (0..900) |tick| {
            var pressed = keys;
            if (lurches and tick % 90 == 4) pressed.insert(.roll);
            game.vitals.form_time = 60_000;
            game.step(pressed);
            try t.expect(game.crow_field.phase != .drives);
            rode = rode or game.crow_field.birds[CrowField.rider].act == .rides;
            if (down_of(&game) * side < -84) break;
        } else return error.NeverThrough;
        errdefer std.debug.print("from {d},{d} lurches {}\n", .{ across, from, lurches });
        try t.expect(rode or lurches);
        for (0..90) |_| game.step(.empty);
        try t.expect(is_shut(&game) and all_home(&game));
    }
}

test "no heart gets by from either side, walking, dashing or striking: he is out and free again" {
    for (std.enums.values(Form)) |form| for ([_]i32{ 60, -50 }) |from| {
        if (form == .zombie) continue;
        var game = stands(form, .{ 0, from });
        const keys = if (from > 0) north else south;
        var drives: usize = 0;
        var was = game.crow_field.phase;
        for (0..600) |tick| {
            var pressed = keys;
            if (tick > 60 and tick % 40 == 0) pressed.insert(.roll);
            if (tick > 60 and tick % 40 == 20) pressed.insert(.attack);
            if (tick > 60 and tick % 70 == 35) pressed.insert(.heavy);
            game.vitals.form_time = 60_000;
            game.vitals.stamina = game.skilltree.max_health;
            game.step(pressed);
            errdefer std.debug.print("{t} got to {d}\n", .{ form, down_of(&game) });
            try t.expect(down_of(&game) * std.math.sign(from) > 0);
            try t.expect(is_shut(&game));
            const phase = game.crow_field.phase;
            drives += @intFromBool(phase == .drives and was != .drives);
            if (was == .drives and phase == .settles) {
                try t.expect(game.player.grip == null);
                const at = down_of(&game);
                try t.expect(if (from > 0) at >= 44 else at <= -28);
            }
            was = phase;
        }
        errdefer std.debug.print("{t} from {d}: driven {d} times\n", .{ form, from, drives });
        try t.expect(drives > 1);
        for (0..200) |_| game.step(if (from > 0) south else north);
        for (0..60) |_| game.step(.empty);
        try t.expect(all_home(&game));
    };
}

test "changed back among them he is driven out, then it is shut to him" {
    var game = stands(.zombie, .{ 0, 60 });
    for (0..400) |_| {
        game.vitals.form_time = 60_000;
        game.step(north);
        if (down_of(&game) < -9) break;
    }
    game.player.form = .human;
    for (0..140) |_| game.step(.empty);
    try t.expect(down_of(&game) < -24 and is_shut(&game));
    try t.expect(game.player.grip == null);
    for (0..240) |_| game.step(south);
    try t.expect(down_of(&game) < 0 and is_shut(&game));
}

test "gone in the middle of it, a card's way back: nobody holds him, they sit again" {
    var game = stands(.human, .{ 0, 50 });
    for (0..200) |_| {
        game.step(north);
        if (game.crow_field.phase == .drives and game.crow_field.age > 30) break;
    }
    try t.expect(game.player.grip != null);
    moved(&game, .{ 0, 600 });
    game.step(.empty);
    try t.expect(game.player.grip == null);
    try t.expect(all_home(&game) and is_shut(&game));
}

test "it never closes on a mob" {
    var game = stands(.zombie, .{ 0, 34 });
    for (0..120) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    test_util.arena(&game, &.{.{ CrowField.foot[0] - 8, CrowField.foot[1] - 24 }}, &.{.grazer});
    test_util.still(&game, 0);
    moved(&game, .{ 0, 130 });
    for (0..80) |_| game.step(.empty);
    try t.expect(!is_shut(&game));
    game.mobs.n = 0;
    for (0..2) |_| game.step(.empty);
    try t.expect(is_shut(&game));
}

test "there is no way round it to the butcher" {
    var game = stands(.human, .{ 0, 90 });
    const outside = [2]i32{ @divFloor(box[0], 16) + 3, @divFloor(box[1], 16) + 3 };
    const clearing = [2]i32{ 270, 219 };
    try t.expect(is_shut(&game));
    try t.expect(!try test_util.goes_round(&game.solid, outside, clearing));
    shambles.way.close(&game.solid, false);
    try t.expect(try test_util.goes_round(&game.solid, outside, clearing));
}

const Log = test_heard.Log("crow_field");

// until he is as far down as `to`, or up
fn walks(log: *Log, game: *Game, to: i32) !void {
    for (0..900) |_| {
        const off = to - down_of(game);
        if (off == 0) return;
        game.vitals.form_time = 60_000;
        try log.run(game, if (off < 0) north else south, 1);
    }
    return error.NeverThere;
}

test "one asks who comes, they shout him down; he stands before them and is not asked again" {
    var game = stands(.human, .{ 0, 70 });
    var log: Log = .{};
    try walks(&log, &game, 40);
    try log.is(&.{"looks"});
    for (0..60) |_| {
        try log.run(&game, north, 1);
        if (game.crow_field.phase == .drives) break;
    }
    try log.run(&game, .empty, 400);
    try log.is(&.{
        "looks", "rises_great", "wall", "turned", "lets", "lands1", "lands2", "lands2", "calm",
    });
}

test "who walks to and fro before them is asked once, who comes back later again" {
    var game = stands(.human, .{ 0, 70 });
    var log: Log = .{};
    for (0..4) |_| {
        try walks(&log, &game, 42);
        try walks(&log, &game, 62);
    }
    try log.is(&.{"looks"});
    try log.run(&game, .empty, 400);
    try walks(&log, &game, 42);
    try log.is(&.{ "looks", "looks" });
}

test "to the zombie nobody shouts: they make room, one rides along and leaves him behind it" {
    var game = stands(.zombie, .{ 0, 70 });
    var log: Log = .{};
    try walks(&log, &game, -84);
    try log.run(&game, .empty, 90);
    for ([_][]const u8{ "rises_great", "wall", "turned", "lets", "calm" }) |never| {
        try t.expectEqual(0, log.count(never));
    }
    for ([_][]const u8{
        "looks", "aside", "up", "rides", "near", "leaves", "lands1", "shut",
    }) |once| {
        errdefer std.debug.print("{s}\n", .{once});
        try t.expectEqual(1, log.count(once));
    }
    try t.expect(log.count("hop") > 0);
}

test "a rider that is thrown off says so once" {
    var game = stands(.zombie, .{ 0, 70 });
    var log: Log = .{};
    for (0..600) |_| {
        game.vitals.form_time = 60_000;
        try log.run(&game, north, 1);
        if (game.crow_field.birds[CrowField.rider].act == .rides) break;
    }
    try log.run(&game, test_util.press(.attack), 1);
    for (0..30) |_| {
        game.vitals.form_time = 60_000;
        try log.run(&game, .empty, 1);
    }
    try t.expectEqual(1, log.count("leaves"));
}

test "the butcher strikes at the zombie only once the crows closed up behind him" {
    const butcher = std.mem.findScalar(Kind, &(Game.init()).mobs.kind, .butcher).?;
    const west = test_util.press(.left);
    const through = -70;
    // each walk meets him elsewhere on his round
    for (0..12) |walk| {
        var game = Game.init();
        for (0..walk * 139) |_| game.step(.empty);
        game.player.form = .zombie;
        moved(&game, .{ 0, 70 });
        for (0..900) |_| {
            game.vitals.form_time = 60_000;
            game.step(if (down_of(&game) > through) north else west);
            if (!is_shut(&game)) try t.expectEqual(.patrol, game.mobs.state[butcher]);
            if (game.mobs.state[butcher] == .windup) break;
        } else return error.NeverMet;
        try t.expect(is_shut(&game));
        try t.expect(game.crow_field.birds[CrowField.rider].act != .rides);
    }
}
