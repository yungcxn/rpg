//! every arm that grips or throws: whom it counts as held is held, whom it draws in the air reels

const std = @import("std");
const t = std.testing;
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Arm = @import("../../art/form/cyborg/arm_band.zig").Arm;
const fight_form_cyborg_fangs = @import("../../fight/form/cyborg/fangs.zig");
const input_control = @import("../../input/control.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const mob_kind = @import("../../entity/mob/kind.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Context = @import("Context.zig");
const foe = @import("foe.zig");
const world_grid = @import("../../world/grid.zig");
const hurt = @import("../fight/hurt.zig");

const dirs = std.enums.values(SheetStrip.Dir);
const arms = [_]Arm{ .fangs, .pipe, .punch, .iron, .wheel, .drill };

fn armed(arm: Arm, level: u2, dir: SheetStrip.Dir) Game {
    var game: Game = Game.init();
    game.mobs.n = 0;
    game.skilltree.arms_undrawn = true;
    game.skilltree.put_arm_level(arm, level);
    game.player.form = .cyborg;
    game.player.arms.held = arm;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

// where on the ground the arm has mob i (subpixels), null: it does not hold it
fn held_at(game: *const Game, i: usize) ?@Vector(2, i32) {
    const feet = game.player.feet_middle();
    const fangs = &game.runs.fangs;
    const player = &game.player;
    const tows = player.mode == .attack and (player.move == fight_form_cyborg_fangs.drags or
        player.move == fight_form_cyborg_fangs.slings);
    if (tows) for (fangs.stuck) |fang| if (fang.live and fang.mob == i) return feet;
    for (fangs.ring.carried) |one| if (one.live and one.mob == i) return feet;
    const wheel = &game.runs.wheel;
    for (wheel.hooked) |one| if (one) |mob| if (mob == i) return fixed.from_floats(wheel.at);
    const pipe = &game.runs.pipe;
    const bubble = &pipe.bubble;
    if (bubble.live and bubble.near) {
        for (bubble.foes[0..bubble.count], bubble.spots[0..bubble.count]) |held, spot| {
            if (held) |mob| if (mob == i) return fixed.from_floats(spot);
        }
    }
    if (pipe.ball.state != .none) for (pipe.ball.taken) |held| if (held) |mob| {
        if (mob == i) return fixed.from_floats(pipe.ball.at);
    };
    return null;
}

fn up_px(game: *const Game, i: usize) f32 {
    const runs = &game.runs;
    const thrown = @max(runs.punch.height(i, game.tick), runs.iron.height(i, game.tick));
    const drilled = runs.drill.tosses.height(i, game.tick);
    return @max(thrown, drilled, runs.wheel.height(i, game.tick));
}

const near = 64 * fixed.one;
// a hit stop holds his hand too
const most_off = 26;

// ticks on end each mob was held and yet not in the grip, or in the air on its own legs
const Off = struct { grip: [8]u8 = @splat(0), air: [8]u8 = @splat(0) };

fn check(game: *const Game, off: *Off) !void {
    for (0..game.mobs.n) |i| {
        const gripped = game.mobs.alive(i) and foe.gripped(&game.mobs, i);
        const held = if (held_at(game, i)) |at|
            !gripped or !fixed.within(game.mobs.feet(i), at, near)
        else
            false;
        off.grip[i] = if (held) off.grip[i] + 1 else 0;
        const flies = game.mobs.alive(i) and !gripped and up_px(game, i) > 1;
        off.air[i] = if (flies) off.air[i] + 1 else 0;
        errdefer std.debug.print("mob {d} {t} {t} {t} {t}+{d} off {d} air {d} up {d}\n", .{
            i,
            game.mobs.kind[i],
            game.mobs.state[i],
            game.player.arms.held,
            game.player.move,
            game.player.mode_ticks,
            off.grip[i],
            off.air[i],
            up_px(game, i),
        });
        try t.expect(off.grip[i] < most_off);
        try t.expect(off.air[i] < 3);
    }
}

fn plays(arm: Arm, kind: Kind, seed: u64, still: bool) !void {
    var random = std.Random.DefaultPrng.init(seed);
    const roll = random.random();
    var game = armed(arm, @intCast(1 + seed / 4 % 3), dirs[seed % 4]);
    const row: [5][2]i32 = .{ .{ 26, 0 }, .{ 44, 4 }, .{ 60, -6 }, .{ -30, 0 }, .{ 90, 0 } };
    test_wheel.placed(&game, kind, 5, row);
    if (!still) for (0..5) |i| {
        game.mobs.timer[i] = 5;
    };
    var keys: input_control.Actions = .empty;
    var off: Off = .{};
    for (0..600) |tick| {
        if (roll.uintLessThan(u8, 14) == 0) {
            keys = .empty;
            switch (roll.uintLessThan(u8, 10)) {
                0, 1, 2 => keys.insert(.attack),
                3, 4, 5, 6 => keys.insert(.heavy),
                7 => keys.insert(.roll),
                else => {},
            }
            const ways = [_]input_control.Action{ .left, .right, .up, .down };
            const way = roll.uintLessThan(u8, 8);
            if (way < ways.len) keys.insert(ways[way]);
        }
        game.vitals.stamina = 7000;
        game.vitals.health = @max(game.vitals.health, 80);
        game.step(keys);
        errdefer std.debug.print("{t} {t} seed {d} tick {d} still {}\n", .{
            arm,
            kind,
            seed,
            tick,
            still,
        });
        try check(&game, &off);
    }
}

// one that goes its own way off its lawn, in its guard, on a wire, in a move of its own, up in the
// air, under a swarm, in a heap, in stone, with a blade in it
const kinds = [_]Kind{
    .grazer, .crab,   .kite,     .imp, .vultures, .beekeeper, .skeleton, .hag, .cursed,
    .mecha,  .cowboy, .gargoyle,
};

// whom an arm holds reels in its grip, whom it threw is in the air
fn any_keys(of: []const Kind) !void {
    for (arms) |arm| for (of) |kind| {
        for (first_seed..first_seed + seeds) |seed| try plays(arm, kind, seed, seed % 2 == 0);
    };
}

test "held: any keys, foes held reel, thrown fly: grazer, crab, kite" {
    try any_keys(kinds[0..3]);
}
test "held: any keys, foes held reel, thrown fly: imp, vultures, beekeeper" {
    try any_keys(kinds[3..6]);
}
test "held: any keys, foes held reel, thrown fly: skeleton, hag, cursed" {
    try any_keys(kinds[6..9]);
}
test "held: any keys, foes held reel, thrown fly: mecha, cowboy, gargoyle" {
    try any_keys(kinds[9..]);
}
const first_seed = 0;
const seeds = 12;

fn struck(game: *Game) !void {
    game.vitals.hurt_cool = 0;
    const from = game.player.feet_middle() + fixed.from_px(.{ 12, 0 });
    try t.expect(hurt.by_mob(game.make_scene(), 5, from, .claw));
}

fn wait(game: *Game, keys: input_control.Actions, ticks: usize) void {
    for (0..ticks) |_| game.step(keys);
}

const light = test_util.press(.attack);
const heavy = test_util.press(.heavy);

const holders = [_]Arm{ .pipe, .fangs, .fork, .umbrella };

// heavy held a while: foes in his grip, blows on the open cloth
fn holds_on(game: *Game) void {
    if (game.player.arms.held == .fork) {
        game.runs.fork.awake = true;
        game.runs.fork.tone.waves = 3;
    }
    wait(game, heavy, 60);
    if (game.player.arms.held == .umbrella) game.runs.umbrella.drops = 2;
}

test "held: hurt with the next press on its way he has let go of all, the fork throws nobody" {
    for (holders) |arm| for ([_]input_control.Actions{ light, heavy }) |next| {
        var game = armed(arm, 3, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 26, 0 }, .{ 56, 0 } });
        holds_on(&game);
        errdefer std.debug.print("{t} light {} {t}+{d}\n", .{
            arm,
            next.contains(.attack),
            game.player.move,
            game.player.mode_ticks,
        });
        try t.expect(holds_any(&game));
        const full = game.mobs.hp;
        game.step(.empty);
        game.step(next);
        try struck(&game);
        // past the blow's hit stop
        for (0..12) |_| if (game.player.mode_ticks < 1) game.step(next);
        try t.expect(game.player.mode == .attack);
        try t.expect(!holds_any(&game));
        if (arm == .fork) try t.expectEqual(full, game.mobs.hp);
    };
}

const Cut = enum { roll, swap, changes_back, his_death, their_death };

test "held: a roll, a swap, a change back, a death: the arm holds nobody and they are free" {
    for (holders) |arm| for (std.enums.values(Cut)) |cut| {
        var game = armed(arm, 3, .right);
        test_wheel.placed(&game, .crab, 2, .{ .{ 26, 0 }, .{ 56, 0 } });
        holds_on(&game);
        errdefer std.debug.print("{t} {t} {t}\n", .{ arm, cut, game.player.mode });
        try t.expect(holds_any(&game));
        var next = heavy;
        switch (cut) {
            .roll => next.insert(.roll),
            .swap => game.player.arms.held = .staff,
            .changes_back => game.player.form = .human,
            .his_death => game.vitals.health = 0,
            .their_death => for (0..2) |i| game.mobs.fall(i),
        }
        game.step(next);
        wait(&game, .empty, 1);
        if (cut == .their_death) {
            for (0..2) |i| try t.expectEqual(null, held_at(&game, i));
        } else try t.expect(!holds_any(&game));
        wait(&game, .empty, 24);
        for (0..2) |i| try t.expect(!game.mobs.alive(i) or !foe.gripped(&game.mobs, i));
    };
}

fn tile(at: @Vector(2, i32)) @Vector(2, i32) {
    return @divFloor(fixed.px(at), @as(@Vector(2, i32), @splat(16)));
}

test "held: a wall between them takes the towed one off the line" {
    var game = armed(.fangs, 1, .down);
    test_wheel.placed(&game, .crab, 1, .{.{ 26, 0 }});
    wait(&game, heavy, 34);
    try t.expect(held_at(&game, 0) != null);
    var walks = heavy;
    walks.insert(.down);
    // he is a whole tile past it
    for (0..60) |_| if (tile(game.mobs.feet(0))[1] + 2 > tile(game.player.feet_middle())[1]) {
        game.step(walks);
    };
    const at = tile(game.mobs.feet(0));
    for (0..13) |x| {
        game.solid.set(@intCast((at[1] + 1) * world_grid.w + at[0] + @as(i32, @intCast(x)) - 6));
    }
    var off: Off = .{};
    for (0..90) |_| {
        game.step(walks);
        try check(&game, &off);
    }
    try t.expect(!game.runs.fangs.stuck[0].live);
}

const Out = enum { rolls_by, leaves_its_lawn, dies };

test "held: the ball of glass holds a grazer off its lawn, not one rolling or dead" {
    for ([_]u2{ 2, 3 }) |level| for (std.enums.values(Out)) |out| {
        var game = armed(.pipe, level, .right);
        test_wheel.placed(&game, if (out == .leaves_its_lawn) .grazer else .crab, 1, .{.{ 90, 0 }});
        const lawn = mob_kind.table.get(.grazer).lawn.?.lone;
        if (out == .leaves_its_lawn) game.mobs.home[0][0] -= lawn - 6 * fixed.one;
        const ball = &game.runs.pipe.ball;
        var off: u8 = 0;
        var most: u8 = 0;
        var was_in = false;
        for (0..260) |tick| {
            if (ball.state == .none or ball.state == .flies) test_util.still(&game, 0);
            const near_it = @abs(ball.at[0] - fixed.to_float(game.mobs.feet(0))[0]) < 30;
            if (out == .rolls_by and ball.state == .flies and near_it) game.mobs.state[0] = .roll;
            if (out == .dies and ball.taken[0] != null) game.mobs.fall(0);
            game.step(if (tick < 40) heavy else .empty);
            const is_in = ball.state != .none and ball.taken[0] != null;
            was_in = was_in or is_in;
            off = if (is_in and !foe.gripped(&game.mobs, 0)) off + 1 else 0;
            most = @max(most, off);
        }
        errdefer std.debug.print("pipe {d} {t} in {} off {d}\n", .{ level, out, was_in, most });
        try t.expect(most < 2 and was_in == (out != .rolls_by));
        // it burst on the shell, not past it
        if (out == .rolls_by) try t.expect(ball.at[0] < fixed.to_float(game.mobs.feet(0))[0]);
        try t.expectEqual(.none, ball.state);
    };
}

fn holds_any(game: *const Game) bool {
    if (game.runs.fork.pattern.state == .open or game.runs.umbrella.drops > 0) return true;
    for (0..game.mobs.n) |i| if (held_at(game, i) != null) return true;
    return false;
}

const Taken = enum { thrown, dragged, tossed };

test "held: a grazer off its lawn is thrown, dragged and tossed as far as one on it" {
    for (std.enums.values(Taken)) |taken| {
        var far: [2]i32 = undefined;
        for (&far, [_]bool{ false, true }) |*moved, strays| {
            var game = armed(.pipe, 1, .right);
            test_wheel.placed(&game, .grazer, 1, .{.{ 40, 0 }});
            test_util.still(&game, 0);
            if (strays) {
                game.mobs.home[0][0] -= 2 * mob_kind.table.get(.grazer).lawn.?.lone;
                game.mobs.state[0] = .blind;
                game.mobs.timer[0] = 40;
            }
            const from = game.mobs.middle(0);
            const to = from + fixed.from_px(.{ 30, 0 });
            const scene = game.make_scene();
            const way: @Vector(2, i32) = .{ fixed.one, 0 };
            switch (taken) {
                .thrown => game.runs.knocks.hurl(scene, 0, way, fixed.sub(4), 0),
                .tossed => game.runs.punch.tosses.fling(
                    Context.of(scene, &game.runs.knocks),
                    0,
                    .{ .way = way, .px = 30, .up = 12, .ticks = 14 },
                ),
                .dragged => {},
            }
            for (0..14) |_| {
                if (taken == .dragged) foe.hold(game.make_scene(), 0, to, 3 * fixed.one);
                game.step(.empty);
                if (taken != .thrown) try t.expect(foe.gripped(&game.mobs, 0));
            }
            moved.* = game.mobs.middle(0)[0] - from[0];
        }
        errdefer std.debug.print("{t} on its lawn {d} off it {d}\n", .{ taken, far[0], far[1] });
        try t.expect(far[1] > 12 * fixed.one);
        try t.expect(@abs(far[0] - far[1]) < 3 * fixed.one);
    }
}
