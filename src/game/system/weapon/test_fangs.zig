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
