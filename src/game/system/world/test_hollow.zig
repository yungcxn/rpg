//! tests: through a hollow giant and out of its other end, whoever he is and whatever he does

const std = @import("std");
const Game = @import("../../Game.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Passing = @import("../../player/Passing.zig");
const fight_form = @import("../../fight/form.zig");
const hollows = @import("../../overworld/hollows.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const input_control = @import("../../input/control.zig");
const health = @import("../../player/health.zig");
const fixed = @import("engine:fixed.zig");

const t = std.testing;

fn stand_before(game: *Game, end: hollows.End) void {
    const middle = Mobs.tile_mid(.{ end.x, end.y });
    game.player.place(game.player.pos + middle - game.player.feet_middle());
}

fn inward(end: hollows.End) input_control.Action {
    return if (end.way.inward() < 0) .up else .down;
}

fn tile_of(game: *const Game) [2]usize {
    const i = game_overworld.tile_index(fixed.px(game.player.feet_middle()));
    return .{ i % world_grid.w, i / world_grid.w };
}

fn enter(game: *Game, held: input_control.Actions) !void {
    for (0..40) |_| {
        game.step(held);
        if (game.passing != null) return;
    }
    return error.NeverWentIn;
}

test "every end leads to its pair, in every form, walking and rolling, and back" {
    var game = Game.init_plain();
    game.mobs.quiet = true;
    for (std.enums.values(fight_form.Id)) |form| for (hollows.ends, 0..) |end, i| {
        const far = hollows.ends[hollows.other(i)];
        game.player = .init(game.player.pos);
        game.player.form = form;
        // else he is a man again before he is in
        game.vitals.form_time = health.form_max;
        stand_before(&game, end);
        game.step(.empty);
        var held: input_control.Actions = .initOne(inward(end));
        if (i % 4 < 2) held.insert(.run) else held.insert(.roll);
        try enter(&game, held);
        // the hands at work change nothing
        const busy: input_control.Actions = .initMany(&.{ .attack, .heavy, .roll, .parry, .left });
        for (0..Passing.whole_ticks + 1) |_| {
            const now = game.passing orelse break;
            game.step(busy);
            if (now.cuts()) try t.expectEqual(@as(f32, 1), game.juice.focus.strength);
        } else return error.NeverCameOut;
        const at = tile_of(&game);
        try t.expect(hollows.inside(at[0], at[1]) == null);
        try t.expect(@abs(@as(i32, @intCast(at[1])) - far.y) <= 6);
        try t.expect(@abs(@as(i32, @intCast(at[0])) - far.x) <= hollows.side);
        try t.expect(!game.solid.isSet(at[1] * world_grid.w + at[0]));
        for (0..20) |_| game.step(.empty);
        try t.expectEqual(@as(f32, 0), game.juice.focus.strength);
        try t.expectEqual((@import("../../fx/Focus.zig"){}).clear, game.juice.focus.clear);
    };
}

test "standing inside or walking out he stays on his side" {
    var game = Game.init_plain();
    game.mobs.quiet = true;
    const end = hollows.ends[0];
    stand_before(&game, end);
    game.player.place(game.player.pos + @Vector(2, i32){ 0, end.way.inward() * fixed.sub(20) });
    const from = tile_of(&game);
    try t.expectEqual(0, hollows.inside(from[0], from[1]).?);
    for (0..10) |_| game.step(.empty);
    for (0..10) |_| game.step(.initOne(.down));
    try t.expect(game.passing == null);
}

test "a death on the way ends it: he wakes at the spawn, free" {
    var game = Game.init_plain();
    stand_before(&game, hollows.ends[0]);
    try enter(&game, .initOne(.up));
    for (0..Passing.close_ticks / 2) |_| game.step(.empty);
    game.vitals.health = 0;
    game.step(.empty);
    try t.expect(game.passing == null);
    const spawn = game.player.pos;
    for (0..30) |_| game.step(.empty);
    try t.expectEqual(spawn, game.player.pos);
}
