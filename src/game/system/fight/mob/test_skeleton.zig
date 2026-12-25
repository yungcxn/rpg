//! tests: the skeleton in play: his bones fly wide and creep home, a foot on one is a crack

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const game_overworld = @import("../../../overworld.zig");
const Game = @import("../../../Game.zig");
const Loose = @import("../../../entity/Loose.zig");
const entity_mob_skeleton = @import("../../../entity/mob/skeleton.zig");
const input_control = @import("../../../input/control.zig");
const fight_hit = @import("../hit.zig");
const test_util = @import("../../test_util.zig");
const t = std.testing;

const Part = entity_mob_skeleton.Part;
const settle_ticks = 20;

fn field(off: [2]i32) Game {
    var game = Game.init_plain();
    test_util.arena(&game, game_overworld.built.mob_homes[0..1], &.{.skeleton});
    game.solid = .empty;
    game.mobs.state[0] = .chase;
    stand(&game, off);
    return game;
}

fn stand(game: *Game, off: [2]i32) void {
    test_util.feet_at(game, game.mobs.feet(0) + fixed.from_px(off));
}

fn step(game: *Game, held: input_control.Actions) void {
    game.vitals.health = 100;
    game.vitals.stamina = 100;
    game.step(held);
}

fn blow(game: *Game, damage: u16) bool {
    const from = game.mobs.middle(0) + fixed.from_px(.{ 20, 0 });
    return fight_hit.hit_mob(game.make_scene(), 0, .light, damage, 0, from, .clank);
}

fn fells(game: *Game) void {
    _ = blow(game, entity_mob_skeleton.row.hp);
}

fn bone(game: *const Game, part: ?Part) ?usize {
    const things = &game.loose;
    for (things.kind[0..things.n], things.look[0..things.n], 0..) |kind, look, k| {
        if (kind != .bone_creeps) continue;
        if (part == null or look == @backingInt(part.?)) return k;
    }
    return null;
}

fn until_up(game: *Game, held: input_control.Actions) !usize {
    for (0..entity_mob_skeleton.heap_ticks) |ticks| {
        if (game.mobs.state[0] != .own) return ticks;
        step(game, held);
    }
    return error.NeverUp;
}

// a foot on the part as it lies, walking or as `held` says
fn treads(game: *Game, part: Part, held: input_control.Actions) !void {
    for (0..200) |_| {
        const k = bone(game, part) orelse {
            step(game, .empty);
            continue;
        };
        test_util.feet_at(game, game.loose.at[k]);
        for (0..4) |_| step(game, held);
        return;
    }
    return error.NeverLay;
}

const walks: input_control.Actions = .initMany(&.{.right});

test "left alone every bone comes home: he stands whole and one step quicker, never a second" {
    var game = field(.{ 60, 60 });
    for (0..3) |_| {
        fells(&game);
        for (0..settle_ticks) |_| step(&game, .empty);
        try t.expectEqual(3, entity_mob_skeleton.away(&game.mobs, 0).count());
        try t.expect(!blow(&game, 200));
        const ticks = try until_up(&game, .empty);
        // a person has the time to reach one, none to stroll
        try t.expect(ticks > 60 and ticks < 200);
        try t.expectEqual(entity_mob_skeleton.row.hp, game.mobs.hp[0]);
        try t.expectEqual(0, game.mobs.shield[0].cracks);
        try t.expectEqual(1, game.statuses.stacks(.mob(0), .agility));
    }
    for (0..600) |_| step(&game, .empty);
    try t.expectEqual(1, game.statuses.stacks(.mob(0), .agility));
}

test "each bone trodden is a crack, stays dust over the next falls; three and a blow ends him" {
    var game = field(.{ 60, 0 });
    for (std.enums.values(Part), 1..) |part, cracks| {
        fells(&game);
        try treads(&game, part, walks);
        try t.expectEqual(cracks, game.mobs.shield[0].cracks);
        try t.expect(!entity_mob_skeleton.has(&game.mobs, 0, part));
        stand(&game, .{ 200, 0 });
        _ = try until_up(&game, .empty);
    }
    try t.expect(blow(&game, 1) and !game.mobs.alive(0));
    for (0..settle_ticks) |_| step(&game, .empty);
    const kinds = game.loose.kind[0..game.loose.n];
    try t.expect(std.mem.findScalar(Loose.Kind, kinds, .bone_bit) != null);
}

test "all three in one fall leave him hot; he gets up once more before he can be ended" {
    var game = field(.{ 60, 0 });
    fells(&game);
    for (std.enums.values(Part)) |part| try treads(&game, part, walks);
    try t.expect(game.mobs.shield[0].hot() and !blow(&game, 200));
    stand(&game, .{ 200, 0 });
    for (0..settle_ticks) |_| step(&game, .empty);
    _ = try until_up(&game, .empty);
    try t.expect(blow(&game, 1));
}

test "who stands on a bone, rolls over it or waits at the heap treads on none" {
    const rolls: input_control.Actions = .initMany(&.{ .right, .roll });
    for ([_]input_control.Actions{ .empty, rolls }) |held| {
        var game = field(.{ 60, 0 });
        fells(&game);
        try treads(&game, .board, held);
        try t.expectEqual(0, game.mobs.shield[0].cracks);
    }
    var game = field(.{ 14, 0 });
    fells(&game);
    var left = false;
    while (game.mobs.state[0] == .own) {
        left = !left;
        step(&game, .initMany(&.{if (left) .left else .right}));
    }
    try t.expectEqual(0, game.mobs.shield[0].cracks);
}

test "asleep and awake again he is whole and no bone is left in the field" {
    var game = field(.{ 60, 0 });
    fells(&game);
    try treads(&game, .leg, walks);
    stand(&game, .{ 2000, 0 });
    for (0..settle_ticks) |_| step(&game, .empty);
    try t.expect(entity_mob_skeleton.has(&game.mobs, 0, .leg) and bone(&game, null) == null);
}
