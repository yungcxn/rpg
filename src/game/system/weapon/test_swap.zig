//! tests: the werewolf's change of weapon: when the old one is gone, what cuts it, what is left

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const FightFormWolfChange = @import("../../fight/form/wolf/Change.zig");
const fight_form_wolf = @import("../../fight/form/wolf.zig");
const player_form_wolf = @import("../../player/form/wolf.zig");
const hurt = @import("../fight/hurt.zig");
const Swap = @import("Swap.zig");
const combat = @import("../../fight/combat.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;
const Set = fight_form_wolf.Set;

fn holding(set: Set, level: u2) Game {
    var game = Game.init_plain();
    game.player.form = .wolf;
    game.player.beast.held.set = set;
    for (std.enums.values(combat.Weapon)) |class| {
        if (fight_form_wolf.set_of(class) != null) game.skilltree.set_blade_level(class, level);
    }
    for (0..3) |_| game.step(.empty);
    return game;
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

fn lying(swap: *const Swap) usize {
    var out: usize = 0;
    for (&swap.pieces) |*piece| out += @intFromBool(piece.live());
    return out;
}

test "the key goes round his seven, each change as long as its strips, then all of it is gone" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = holding(.claws, level);
        for (std.enums.values(Set)) |from| {
            const beast = &game.player.beast;
            try t.expectEqual(from, beast.held.set);
            const to = beast.held.next();
            game.player.dir = ([_]@TypeOf(game.player.dir){ .right, .down, .left, .up })[
                @backingInt(from) % 4
            ];
            const off: FightFormWolfChange = .{ .from = from, .to = to };
            const on: FightFormWolfChange = .{ .half = .on, .from = from, .to = to };
            beast.how.count = 1;
            game.step(test_util.press(.swap));
            const levels = beast.held.levels;
            for (0..off.ticks_of(levels) + on.ticks_of(levels) - 1) |_| {
                try t.expectEqual(.swap, game.player.mode);
                game.step(.empty);
                if (beast.change.is_off(game.player.mode_ticks, levels)) {
                    try t.expectEqual(to, beast.held.set);
                    try t.expectEqual(0, beast.how.count);
                } else try t.expectEqual(from, beast.held.set);
            }
            game.step(.empty);
            try t.expectEqual(.idle, game.player.mode);
        }
        run(&game, 200);
        const swap = &game.runs.swap;
        try t.expectEqual(0, lying(swap));
        for (&swap.left) |*left| try t.expectEqual(null, left.frame());
        for (&swap.hounds) |*hound| try t.expectEqual(.none, hound.state);
        for (&swap.pools) |*pool| try t.expect(!pool.live());
    }
}

test "a dash or a blow cuts it: the old one till it fell off him, the new one from then on" {
    const cuts = [_]enum { dash, blow }{ .dash, .blow };
    for (cuts) |cut| for ([_]bool{ false, true }) |late| {
        var game = holding(.jaw, 2);
        game.step(test_util.press(.swap));
        const lands: usize = FightFormWolfChange.lands_at(.off, .jaw, .initFill(2));
        run(&game, lands + @intFromBool(late) - 1);
        switch (cut) {
            .dash => {
                game.step(test_util.press(.roll));
                try t.expectEqual(.roll, game.player.mode);
            },
            .blow => {
                hurt.take(game.make_scene(), 10, .{ 0, 0 });
                try t.expect(game.player.mode != .swap);
            },
        }
        run(&game, 90);
        const want: Set = if (late) .tree else .jaw;
        try t.expectEqual(want, game.player.beast.held.set);
        try t.expectEqual(.idle, game.player.mode);
        // what fell off him lies where he stood, not where the dash took him
        const left = &game.runs.swap.left[0];
        if (late and cut == .dash) {
            const off = fixed.px_float(game.player.feet_middle()) - @as(@Vector(2, f32), left.at);
            try t.expect(@reduce(.Add, @abs(off)) > 30);
        }
    };
}

test "a light waits for its end, the key once more goes on to the next at once" {
    var game = holding(.claws, 1);
    game.step(test_util.press(.swap));
    run(&game, 20);
    game.step(test_util.press(.attack));
    var ticks: usize = 0;
    while (game.player.mode == .swap) : (ticks += 1) game.step(.empty);
    try t.expect(ticks > 25);
    try t.expectEqual(.attack, game.player.mode);
    try t.expectEqual(.night, game.player.fighter());

    game = holding(.claws, 1);
    for (0..5) |_| {
        game.step(test_util.press(.swap));
        game.step(.empty);
    }
    try t.expectEqual(.howl, game.player.beast.held.set);
    try t.expectEqual(.claws, game.player.beast.change.from);
}

test "one weapon found alone: the key does nothing" {
    var game = holding(.claws, 1);
    game.skilltree.beast = fight_form_wolf.Held.base;
    game.step(.empty);
    game.step(test_util.press(.swap));
    try t.expectEqual(.idle, game.player.mode);
    try t.expect(!game.runs.swap.awake);
}

test "the tree he planted falls apart where it stands, he has nothing left to let go" {
    var game = holding(.tree, 2);
    game.step(test_util.press(.heavy));
    run(&game, 70);
    try t.expect(game.runs.tree.stood.upright());
    const at = fixed.px_float(game.runs.tree.stood.at);
    game.step(test_util.press(.swap));
    try t.expectEqual(.none, game.runs.tree.stood.state);
    const fell_at = FightFormWolfChange.lands_at(.off, .tree, .initFill(2));
    try t.expectEqual(fell_at, game.player.mode_ticks);
    var near: usize = 0;
    for (&game.runs.swap.pieces) |*piece| {
        if (piece.live()) near += @intFromBool(@abs(piece.at[1] - at[1]) < 4);
    }
    try t.expect(near >= 4);
    try t.expectEqual(near, lying(&game.runs.swap));
}

test "the jaw that lay ready goes back into the grass as he thinks of another" {
    var game = holding(.night, 3);
    game.step(test_util.press(.swap));
    while (game.player.beast.change.half == .off) game.step(.empty);
    run(&game, 4);
    try t.expectEqual(null, game.runs.swap.left[0].frame());
    game.step(test_util.press(.swap));
    try t.expect(game.runs.swap.left[0].frame() != null);
    try t.expectEqual(.tree, game.player.beast.held.set);
}

test "the notches of the jaw go with it, its chain hangs on him only once he wears it" {
    var game = holding(.jaw, 2);
    game.player.beast.how.count = 2;
    run(&game, 8);
    try t.expectEqual(2, game.runs.jaw.notches);
    try t.expect(game.runs.jaw.chain.count > 0);
    game.skilltree.beast = .initFill(0);
    game.skilltree.beast.set(.jaw, 1);
    game.skilltree.beast.set(.night, 1);
    game.step(.empty);
    for ([_]Set{ .night, .jaw }) |to| {
        game.step(test_util.press(.swap));
        while (game.player.mode == .swap) {
            const change = &game.player.beast.change;
            const coming = change.half == .on and change.to == .jaw;
            const hangs = game.runs.jaw.chain.count > 0;
            if (change.half == .on) {
                const tick = game.player.mode_ticks;
                if (!coming or tick < FightFormWolfChange.jaw_worn_at) try t.expect(!hangs);
                // it steps each second tick
                if (coming and tick > FightFormWolfChange.jaw_worn_at + 1) try t.expect(hangs);
            }
            game.step(.empty);
        }
        try t.expectEqual(to, game.player.beast.held.set);
        try t.expectEqual(0, game.runs.jaw.notches);
    }
}

test "the crows of the tree fly off once another weapon is his" {
    var game = holding(.tree, 3);
    run(&game, 5);
    game.step(test_util.press(.swap));
    while (game.player.beast.held.set == .tree) game.step(.empty);
    var up: usize = 0;
    for (&game.runs.tree.crows) |*crow| up += @intFromBool(crow.up > 0);
    try t.expect(up > 0);
    run(&game, 260);
    for (&game.runs.tree.crows) |*crow| try t.expectEqual(0, crow.up);
}

test "his pack is there once: called up it stays where it stood, let go it runs from where it is" {
    for ([_]u2{ 1, 2, 3 }) |level| {
        var game = holding(.howl, level);
        const swap = &game.runs.swap;
        const ring = &game.runs.ring;
        const all = Swap.Hound.count_of[level - 1];
        game.step(test_util.press(.swap));
        var stood: [Swap.Hound.most][2]f32 = undefined;
        while (game.player.mode == .swap) {
            try t.expectEqual(0, ring.hounds().len);
            for (stood[0..all], swap.hounds[0..all]) |*at, *hound| at.* = hound.at;
            game.step(.empty);
        }
        try t.expectEqual(all, ring.hounds().len);
        for (ring.hounds(), stood[0..all], swap.hounds[0..all]) |*hound, was, *shown| {
            try t.expect(hound.seen());
            try t.expect(@reduce(.Add, @abs(hound.at - @as(@Vector(2, f32), was))) < 4);
            try t.expectEqual(.none, shown.state);
        }

        run(&game, 40);
        for (stood[0..all], ring.hounds()) |*at, *hound| at.* = hound.at;
        game.step(test_util.press(.swap));
        for (0..90) |_| {
            var seen: usize = 0;
            for (ring.hounds()) |*hound| seen += @intFromBool(hound.seen());
            try t.expectEqual(0, seen);
            if (swap.hounds[0].state == .goes) break;
            game.step(.empty);
        }
        for (swap.hounds[0..all], stood[0..all]) |*hound, was| {
            try t.expectEqual(.goes, hound.state);
            const off = @as(@Vector(2, f32), hound.at) - @as(@Vector(2, f32), was);
            try t.expect(@reduce(.Add, @abs(off)) < 8);
        }
        run(&game, 200);
        try t.expectEqual(0, ring.hounds().len);
        for (&swap.hounds) |*hound| try t.expectEqual(.none, hound.state);
    }
}

test "each half goes by its own weapon: what lies there, comes, is heard, his strips, his gain" {
    var game = holding(.howl, 3);
    game.skilltree.set_blade_level(.ring, 1);
    game.skilltree.owned.setPresent(.scariness_2, true);
    game.step(.empty);
    game.step(test_util.press(.swap));
    const player = &game.player;
    const swap = &game.runs.swap;
    while (player.beast.held.set == .howl) {
        const shown = player_form_wolf.shown(player);
        try t.expectEqual(3, shown.level);
        try t.expect(shown.worn != null);
        game.step(.empty);
    }
    // the tick it broke off him: the new one is his, what fell is the old one's
    try t.expectEqual(0, player.gain);
    for (&swap.pieces) |*piece| if (piece.live()) try t.expectEqual(3, piece.level);
    try t.expect(lying(swap) > 0);
    try t.expectEqual(3, swap.traces.all[0].level);
    while (player.beast.change.half == .off) game.step(.empty);
    try t.expectEqual(1, player_form_wolf.shown(player).level);
    run(&game, FightFormWolfChange.ring_there);
    try t.expectEqual(1, swap.traces.all[1].level);
    var called: usize = 0;
    for (&swap.hounds) |*hound| called += @intFromBool(hound.state != .none);
    try t.expectEqual(Swap.Hound.count_of[0], called);
    while (player.mode == .swap) game.step(.empty);
    game.step(.empty);
    try t.expectEqual(Swap.Hound.count_of[0], game.runs.ring.hounds().len);
}

test "a jaw of the third level, then a bone of the first: each falls and is dug up as its own" {
    var game = holding(.jaw, 1);
    game.skilltree.set_blade_level(.jaw, 3);
    game.skilltree.beast.set(.tree, 0);
    game.step(.empty);
    game.step(test_util.press(.swap));
    while (game.player.mode == .swap) game.step(.empty);
    try t.expectEqual(.bone, game.player.beast.held.set);
    try t.expectEqual(3, game.runs.swap.left[0].level);
    try t.expectEqual(1, game.runs.swap.traces.all[0].level);
}
