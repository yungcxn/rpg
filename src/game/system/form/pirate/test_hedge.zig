//! tests: the hedge throws a man, parts for the pirate, is a wall from behind; nothing else gets by

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Form = @import("../../../fight/form.zig").Id;
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Actions = @import("../../../input/control.zig").Actions;
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const isle = @import("../../../overworld/things/isle.zig");
const Game = @import("../../../Game.zig");
const test_util = @import("../../test_util.zig");
const Hedge = @import("Hedge.zig");

const t = std.testing;
const frame_ticks = 2;
const box = isle.way.box;
const north = test_util.press(.up);
const south = test_util.press(.down);

// px off the hedge's foot that the middle of his feet stands on
fn stands(form: Form, down: i32, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.step(.empty);
    game.player.form = form;
    test_util.feet_at(&game, fixed.from_px(.{ Hedge.foot[0], Hedge.foot[1] + down }));
    game.player.dir = dir;
    return game;
}

fn off(game: *const Game) i32 {
    return fixed.px(game.player.feet_middle())[1] - Hedge.foot[1];
}

fn is_shut(game: *const Game) bool {
    return world_grid.Tiles.first_solid_in(&game.solid, box) != null;
}

fn until(game: *Game, phase: Hedge.Phase, keys: Actions) !void {
    for (0..400) |_| {
        if (game.hedge.phase == phase) return;
        game.step(keys);
    }
    std.debug.print("never {t}, still {t} at {d}\n", .{ phase, game.hedge.phase, off(game) });
    return error.NeverCame;
}

fn heard(game: *const Game, sound: recipe.Id) bool {
    for (game.sounds.slice()) |entry| if (entry.sound == sound) return true;
    return false;
}

test "a man who comes up is seized, flung back down and hurt by nothing, the way stays shut" {
    var game = stands(.human, 40, .up);
    const health = game.vitals.health;
    try until(&game, .wakes, north);
    try until(&game, .holds, north);
    const from = off(&game);
    try t.expect(game.player.grip != null and game.player.invulnerable());
    var highest: f32 = 0;
    while (game.hedge.phase != .lies) {
        game.step(north);
        highest = @max(highest, game.player.hop_lift());
        try t.expect(is_shut(&game));
    }
    try t.expect(highest > 12);
    try until(&game, .rests, .empty);
    try t.expectEqual(null, game.player.grip);
    try t.expectApproxEqAbs(@as(f32, @floatFromInt(from + Hedge.throw_px)), @as(
        f32,
        @floatFromInt(off(&game)),
    ), 1);
    try t.expectEqual(health, game.vitals.health);
    // left alone he is left alone
    for (0..60) |_| game.step(.empty);
    try t.expectEqual(.rests, game.hedge.phase);
}

test "he who leaps back in time is let be" {
    var game = stands(.human, 12, .up);
    try until(&game, .lunges, north);
    test_util.feet_at(&game, fixed.from_px(.{ Hedge.foot[0], Hedge.foot[1] + 40 }));
    for (0..30) |_| {
        game.step(.empty);
        try t.expectEqual(null, game.player.grip);
    }
    try t.expectEqual(.rests, game.hedge.phase);
}

test "it knows the pirate from both sides, parts, and closes behind him" {
    for ([_]Dir{ .up, .down }) |dir| {
        const up = dir == .up;
        const keys = if (up) north else south;
        var game = stands(.pirate, if (up) 40 else -50, dir);
        try until(&game, .feels, keys);
        try until(&game, .parts, .empty);
        try t.expect(is_shut(&game) and game.player.grip == null);
        try until(&game, .open, .empty);
        try t.expect(!is_shut(&game));
        try until(&game, .closes, keys);
        try t.expect(is_shut(&game));
        try t.expect(if (up) off(&game) < -16 else off(&game) > 0);
        // his back to it, it does not greet him again
        for (0..200) |_| {
            game.step(.empty);
            try t.expect(game.hedge.phase == .closes or game.hedge.phase == .rests);
        }
    }
}

test "changed back in the gap he still gets out, and from behind it is a wall to the man" {
    var game = stands(.pirate, 12, .up);
    try until(&game, .open, north);
    while (!game.hedge.entered) game.step(north);
    game.player.form = .human;
    try until(&game, .closes, north);
    try t.expect(off(&game) < -16);
    try until(&game, .rests, .empty);
    for (0..240) |_| {
        game.step(south);
        try t.expectEqual(.rests, game.hedge.phase);
    }
    try t.expect(off(&game) < -16 and game.player.grip == null);
}

test "it shuts again before a pirate who walks away or changes" {
    var game = stands(.pirate, 12, .up);
    try until(&game, .bows, north);
    game.player.form = .human;
    var shuts = false;
    for (0..4) |_| {
        game.step(.empty);
        shuts = shuts or heard(&game, .hedge_shuts);
    }
    try t.expect(shuts and is_shut(&game));
    game = stands(.pirate, 12, .up);
    try until(&game, .open, north);
    test_util.feet_at(&game, fixed.from_px(.{ Hedge.foot[0], Hedge.foot[1] + 80 }));
    for (0..4) |_| game.step(.empty);
    try t.expect(is_shut(&game));
}

test "whoever stands in it is not shut in: a mob, or he whom a card puts there" {
    var game = stands(.pirate, 12, .up);
    try until(&game, .open, north);
    test_util.arena(&game, &.{.{ Hedge.foot[0] - 8, Hedge.foot[1] - 24 }}, &.{.grazer});
    test_util.still(&game, 0);
    test_util.feet_at(&game, fixed.from_px(.{ Hedge.foot[0], Hedge.foot[1] + 80 }));
    for (0..20) |_| game.step(.empty);
    try t.expectEqual(.open, game.hedge.phase);
    game.mobs.n = 0;
    for (0..4) |_| game.step(.empty);
    try t.expect(is_shut(&game));

    game = stands(.human, -8, .up);
    game.step(.empty);
    try t.expect(!is_shut(&game));
}

test "no other form gets by, walking, dashing or striking" {
    for (std.enums.values(Form)) |form| {
        if (form == .pirate) continue;
        var game = stands(form, 14, .up);
        for (0..420) |tick| {
            var keys = north;
            if (tick % 40 == 0) keys.insert(.roll);
            if (tick % 40 == 20) keys.insert(.attack);
            if (tick % 70 == 35) keys.insert(.heavy);
            game.vitals.form_time = 60_000;
            game.vitals.stamina = game.skilltree.max_health;
            game.step(keys);
            errdefer std.debug.print("{t} got to {d}\n", .{ form, off(&game) });
            try t.expect(off(&game) > 0);
            try t.expect(is_shut(&game));
        }
    }
}

test "the isle has no other way up" {
    const gpa = t.allocator;
    var solid = game_overworld.grids.solid;
    const seen = try gpa.create(world_grid.Tiles.Solid);
    defer gpa.destroy(seen);
    var queue: std.ArrayList(usize) = .empty;
    defer queue.deinit(gpa);
    const start = game_overworld.tile_index(.{ box[0], box[1] - 40 });
    const below = game_overworld.tile_index(.{ box[0], box[1] + 24 });
    for ([_]bool{ true, false }) |shut| {
        isle.way.close(&solid, shut);
        seen.* = .empty;
        queue.clearRetainingCapacity();
        try queue.append(gpa, start);
        seen.set(start);
        var next: usize = 0;
        while (next < queue.items.len and queue.items.len < 60_000) : (next += 1) {
            const at = queue.items[next];
            for ([_]usize{ at - 1, at + 1, at - world_grid.w, at + world_grid.w }) |tile| {
                if (seen.isSet(tile) or solid.isSet(tile)) continue;
                seen.set(tile);
                try queue.append(gpa, tile);
            }
        }
        errdefer std.debug.print("shut {}: {d} tiles\n", .{ shut, queue.items.len });
        try t.expectEqual(!shut, seen.isSet(below));
        if (shut) try t.expect(queue.items.len > 20);
    }
}

test "each sound falls on the frame it was picked on, as loud as all of his" {
    const man = [_]recipe.Id{
        .hedge_wakes,  .hedge_lunges, .hedge_snatch_great, .hedge_holds,
        .hedge_throws, .hedge_lands,  .hedge_shuts,
    };
    // the strip's frames from the grab's wake on
    const on = [_]u32{ 0, 4, 6, 8, 11, 20, 24 };
    var game = stands(.human, 6, .up);
    var n: usize = 0;
    var from: ?u32 = null;
    for (0..80) |_| {
        game.step(.empty);
        for (game.sounds.slice()) |entry| {
            if (!std.mem.startsWith(u8, @tagName(entry.sound), "hedge_")) continue;
            if (from == null) from = game.tick;
            errdefer std.debug.print("{t} on {d}\n", .{ entry.sound, game.tick - from.? });
            try t.expectEqual(man[n], entry.sound);
            try t.expectEqual(on[n] * frame_ticks, game.tick - from.?);
            n += 1;
        }
        if (n == man.len) break;
    }
    try t.expectEqual(man.len, n);
}

test "one of his crew hails the pirate and goes under again" {
    var game = stands(.pirate, 12, .up);
    var hailed = false;
    var sank = false;
    for (0..500) |_| {
        game.step(north);
        hailed = hailed or heard(&game, .hedge_salute);
        sank = sank or heard(&game, .hedge_sinks);
    }
    try t.expect(hailed and sank);
    try t.expectEqual(null, game.hedge.hail.shown());
}

// his feet are smaller than a tile: where they fit he goes from tile to tile
fn goes_round(solid: *const world_grid.Tiles.Solid, from: [2]i32, to: [2]i32) !bool {
    const gpa = t.allocator;
    var seen: world_grid.Tiles.Solid = solid.*;
    var open: std.ArrayList([2]i32) = .empty;
    defer open.deinit(gpa);
    try open.append(gpa, from);
    while (open.pop()) |at| {
        if (at[0] == to[0] and at[1] == to[1]) return true;
        if (world_grid.Tiles.is_solid_in(&seen, at[0], at[1])) continue;
        seen.set(@intCast(at[1] * world_grid.w + at[0]));
        for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
            try open.append(gpa, .{ at[0] + way[0], at[1] + way[1] });
        }
    }
    return false;
}

test "there is no way round the hedge: shut, the isle's height is out of reach on foot" {
    var game = stands(.human, 40, .up);
    const feet = game.player.feet();
    try t.expect(feet[2] <= 16 and feet[3] <= 16);
    const below = [2]i32{ @divFloor(box[0], 16) + 1, @divFloor(box[1], 16) + 2 };
    const behind = [2]i32{ below[0], below[1] - 4 };
    try t.expect(is_shut(&game));
    try t.expect(!try goes_round(&game.solid, below, behind));
    isle.way.close(&game.solid, false);
    try t.expect(try goes_round(&game.solid, below, behind));
}
