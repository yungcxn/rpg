//! the cyborg's fangs driven by keys through the running game

const t = @import("std").testing;
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const input_control = @import("../../input/control.zig");
const entity_mob = @import("../../entity/mob.zig");
const test_util = @import("../test_util.zig");

const small: entity_mob.Kind = .crab;
const big: entity_mob.Kind = .banger;

fn armed(level: u2, kind: entity_mob.Kind, px: i32) Game {
    var game: Game = .init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    game.skilltree.arms.set(.fangs, level);
    game.player.arms.held = .fangs;
    const at = test_util.ground_run(&game, .{ .surface = .grass }, 12);
    test_util.feet_at(&game, at);
    game.player.dir = .right;
    const spot = fixed.px(at);
    test_util.arena(&game, &.{.{ spot[0] + px - 8, spot[1] - 12 }}, &.{kind});
    game.mobs.hp[0] = 900;
    test_util.still(&game, 0);
    return game;
}

fn run(game: *Game, actions: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(actions);
}

fn tap(game: *Game, action: input_control.Action, ticks: usize) void {
    game.step(test_util.press(action));
    run(game, .empty, ticks - 1);
}

test "fangs: the bite leaves a fang, the next tap pulls him through, tapped on he spins quicker" {
    for (1..4) |level| {
        var game = armed(@intCast(level), small, 26);
        tap(&game, .attack, 27);
        try t.expect(game.runs.fangs.stuck[0].live);
        const bitten = game.mobs.hp[0];
        try t.expect(bitten < 900);
        // level 2 and 3 bite twice: the press waits for the second one
        tap(&game, .attack, 38);
        try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
        try t.expect(game.mobs.hp[0] < bitten);
        var last: u16 = 100;
        for (0..3) |_| {
            tap(&game, .attack, 1);
            for (0..30) |_| if (!game.runs.fangs.spins or game.player.mode_ticks > 1) {
                game.step(test_util.press(.attack));
                game.step(.empty);
            };
            try t.expect(game.runs.fangs.spins);
            const now = game.player.spec().active;
            try t.expect(now <= last);
            last = now;
        }
        run(&game, .empty, 90);
        try t.expect(!game.runs.fangs.spins);
    }
}

test "fangs: a fang in a big foe swings him round it into its back, it is never moved" {
    var game = armed(1, big, 34);
    tap(&game, .attack, 27);
    try t.expect(game.runs.fangs.stuck[0].live);
    tap(&game, .attack, 45);
    try t.expect(game.player.feet_middle()[0] > game.mobs.middle(0)[0]);
}

test "fangs: held light throws a fang far off, a fang left alone falls out" {
    var game = armed(1, small, 60);
    run(&game, test_util.press(.attack), 48);
    try t.expect(game.runs.fangs.stuck[0].live);
    run(&game, .empty, 120);
    try t.expect(!game.runs.fangs.stuck[0].live);
}

test "fangs: held heavy tows a small foe after him, let go it flies ahead of him" {
    for (1..4) |level| {
        var game = armed(@intCast(level), small, 26);
        run(&game, test_util.press(.heavy), 30);
        try t.expect(game.runs.fangs.stuck[0].live);
        var acts = test_util.press(.heavy);
        acts.insert(.right);
        const stood = game.mobs.middle(0)[0];
        run(&game, acts, 40);
        try t.expect(game.mobs.middle(0)[0] > stood);
        try t.expect(game.mobs.middle(0)[0] < game.player.feet_middle()[0]);
        try t.expectEqual(.right, game.player.dir);
        const hp = game.mobs.hp[0];
        run(&game, .empty, 40);
        try t.expect(game.mobs.hp[0] < hp);
        try t.expect(game.mobs.middle(0)[0] > game.player.feet_middle()[0]);
    }
}

test "fangs: a tapped heavy slings by itself, another arm in hand drops every fang" {
    var game = armed(1, small, 26);
    tap(&game, .heavy, 80);
    try t.expect(game.mobs.middle(0)[0] > game.player.feet_middle()[0]);
    game.runs.fangs.stuck[0] = .{ .live = true, .mob = 0, .left = 50 };
    game.player.arms.held = .saber;
    game.step(.empty);
    try t.expect(!game.runs.fangs.stuck[0].live);
}

// two small foes, each so many px before him and beside his way
fn against(level: u2, spots: [2][2]i32) Game {
    var game = armed(level, small, 26);
    const at = fixed.px(game.player.feet_middle()) - @Vector(2, i32){ 8, 12 };
    var homes: [2][2]i32 = undefined;
    for (&homes, spots) |*home, spot| home.* = .{ at[0] + spot[0], at[1] + spot[1] };
    test_util.arena(&game, &homes, &.{ small, small });
    for (0..2) |i| {
        game.mobs.hp[i] = 900;
        test_util.still(&game, i);
    }
    return game;
}

test "fangs: at level two what the towed foe is swung into is strung on behind it" {
    var game = against(2, .{ .{ 26, 0 }, .{ 96, 0 } });
    var acts = test_util.press(.heavy);
    run(&game, acts, 30);
    try t.expect(game.runs.fangs.stuck[0].live and !game.runs.fangs.stuck[1].live);
    acts.insert(.right);
    run(&game, acts, 60);
    try t.expect(game.runs.fangs.stuck[1].live);
}

test "fangs: at level three each fang takes a foe, let go the two are clapped together" {
    var game = against(3, .{ .{ 26, -6 }, .{ 28, 8 } });
    run(&game, test_util.press(.heavy), 40);
    try t.expect(game.runs.fangs.stuck[0].live and game.runs.fangs.stuck[1].live);
    run(&game, .empty, 60);
    var clapped = false;
    for (game.runs.fangs.clash.hits) |hit| clapped = clapped or hit.live and hit.kind == .claps;
    try t.expect(clapped);
    for (0..2) |i| try t.expect(game.mobs.hp[i] < 900 - 26);
}

test "fangs: the ring marks at level two and all marks burst, at three it carries small foes" {
    for ([_]u2{ 2, 3 }) |level| {
        var game = against(level, .{ .{ 24, -4 }, .{ -20, 4 } });
        const ring = &game.runs.fangs.ring;
        const stood = game.mobs.middle(0);
        var marked: usize = 0;
        var carried: usize = 0;
        var burst: u16 = 0;
        for (0..150) |tick| {
            const were = ring.scarred.count();
            const hp = game.mobs.hp[0];
            const taps = tick % 6 < 2 and tick < 90;
            game.step(if (taps) test_util.press(.attack) else .empty);
            if (were > 0 and ring.scarred.count() == 0) burst = hp - game.mobs.hp[0];
            marked = @max(marked, ring.scarred.count());
            var n: usize = 0;
            for (ring.carried) |one| n += @intFromBool(one.live);
            carried = @max(carried, n);
        }
        try t.expect(ring.scarred.count() == 0 and !ring.carried[0].live);
        try t.expect((marked > 0) == (level == 2));
        try t.expectEqual(@as(u16, if (level == 2) 9 else 0), burst);
        try t.expect((carried > 0) == (level == 3));
        if (level == 3) try t.expect(fixed.distance(game.mobs.middle(0), stood) > 12 * fixed.one);
    }
}
