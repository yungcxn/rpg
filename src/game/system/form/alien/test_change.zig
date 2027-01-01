//! tests: his change on the world: each cue once, its jolts by level, what stays where he stood

const std = @import("std");
const recipe = @import("recipe");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../../Game.zig");
const AlienChange = @import("Change.zig");
const reached = @import("../../../art/form/alien/change/reached.zig");
const test_util = @import("../../test_util.zig");

fn ready(level: u2) Game {
    var game = Game.init_plain();
    _ = game.inventory.add(.star_ring, 1);
    game.skilltree.alien = .initFill(level);
    game.mobs.n = 0;
    game.step(.empty);
    return game;
}

const Heard = struct { cues: usize = 0, shake: u8 = 0 };

fn watch(game: *Game, said: *std.EnumSet(recipe.Id)) Heard {
    var out: Heard = .{};
    while (game.player.mode == .morph) : (game.step(.empty)) {
        for (std.enums.values(recipe.Id)) |sound| {
            if (!of_change(sound) or !game.sounds.contains(sound)) continue;
            out.cues += 1;
            said.insert(sound);
        }
        out.shake = @max(out.shake, game.juice.shake);
    }
    return out;
}

fn of_change(sound: recipe.Id) bool {
    return std.mem.startsWith(u8, @tagName(sound), "alien_change_");
}

fn worded(cues: []const AlienChange.Cue) usize {
    var out: usize = 0;
    for (cues) |cue| out += @intFromBool(cue.word != null);
    return out;
}

test "alien change: each cue once in and back at its level, a harder jolt a level" {
    const t = std.testing;
    var said: std.EnumSet(recipe.Id) = .empty;
    var before: u8 = 0;
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = ready(level);
        const stood = game.player.pos;
        game.step(test_util.press(.morph));
        try t.expect(!game.sounds.contains(.morph_in));
        const into = watch(&game, &said);
        try t.expectEqual(worded(&AlienChange.into_cues), into.cues);
        try t.expect(into.shake > before);
        before = into.shake;
        try t.expect(game.player.form == .alien);
        game.step(test_util.press(.morph));
        try t.expect(!game.sounds.contains(.morph_out));
        try t.expectEqual(worded(&AlienChange.back_cues), watch(&game, &said).cues);
        try t.expect(game.player.form == .human);
        try t.expectEqual(fixed.px(stood), fixed.px(game.player.pos));
    }
    // no sound of it plays nowhere
    for (std.enums.values(recipe.Id)) |sound| {
        errdefer std.debug.print("{t}\n", .{sound});
        try t.expectEqual(of_change(sound), said.contains(sound));
    }
}

test "alien change: where he stood stays, another form's leaves it alone" {
    const t = std.testing;
    var game = ready(1);
    game.step(test_util.press(.morph));
    const spot = game.alien_change.into.stood.at;
    while (game.player.mode == .morph) game.step(.empty);
    for (0..20) |_| game.step(test_util.press(.right));
    try t.expectEqual(spot, game.alien_change.into.stood.at);
    try t.expectEqual(2 * reached.into_frames + 19, game.alien_change.into.age);

    var other = Game.init_plain();
    _ = other.inventory.add(.moon_ring, 1);
    other.step(.empty);
    other.step(test_util.press(.morph));
    while (other.player.mode == .morph) other.step(.empty);
    try t.expect(other.alien_change.into.age > 2 * reached.into_frames);
}
