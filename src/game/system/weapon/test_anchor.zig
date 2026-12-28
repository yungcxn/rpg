//! the pirate's anchor in the run: its lights, its way after him, the hold, the spring, any keys

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const dump = @import("engine:dump.zig");
const layout = @import("engine:shader/layout.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const Game = @import("../../Game.zig");
const Action = @import("../../input/control.zig").Action;
const Actions = @import("../../input/control.zig").Actions;
const Kind = @import("../../entity/mob.zig").Kind;
const combat = @import("../../fight/combat.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const fight_form_pirate_anchor = @import("../../fight/form/pirate/anchor.zig");
const player_form_pirate = @import("../../player/form/pirate.zig");
const health = @import("../../player/health.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const hurt = @import("../fight/hurt.zig");
const test_util = @import("../test_util.zig");
const test_wheel = @import("test_wheel.zig");
const Anchor = @import("Anchor.zig");
const Doomed = @import("Doomed.zig");
const Frame = @import("Anchor/Frame.zig");
const swim = @import("Anchor/swim.zig");
const leads = @import("Anchor/leads.zig");
const Breaks = @import("Anchor/Breaks.zig");

const t = std.testing;
const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const End = fight_form_pirate_anchor.End;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Spring = fight_form_pirate_anchor.Spring;
const Drive = fight_form_pirate_anchor.Drive;
const attack = test_util.press(.attack);
const heavy = test_util.press(.heavy);
const dirs = std.enums.values(Dir);
const whole_hp = 10_000;

fn sailor(level: u2, dir: Dir) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .navy;
    game.skilltree.set_blade_level(.anchor, level);
    game.player.hats.levels.set(.navy, level);
    game.player.gain = level - 1;
    game.player.dir = dir;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

// one tick of `actions` after the other, his breath never short
fn ticks(game: *Game, actions: Actions, count: usize) void {
    for (0..count) |_| {
        game.vitals.stamina = (health.Vitals{}).stamina;
        game.step(actions);
    }
}

fn with(actions: Actions, action: Action) Actions {
    var out = actions;
    out.insert(action);
    return out;
}

fn key(dir: Dir) Action {
    return switch (dir) {
        .down => .down,
        .up => .up,
        .left => .left,
        .right => .right,
    };
}

fn feet(game: *const Game) [2]f32 {
    return fixed.px_float(game.player.feet_middle());
}

fn frame_of(game: *const Game) Frame {
    return .of(&game.player);
}

// a foe so many of his own px ahead and to the side
fn stands(game: *Game, kind: Kind, comptime n: usize, off: [n][2]f32) void {
    test_wheel.placed(game, kind, n, @splat(.{ 0, 0 }));
    for (0..n) |i| puts(game, i, frame_of(game).field(off[i][0], off[i][1]));
}

fn puts(game: *Game, i: usize, at: [2]f32) void {
    game.mobs.pos[i] += fixed.from_floats(at) - game.mobs.feet(i);
}

fn lost(game: *const Game, i: usize) u32 {
    return whole_hp - game.mobs.hp[i];
}

fn until(game: *Game, actions: Actions, move: combat.Move, tick: u32) !void {
    for (0..400) |_| {
        const player = &game.player;
        if (player.mode == .attack and player.move == move and player.mode_ticks >= tick) return;
        ticks(game, actions, 1);
    }
    return error.NeverCame;
}

fn until_phase(game: *Game, actions: Actions, phase: Anchor.Phase) !void {
    for (0..400) |_| {
        if (game.runs.anchor.phase == phase) return;
        ticks(game, actions, 1);
    }
    std.debug.print("never {t}, still {t}\n", .{ phase, game.runs.anchor.phase });
    return error.NeverCame;
}

// pressed on and on, let go between
fn chained_to(game: *Game, move: combat.Move) !void {
    for (0..300) |tick| {
        if (game.player.mode == .attack and game.player.move == move) return;
        ticks(game, if (tick % 6 < 2) attack else .empty, 1);
    }
    return error.NeverCame;
}

fn plane_far(game: *const Game) f32 {
    const own = frame_of(game).own(game.runs.anchor.ground);
    return @sqrt(own[0] * own[0] + own[1] * own[1]);
}

test "anchor: the lights strike on their ticks, as far as they reach, at every level and side" {
    for (1..4) |level| for (dirs) |dir| {
        const crown = ([_]f32{ 56, 61, 67 })[level - 1];
        for ([_]f32{ crown + 6, 36, 20 }) |ahead| {
            var game = sailor(@intCast(level), dir);
            stands(&game, .crab, 1, .{.{ ahead, 0 }});
            ticks(&game, attack, 2);
            try until(&game, .empty, .light1, Swing.from - 1);
            try t.expectEqual(0, lost(&game, 0));
            try until(&game, .empty, .light1, Swing.to);
            const harm = fight_form_pirate_anchor.harm.swing[level - 1];
            try t.expectEqual(harm, lost(&game, 0));
        }
        var game = sailor(@intCast(level), dir);
        stands(&game, .crab, 2, .{ .{ crown + 40, 0 }, .{ 30, -46 } });
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks);
        try t.expectEqual(0, lost(&game, 0) + lost(&game, 1));

        // the third comes down on one tick and holds the world for it
        game = sailor(@intCast(level), dir);
        try chained_to(&game, .light3);
        const falls_px = ([_]f32{ 29, 32, 36 })[level - 1];
        stands(&game, .crab, 1, .{.{ falls_px, 0 }});
        try until(&game, .empty, .light3, Over.lands - 1);
        try t.expectEqual(0, lost(&game, 0));
        ticks(&game, .empty, 1);
        try t.expectEqual(fight_form_pirate_anchor.harm.over[level - 1], lost(&game, 0));
        try t.expectEqual(6, game.juice.hit_stop);
        try t.expect(game.runs.anchor.lit > 0);
    };
}

test "anchor: the second light brings the small one before its flukes, a big one stays" {
    for (1..4) |level| for (dirs) |dir| for ([_]Kind{ .crab, test_util.big, .ogre }) |kind| {
        var game = sailor(@intCast(level), dir);
        ticks(&game, attack, 2);
        try chained_to(&game, .light2);
        try until(&game, .empty, .light2, 10);
        stands(&game, kind, 1, .{.{ 56, 0 }});
        try until(&game, .empty, .light2, Haul.from - 1);
        try t.expectEqual(0, lost(&game, 0));
        try until(&game, .empty, .light2, Haul.ticks);
        try t.expectEqual(fight_form_pirate_anchor.harm.haul[level - 1], lost(&game, 0));
        const now = frame_of(&game).own(fixed.px_float(game.mobs.feet(0)));
        if (kind == .crab) try t.expect(now[0] < 48) else try t.expect(now[0] > 54);
    };
}

test "anchor: the last pose is kept till a press, the stick or its ticks end it, then home" {
    for (1..4) |level| for (dirs) |dir| {
        // the next light goes on from there
        var game = sailor(@intCast(level), dir);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks + 10);
        const lies = game.runs.anchor.ground;
        ticks(&game, attack, 1);
        try t.expectEqual(.light2, game.player.move);
        try t.expectEqual(lies, game.runs.anchor.ground);

        // so does the heavy: it is lifted where it lies, its wind up half over
        game = sailor(@intCast(level), dir);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks + 10);
        ticks(&game, heavy, 1);
        try t.expectEqual(fight_form_pirate_anchor.drives, game.player.move);
        try t.expect(game.player.mode_ticks >= Sink.lifted_from);
        try until_phase(&game, heavy, .under);
        try t.expect(plane_far(&game) > 38);

        // the stick: it comes along, never home over his head
        game = sailor(@intCast(level), dir);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks + 4);
        ticks(&game, test_util.press(key(dir)), 2);
        try t.expectEqual(.walk, game.player.mode);
        const drawn: Anchor.Phase = if (level == 1) .slung else .towed;
        try t.expectEqual(drawn, game.runs.anchor.phase);

        // nothing pressed: home within the ticks it may keep, 26 more and it stands at his back
        game = sailor(@intCast(level), dir);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks);
        ticks(&game, .empty, fight_form_pirate_anchor.lingers + 1);
        try t.expectEqual(.home, game.runs.anchor.phase);
        try t.expectEqual(.home, player_form_pirate.shown(&game.player).move);
        ticks(&game, .empty, Home.ticks + 1);
        try t.expectEqual(.back, game.runs.anchor.phase);
        try t.expectEqual(.back, game.runs.anchor.iron.where);
        // a short chain from the ring to his hand, nothing lit
        const short: f64 = ([_]f64{ 8, 10, 13 })[level - 1];
        try t.expectEqual(short, game.runs.anchor.rope.?.long);
        try t.expectEqual(0, game.runs.anchor.lit);
        try t.expectEqual(.idle, player_form_pirate.shown(&game.player).move);
    };
}

test "anchor: he may walk as it comes home, it strikes who stood behind him" {
    for (1..4) |level| for (dirs) |dir| {
        for ([_]Kind{ .crab, test_util.big }) |kind| {
            var game = sailor(@intCast(level), dir);
            ticks(&game, attack, 2);
            try until_phase(&game, .empty, .home);
            stands(&game, kind, 1, .{.{ -26, 0 }});
            ticks(&game, .empty, Home.lands - 1);
            try t.expectEqual(0, lost(&game, 0));
            ticks(&game, .empty, 3);
            const harm = fight_form_pirate_anchor.harm.home[level - 1];
            try t.expectEqual(if (kind == .crab) harm else 0, lost(&game, 0));
        }
        for ([_]u32{ 3, Home.free_from + 2 }) |walks_at| {
            var game = sailor(@intCast(level), dir);
            ticks(&game, attack, 2);
            try until_phase(&game, .empty, .home);
            ticks(&game, .empty, walks_at);
            const before = game.player.pos;
            ticks(&game, test_util.press(key(dir)), 4);
            try t.expect(@reduce(.Or, before != game.player.pos));
            const alone = walks_at > Home.free_from;
            try t.expectEqual(alone, game.runs.anchor.phase == .home);
            ticks(&game, test_util.press(key(dir)), Home.ticks);
            const drawn: Anchor.Phase = if (level == 1) .slung else .towed;
            try t.expectEqual(drawn, game.runs.anchor.phase);
        }
    };
}

test "anchor: it costs him no speed, trails behind him and stands up when he does" {
    for (1..4) |level| for (dirs) |dir| {
        var game = sailor(@intCast(level), dir);
        var free = sailor(@intCast(level), dir);
        free.player.hats.set = .tricorn;
        free.skilltree.set_blade_level(.flag, 1);
        const walks = with(test_util.press(key(dir)), .run);
        ticks(&game, walks, 50);
        ticks(&free, walks, 50);
        try t.expectEqual(free.player.pos, game.player.pos);
        const anchor = &game.runs.anchor;
        if (level == 1) {
            try t.expectEqual(.hand, anchor.iron.where);
            try t.expectEqual(.run_slung, player_form_pirate.shown(&game.player).move);
        } else {
            try t.expectEqual(.towed, anchor.iron.where);
            try t.expect(anchor.iron.ploughs and anchor.track.any(game.tick));
            const frame = frame_of(&game);
            const ring = frame.own(anchor.ground)[0];
            try t.expect(ring < -8);
            // its arms come last
            const crown = frame.own(leads.on_shank(anchor, level - 1, 1))[0];
            try t.expect(crown < ring - 0.8 * fight_form_pirate_anchor.long[level - 1]);
            const upright: f64 = if (frame.upright()) 90 else 0;
            try t.expectApproxEqAbs(upright, anchor.iron.turn.roll, 15);
        }
        // it follows him round a corner, always near
        const aside: Action = if (dir == .left or dir == .right) .down else .right;
        for (0..40) |_| {
            ticks(&game, test_util.press(aside), 1);
            try t.expect(plane_far(&game) < 60);
        }
        ticks(&game, .empty, 40);
        try t.expectEqual(.back, anchor.phase);
    };
}

test "anchor: the dash cuts the wind up and the recover, never the blow, and drags it along" {
    const Cut = struct { move: combat.Move, at: u32, now: bool };
    const all = [_]Cut{
        .{ .move = .light1, .at = 8, .now = true },
        .{ .move = .light1, .at = Swing.from + 2, .now = false },
        .{ .move = .light1, .at = Swing.to + 1, .now = true },
        .{ .move = .light3, .at = 20, .now = true },
        .{ .move = fight_form_pirate_anchor.drives, .at = 8, .now = true },
        .{ .move = fight_form_pirate_anchor.drives, .at = 30, .now = false },
        .{ .move = fight_form_pirate_anchor.whirls, .at = 10, .now = false },
        .{ .move = fight_form_pirate_anchor.springs, .at = 3, .now = false },
        .{ .move = fight_form_pirate_anchor.springs, .at = Spring.at + 3, .now = true },
    };
    for (1..4) |level| for (all) |cut| {
        var game = sailor(@intCast(level), .right);
        const drives = cut.move == fight_form_pirate_anchor.drives;
        const whirls = cut.move == fight_form_pirate_anchor.whirls;
        var held: Actions = if (drives) heavy else .empty;
        if (whirls) held = attack;
        if (cut.move == .light3) try chained_to(&game, .light3) else {
            const down = cut.move == .light1 or whirls;
            ticks(&game, if (down) attack else heavy, 2);
        }
        try until(&game, held, cut.move, cut.at);
        ticks(&game, with(held, .roll), 1);
        ticks(&game, held, 1);
        errdefer std.debug.print("{t} at {d}, {t}\n", .{ cut.move, cut.at, game.player.mode });
        try t.expectEqual(cut.now, game.player.mode == .roll);
        if (!cut.now or cut.move == fight_form_pirate_anchor.springs) continue;
        ticks(&game, held, 3);
        try t.expectEqual(.towed, game.runs.anchor.phase);
    };
}

test "anchor: struck or out of breath he leaves it where it lies" {
    for (dirs) |dir| {
        var game = sailor(2, dir);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, 30);
        const from = game.player.feet_middle() - game.player.dir.way();
        _ = hurt.by_mob(game.make_scene(), 1, from, .claw);
        ticks(&game, .empty, 2);
        const lies = game.runs.anchor.ground;
        ticks(&game, .empty, 16);
        try t.expectEqual(lies, game.runs.anchor.ground);
        try t.expectEqual(.out, game.runs.anchor.iron.where);
        for (0..80) |_| {
            game.vitals.stamina = 0;
            game.vitals.stamina_rest = 40;
            game.step(.empty);
        }
        try t.expectEqual(.lies, game.runs.anchor.phase);
        ticks(&game, .empty, 4);
        try t.expectEqual(.home, game.runs.anchor.phase);
    }
}

test "anchor: the whirl goes round a turn a level or till it points ahead, a foe again after 28" {
    for (1..4) |level| for (dirs) |dir| {
        const gain = level - 1;
        var game = sailor(@intCast(level), dir);
        stands(&game, .crab, 1, .{.{ 30, 0 }});
        try until(&game, attack, fight_form_pirate_anchor.whirls, 0);
        var turned: u32 = 0;
        while (game.player.move == fight_form_pirate_anchor.whirls) : (turned += 1) {
            puts(&game, 0, frame_of(&game).field(30, 0));
            ticks(&game, attack, 1);
        }
        try t.expectEqual(fight_form_pirate_anchor.Whirl.turned(gain), turned);
        const harm = fight_form_pirate_anchor.harm.whirl[gain];
        const struck = lost(&game, 0) / harm;
        try t.expect(struck >= 1 and struck <= 1 + turned / 28);
        try t.expectEqual(fight_form_pirate_anchor.ends, game.player.move);

        // the wave of the third level goes on ahead of what it strikes itself
        stands(&game, .crab, 1, .{.{ 118, 0 }});
        ticks(&game, attack, 70);
        try t.expectEqual(level == 3, lost(&game, 0) > 0);

        game = sailor(@intCast(level), dir);
        try until(&game, attack, fight_form_pirate_anchor.whirls, 2);
        ticks(&game, .empty, 14);
        try t.expectEqual(fight_form_pirate_anchor.ends, game.player.move);
        ticks(&game, .empty, 40);
        try t.expectEqual(.out, game.runs.anchor.iron.where);
    };
}

fn dives(level: u2, dir: Dir) !Game {
    var game = sailor(level, dir);
    ticks(&game, heavy, 2);
    try until_phase(&game, heavy, .under);
    return game;
}

test "anchor: tapped it sinks to the end and springs at once, held it opens a stage a level" {
    for (1..4) |level| for (dirs) |dir| {
        var game = sailor(@intCast(level), dir);
        ticks(&game, heavy, 2);
        try until_phase(&game, .empty, .under);
        ticks(&game, .empty, 1);
        try t.expectEqual(fight_form_pirate_anchor.springs, game.player.move);
        try t.expectEqual(1, game.runs.anchor.charged);

        game = try dives(@intCast(level), dir);
        for ([_]u32{ 40, 50, 60, 200 }, [_]u2{ 1, 2, 3, 3 }) |more, stage| {
            ticks(&game, heavy, more);
            const open: u2 = @min(stage, @as(u2, @intCast(level)));
            try t.expectEqual(open, game.runs.anchor.dive.?.stage);
            try t.expectEqual(dir, game.player.dir);
        }
        ticks(&game, .empty, 1);
        try t.expectEqual(level, game.runs.anchor.charged);
    };
}

test "anchor: the stick drives it, the chain keeps it round him, he turns to it by himself" {
    for (1..4) |level| for (dirs) |dir| {
        var game = try dives(@intCast(level), .right);
        const reach = Drive.reach[level - 1];
        const stood = game.player.pos;
        const aside: Action = if (dir == .left or dir == .right) .down else .right;
        // straight at him it only stands: he is in its way
        if (dir == .left) {
            ticks(&game, with(heavy, .left), 30);
            try t.expect(frame_of(&game).own(game.runs.anchor.ground)[0] > Drive.nearest - 8);
        }
        ticks(&game, with(with(heavy, key(dir)), aside), 70);
        ticks(&game, with(heavy, key(dir)), 130);
        // from where he stands, a jerk may just have him
        const anchor = &game.runs.anchor;
        const stood_at = feet(&game)[0] - anchor.pull;
        const out = Frame.long(Frame.plane(.{ stood_at, feet(&game)[1] }, anchor.ground));
        try t.expectApproxEqAbs(reach, out, 1);
        try t.expectEqual(dir, game.player.dir);
        // straight out it stands, aside it runs round him
        const before = game.runs.anchor.ground;
        for (0..50) |_| {
            ticks(&game, with(heavy, aside), 1);
            try t.expect(plane_far(&game) < reach + 8);
            try t.expect(plane_far(&game) > Drive.nearest - 8);
        }
        const now = game.runs.anchor.ground;
        try t.expect(@abs(now[0] - before[0]) + @abs(now[1] - before[1]) > 20);
        try t.expect(fixed.within(stood, game.player.pos, 8 * fixed.one));
    };
}

test "anchor: under the grass it strikes nobody, a small one rides on it and stumbles after" {
    for (1..4) |level| for (dirs) |dir| {
        var game = try dives(@intCast(level), dir);
        stands(&game, .crab, 1, .{.{ 40, 0 }});
        const anchor = &game.runs.anchor;
        var highest: f32 = 0;
        const from = game.mobs.feet(0);
        for (0..50) |_| {
            ticks(&game, with(heavy, key(dir)), 1);
            const scene = game.make_scene();
            const up = anchor.lift_of(scene.mobs, 0, level - 1, game.tick);
            highest = @max(highest, up);
            if (up > 0) try t.expect(game.mobs.state[0] == .stagger);
        }
        try t.expectEqual(0, lost(&game, 0));
        try t.expect(highest > 5 and highest < 12);
        const rode = fixed.len(game.mobs.feet(0) - from);
        try t.expect(rode > fixed.one and rode < 12 * fixed.one);
        try t.expect(!anchor.dive.?.riders.isSet(0));
    };
    var game = try dives(2, .right);
    stands(&game, .crab, 1, .{.{ 24, 0 }});
    ticks(&game, heavy, 3);
    try t.expect(game.runs.anchor.dive.?.riders.isSet(0));
    puts(&game, 0, .{ feet(&game)[0] - 60, feet(&game)[1] });
    ticks(&game, heavy, 2);
    try t.expect(game.mobs.timer[0] >= 28);
}

test "anchor: the spring throws up all the small ones there, harder by its stage" {
    for (1..4) |stage| for (dirs) |dir| {
        var game = try dives(3, dir);
        ticks(&game, heavy, Drive.opens[stage - 1] + 2);
        const anchor = &game.runs.anchor;
        try t.expectEqual(stage, anchor.dive.?.stage);
        const wide = Spring.radius[stage - 1] + 6;
        const place = frame_of(&game).own(anchor.ground);
        stands(&game, .crab, 3, .{
            .{ place[0] + wide - 3, place[1] },
            .{ place[0], place[1] - wide + 3 },
            .{ place[0] + wide + 14, place[1] },
        });
        ticks(&game, .empty, 1 + Spring.at - 1);
        try t.expectEqual(0, lost(&game, 0) + lost(&game, 1));
        ticks(&game, .empty, 2);
        const harm = fight_form_pirate_anchor.harm.spring[stage - 1];
        try t.expectEqual(harm, lost(&game, 0));
        try t.expectEqual(harm, lost(&game, 1));
        try t.expectEqual(0, lost(&game, 2));
        try t.expect(game.juice.hit_stop >= Spring.stops[stage - 1] - 2);
        ticks(&game, .empty, 24);
        const scene = game.make_scene();
        try t.expect(anchor.lift_of(scene.mobs, 0, 2, game.tick) > 20);
    };
}

test "anchor: a small one the spring fells flies first, then it breaks" {
    var game = try dives(1, .right);
    stands(&game, .crab, 1, .{.{ 30, 0 }});
    game.mobs.shield[0].heat();
    ticks(&game, .empty, 16);
    try t.expect(game.mobs.alive(0));
    ticks(&game, .empty, 40);
    try t.expect(!game.mobs.alive(0));
}

test "anchor: the first big one stops it and is held 90 ticks, let go under it is thrown open" {
    for (1..4) |level| for (dirs) |dir| {
        var game = try dives(@intCast(level), dir);
        stands(&game, test_util.big, 2, .{ .{ 52, 0 }, .{ 100, 60 } });
        const anchor = &game.runs.anchor;
        const drives = with(heavy, key(dir));
        for (0..60) |_| {
            if (anchor.dive.?.tips != null) break;
            ticks(&game, drives, 1);
        }
        try t.expectEqual(0, anchor.dive.?.tips.?);
        try t.expectEqual(0, lost(&game, 0));
        const away: Action = if (dir == .left or dir == .right) .down else .right;
        ticks(&game, with(heavy, away), 60);
        try t.expectEqual(0, anchor.dive.?.tips.?);
        try t.expect(anchor.lift_of(game.make_scene().mobs, 0, level - 1, game.tick) == 6);
        // let go under it
        var sprung = game;
        const stood = sprung.mobs.feet(0);
        ticks(&sprung, .empty, 14);
        try t.expect(sprung.mobs.open(0) and sprung.mobs.timer[0] > 150);
        ticks(&sprung, .empty, 30);
        const slid = fixed.float_of(fixed.len(sprung.mobs.feet(0) - stood));
        try t.expect(slid > 7 and slid < 20);
        // held on it steps off, no second one stops it
        ticks(&game, heavy, 35);
        try t.expectEqual(null, anchor.dive.?.tips);
        puts(&game, 1, anchor.ground);
        ticks(&game, heavy, 4);
        try t.expectEqual(null, anchor.dive.?.tips);
    };
}

test "anchor: what no hand grips is stopped short of, never tipped" {
    var game = try dives(3, .right);
    stands(&game, .tripod, 1, .{.{ 56, 0 }});
    for (0..80) |_| {
        ticks(&game, with(heavy, .right), 1);
        const dive = &game.runs.anchor.dive.?;
        try t.expectEqual(null, dive.tips);
        const own = frame_of(&game).own(fixed.px_float(game.mobs.feet(0)));
        try t.expect(frame_of(&game).own(game.runs.anchor.ground)[0] < own[0] - 8);
    }
}

fn walled(game: *Game, dir: Dir, far: i32) void {
    const way = dir.way();
    const across = @Vector(2, i32){ @intCast(@abs(way[1])), @intCast(@abs(way[0])) };
    const at = fixed.px(game.player.feet_middle());
    for (0..13) |k| {
        const side: @Vector(2, i32) = @splat(layout.tile_px * (@as(i32, @intCast(k)) - 6));
        game.solid.set(game_overworld.tile_index(at + way * @as(@Vector(2, i32), @splat(far)) +
            across * side));
    }
}

test "anchor: a wall ends the way into it under the grass, along it goes on" {
    for (dirs) |dir| {
        var game = sailor(2, dir);
        walled(&game, dir, 32);
        ticks(&game, heavy, 2);
        try until_phase(&game, heavy, .under);
        const aside: Action = if (dir == .left or dir == .right) .down else .right;
        const slants = with(with(heavy, key(dir)), aside);
        var along: f32 = 0;
        for (0..60) |_| {
            const was = game.runs.anchor.ground;
            ticks(&game, slants, 1);
            const now = game.runs.anchor.ground;
            try t.expect(swim.open_at(game.make_scene(), now));
            along += if (dir == .left or dir == .right) now[1] - was[1] else now[0] - was[0];
        }
        try t.expect(along > 14);
    }
}

// a dry spot six px before the shallows
fn shore(game: *const Game) ![2]f32 {
    const shallow = &game_overworld.grids.shallow;
    const w = world_grid.w;
    for (0..world_grid.w * world_grid.h) |i| {
        if (i % w < 12 or i % w > w - 12 or !shallow.isSet(i) or shallow.isSet(i - 1)) continue;
        const x: i32 = @intCast((i % w) * layout.tile_px);
        const y: i32 = @intCast((i / w) * layout.tile_px);
        const box = [4]i32{ x - 48, y - 4, 64, 20 };
        const dry = !shallow.isSet(i - 2) and !shallow.isSet(i - 3);
        if (dry and world_grid.Tiles.first_solid_in(&game.solid, box) == null)
            return .{ @floatFromInt(x - 6), @floatFromInt(y + 8) };
    }
    return error.NoShore;
}

test "anchor: the water's edge stops it, he may stand in the shallows himself" {
    var game = sailor(2, .right);
    const edge = try shore(&game);
    const scene = game.make_scene();
    try t.expect(swim.digs(scene, edge, .{ 20, 0 }).at[0] < edge[0] + 7);
    try t.expect(swim.digs(scene, .{ edge[0] + 10, edge[1] }, .{ 3, 0 }).at[0] > edge[0] + 12);
}

test "anchor: a blow tears him off it, it springs where it is by what was charged" {
    for (2..4) |level| for (dirs) |dir| for ([_]f32{ -1, 1 }) |side| {
        var game = try dives(@intCast(level), dir);
        ticks(&game, heavy, 60);
        const anchor = &game.runs.anchor;
        const place = frame_of(&game).own(anchor.ground);
        stands(&game, .crab, 1, .{place});
        const from = frame_of(&game).field(side * 20, 0);
        _ = hurt.by_mob(game.make_scene(), 1, fixed.from_floats(from), .claw);
        try t.expectEqual(.idle, game.player.mode);
        ticks(&game, heavy, 1);
        try t.expectEqual(fight_form_pirate_anchor.torn, game.player.move);
        try t.expectEqual(.torn, player_form_pirate.shown(&game.player).move);
        // he looks the way it throws him
        const thrown = game.player.dir.way() * dir.way();
        try t.expectEqual(side < 0, @reduce(.Add, thrown) > 0);
        try t.expectEqual(0, lost(&game, 0));
        const at = anchor.ground;
        ticks(&game, heavy, fight_form_pirate_anchor.torn_ticks);
        try t.expectEqual(fight_form_pirate_anchor.springs, game.player.move);
        ticks(&game, heavy, Spring.at + 1);
        try t.expectEqual(fight_form_pirate_anchor.harm.spring[1], lost(&game, 0));
        const moved = @abs(anchor.from.ground[0] - at[0]) + @abs(anchor.from.ground[1] - at[1]);
        try t.expect(moved < 1);
    };
}

test "anchor: at the first level it comes home before it goes down again, from the second not" {
    for (1..4) |level| {
        var game = try dives(@intCast(level), .right);
        ticks(&game, .empty, 4);
        ticks(&game, heavy, 1);
        try until(&game, .empty, fight_form_pirate_anchor.drives, 0);
        var waits: usize = 0;
        while (game.runs.anchor.phase != .sinks) : (waits += 1) {
            try t.expectEqual(.home, player_form_pirate.shown(&game.player).move);
            ticks(&game, .empty, 1);
        }
        try t.expectEqual(level == 1, waits >= Home.ticks - 2);
        if (level > 1) try t.expectEqual(0, waits);
        try until_phase(&game, .empty, .under);
    }
}

test "anchor: the change of hats waits for the spring; changed back it sinks flat, hurts nobody" {
    var game = try dives(2, .right);
    ticks(&game, with(heavy, .swap), 2);
    ticks(&game, heavy, 20);
    try t.expectEqual(.attack, game.player.mode);
    // the key down since the light before it is no press of the hold
    var before = sailor(2, .right);
    ticks(&before, attack, 2);
    ticks(&before, test_util.press(.swap), 50);
    try until_phase(&before, with(heavy, .swap), .under);
    ticks(&before, .empty, 1);
    try t.expect(!before.runs.anchor.swap_waits);
    ticks(&game, .empty, Spring.ticks + 3);
    try t.expectEqual(.swap, game.player.mode);
    ticks(&game, .empty, fight_form_pirate.swap_ticks + 2);
    try t.expect(game.player.hats.set != .navy);
    try t.expectEqual(.back, game.runs.anchor.phase);

    for (dirs) |dir| {
        game = try dives(3, dir);
        ticks(&game, with(heavy, key(dir)), 56);
        const anchor = &game.runs.anchor;
        stands(&game, .crab, 1, .{frame_of(&game).own(anchor.ground)});
        game.player.set_mode(.idle);
        game.player.form = .human;
        var last = anchor.dive.?.hump;
        for (1..Drive.flat_ticks) |_| {
            ticks(&game, .empty, 1);
            const dive = &anchor.dive.?;
            try t.expect(dive.hump < last and anchor.iron.where == .under);
            last = dive.hump;
        }
        ticks(&game, .empty, 1);
        try t.expectEqual(null, anchor.dive);
        try t.expectEqual(0, lost(&game, 0));
        // its track closes in its own time, then all of it sleeps
        try t.expect(anchor.awake and anchor.track.any(game.tick));
        ticks(&game, .empty, 130);
        try t.expect(!anchor.awake);
    }
}

test "anchor: struck as it springs it springs all the same, a light pressed then waits for it" {
    var game = try dives(2, .right);
    ticks(&game, .empty, 3);
    const from = game.player.feet_middle() - fixed.from_px(.{ 20, 0 });
    _ = hurt.by_mob(game.make_scene(), 1, from, .claw);
    const anchor = &game.runs.anchor;
    game.player.knock = .{ 0, 0 };
    ticks(&game, attack, 1);
    try t.expectEqual(.light1, game.player.move);
    try t.expectEqual(.spring, anchor.phase);
    ticks(&game, .empty, Spring.at);
    try t.expectEqual(null, anchor.dive);
    try t.expect(anchor.marks.any(game.tick));
    ticks(&game, .empty, 2);
    try t.expectEqual(.swings, anchor.phase);

    // struck and pressed again on the same tick: the old one springs before the new one sinks
    game = try dives(2, .right);
    game.player.set_mode(.idle);
    ticks(&game, .empty, 1);
    ticks(&game, heavy, 1);
    try t.expect(game.runs.anchor.phase == .spring and game.runs.anchor.dive != null);
    try until_phase(&game, heavy, .sinks);
    try t.expectEqual(null, game.runs.anchor.dive);
}

test "anchor: nothing of it lives on after a reset" {
    var game = try dives(3, .right);
    ticks(&game, with(heavy, .right), 100);
    ticks(&game, .empty, 12);
    try t.expect(game.runs.anchor.marks.any(game.tick));
    game.hurt_player(5000, game.player.pos);
    const anchor = &game.runs.anchor;
    try t.expect(!anchor.awake and anchor.dive == null and anchor.rope == null);
    try t.expect(!anchor.sheds and anchor.shaken == null);
    try t.expect(!anchor.marks.any(game.tick) and !anchor.track.any(game.tick));
    for (&anchor.tosses.list) |*toss| try t.expect(!toss.live);
    try t.expect(!Doomed.any(&anchor.doomed) and anchor.wave == null and anchor.phase == .back);
    ticks(&game, .empty, 2);
    try t.expect(!anchor.marks.any(game.tick));
}

test "anchor: a rock rings once a press, a pot breaks" {
    for ([_]combat.Move{ .light1, .light3 }) |move| {
        var game = sailor(3, .right);
        const rock = test_util.first_object(.rock);
        const spot = fixed.from_px(game_overworld.built.obj_pos[rock]);
        test_util.feet_at(&game, spot - fixed.from_px(.{ 26, -8 }));
        game.player.dir = .right;
        ticks(&game, .empty, 2);
        if (move == .light3) try chained_to(&game, .light3) else ticks(&game, attack, 2);
        var stops: usize = 0;
        var was: u8 = 0;
        for (0..40) |_| {
            ticks(&game, .empty, 1);
            if (game.juice.hit_stop > was) stops += 1;
            was = game.juice.hit_stop;
        }
        try t.expect(stops <= 1);
    }
}

fn screen(game: *const Game) [2]f32 {
    const iron = &game.runs.anchor.iron;
    return .{ iron.at[0], iron.at[1] - iron.up };
}

test "anchor: on the screen it never jumps, at any level and side, whatever it goes on into" {
    const Part = struct { actions: Actions, ticks: usize };
    for (1..4) |level| for (dirs) |dir| {
        const ahead = test_util.press(key(dir));
        const scripts = [_][6]Part{
            .{
                .{ .actions = attack, .ticks = 3 }, .{ .actions = .empty, .ticks = 38 },
                .{ .actions = attack, .ticks = 3 }, .{ .actions = .empty, .ticks = 28 },
                .{ .actions = attack, .ticks = 3 }, .{ .actions = .empty, .ticks = 140 },
            },
            .{
                .{ .actions = attack, .ticks = 100 }, .{ .actions = .empty, .ticks = 90 },
                .{ .actions = heavy, .ticks = 40 },   .{ .actions = .empty, .ticks = 90 },
                .{ .actions = ahead, .ticks = 30 },   .{ .actions = .empty, .ticks = 50 },
            },
            .{
                .{ .actions = ahead, .ticks = 30 },  .{ .actions = attack, .ticks = 3 },
                .{ .actions = .empty, .ticks = 45 }, .{ .actions = ahead, .ticks = 30 },
                .{ .actions = heavy, .ticks = 60 },  .{ .actions = ahead, .ticks = 90 },
            },
        };
        for (scripts, 0..) |script, n| {
            var game = sailor(@intCast(level), dir);
            var last = screen(&game);
            for (script, 0..) |part, p| for (0..part.ticks) |tick| {
                const was = game.runs.anchor.iron;
                ticks(&game, part.actions, 1);
                const now = screen(&game);
                const far = @sqrt((now[0] - last[0]) * (now[0] - last[0]) +
                    (now[1] - last[1]) * (now[1] - last[1]));
                errdefer std.debug.print("{d} {t}, {d} {d} {d}: {t} {t} {d} px\n", .{
                    level, dir, n, p, tick, game.runs.anchor.phase, game.player.move, far,
                });
                // a blow is as quick as its strip: a frame of it is this far
                const strikes = game.runs.anchor.iron.smears or game.player.move == .light3;
                try t.expect(far < @as(f32, if (strikes) 30 else 14));
                last = now;
                // nor does it snap round its shank as it comes to rest at his back
                const iron = game.runs.anchor.iron;
                const rests = iron.where == .back and was.marked;
                if (rests) try t.expect(@abs(iron.turn.spread().out[1]) < 0.2);
                const rises = game.runs.anchor.phase == .stands and was.where == .towed;
                if (rises) try t.expectApproxEqAbs(was.turn.roll, iron.turn.roll, 8);
            };
        }
    };
}

const Root = struct { game: *Game };
const keys = [_]Action{ .attack, .attack, .attack, .heavy, .heavy, .heavy, .roll, .swap };
const sticks = [_]Action{ .left, .right, .up, .down };

// any keys, some ticks each
fn mashed(random: std.Random, held: *Actions) Actions {
    if (random.uintLessThan(u8, 18) != 0) return held.*;
    held.* = .empty;
    const pressed = random.uintLessThan(usize, 2 * keys.len);
    if (pressed < keys.len) held.insert(keys[pressed]);
    const way = random.uintLessThan(usize, 2 * sticks.len);
    if (way < sticks.len) held.insert(sticks[way]);
    return held.*;
}

test "anchor: any keys, any foes: on its chain, in no wall; restored it runs on the same" {
    var buf: [dump.size(Root)]u8 = undefined;
    for ([_]Kind{ .crab, test_util.big, .grazer }) |kind| for (0..8) |seed| {
        var random = std.Random.DefaultPrng.init(seed);
        var held: Actions = .empty;
        const level: u2 = @intCast(1 + seed % 3);
        var game = sailor(level, dirs[seed % 4]);
        test_wheel.placed(&game, kind, 4, .{ .{ 30, 0 }, .{ 50, 6 }, .{ -30, 0 }, .{ 80, -6 } });
        if (seed % 2 == 1) walled(&game, .right, 48);
        for (0..4) |i| {
            game.mobs.timer[i] = 5;
            if (i % 2 == 0) game.mobs.shield[i].heat();
        }
        var restored = Game.init_plain();
        for (0..900) |tick| {
            if (tick == 450) {
                var writer: std.Io.Writer = .fixed(&buf);
                try dump.write(&writer, Root{ .game = &game });
                _ = try dump.read(writer.buffered(), Root{ .game = &restored });
            }
            game.vitals.health = @max(game.vitals.health, 80);
            restored.vitals.health = game.vitals.health;
            const pressed = mashed(random.random(), &held);
            // back to this hat after a while in another
            if (tick % 150 == 0) for ([_]*Game{ &game, &restored }) |one| {
                const free = one.player.mode != .swap and one.player.mode != .attack;
                if (free) one.player.hats.set = .navy;
            };
            ticks(&game, pressed, 1);
            errdefer std.debug.print("{t} seed {d} tick {d}\n", .{ kind, seed, tick });
            try holds_true(&game);
            if (tick < 450) continue;
            ticks(&restored, pressed, 1);
            try t.expectEqual(game.player.pos, restored.player.pos);
            try t.expectEqual(game.runs.anchor.ground, restored.runs.anchor.ground);
            try t.expectEqual(game.runs.anchor.phase, restored.runs.anchor.phase);
        }
    };
}

fn holds_true(game: *Game) !void {
    const anchor = &game.runs.anchor;
    const scene = game.make_scene();
    const carries = game.player.hats.set == .navy;
    errdefer std.debug.print("{t} {t} {t} {d} of {d} ground {any} feet {any}\n", .{
        anchor.phase,  game.player.mode, game.player.move, game.player.mode_ticks, anchor.age,
        anchor.ground, feet(game),
    });
    try t.expectEqual(anchor.dive != null, anchor.iron.where == .under);
    if (!carries) return;
    try t.expect(swim.open_at(scene, anchor.ground));
    // thrown off it he flies a little farther than the chain, it springs where it is
    const drives = game.player.mode == .attack and
        game.player.move == fight_form_pirate_anchor.drives;
    const springs = anchor.phase == .risen and anchor.age <= Spring.at + 1;
    const off = springs or (anchor.dive != null and !drives);
    const slack: f32 = if (off) 32 else 14;
    try t.expect(plane_far(game) < Drive.reach[game.player.gain] + slack);
    try t.expectEqual(anchor.iron.where == .back, anchor.phase == .back);
    if (anchor.dive) |*dive| {
        try t.expect(dive.stage >= 1 and dive.stage <= game.player.gain + 1);
        try t.expect(dive.hump >= 0 and dive.hump < 2);
        try t.expect(@abs(dive.speed[0]) < 2 and @abs(dive.speed[1]) < 2);
        const attacks = game.player.mode == .attack;
        try t.expect(attacks or anchor.phase == .spring or game.vitals.hurt_cool > 0);
    }
    for (anchor.iron.past[0..anchor.iron.pasts]) |*past| try t.expect(std.math.isFinite(past.up));
    if (anchor.rope) |*rope| for (rope.points) |point| {
        try t.expect(std.math.isFinite(point[0]) and point[1] >= 0);
    };
    try t.expect(std.math.isFinite(anchor.iron.at[0]) and anchor.high >= -3 and anchor.high < 90);
}

fn marked(game: *const Game, kind: Breaks.Kind) ?u2 {
    var out: ?u2 = null;
    for (&game.runs.anchor.marks.list) |*mark| {
        if (mark.live and mark.kind == kind) out = mark.stage;
    }
    return out;
}

test "anchor: what comes off it goes on, a big one struck trembles, only the sink breaks dry" {
    for (1..4) |level| {
        var game = sailor(@intCast(level), .right);
        const anchor = &game.runs.anchor;
        ticks(&game, test_util.press(.right), 60);
        var pieces: usize = 0;
        for (&anchor.shed.pieces) |*piece| pieces += @intFromBool(piece.age < 40);
        try t.expect(pieces > 0);

        game = sailor(@intCast(level), .right);
        ticks(&game, attack, 2);
        try chained_to(&game, .light3);
        stands(&game, test_util.big, 1, .{.{ 32, 0 }});
        try until(&game, .empty, .light3, Over.lands);
        try t.expectEqual(0, anchor.shaken.?.mob);
        try t.expect(game.tick - anchor.shaken.?.tick <= 1);
        try t.expectEqual(@as(u2, @intCast(level)), marked(&game, .hole).?);

        game = try dives(@intCast(level), .right);
        try t.expectEqual(0, marked(&game, .hole).?);
        try t.expectEqual(null, anchor.shaken);
        // the drops go on under the grass, before the hump
        const last = anchor.shed.last;
        ticks(&game, with(heavy, .right), 20);
        try t.expect(anchor.shed.last[0] > last[0]);
    }
}

test "anchor: carried far off in the hold he has it at his back, nothing stays in the ground" {
    var game = try dives(3, .right);
    ticks(&game, with(heavy, .right), 40);
    game.player.set_mode(.idle);
    game.player.place(game.player.pos + fixed.from_px(.{ 0, 320 }));
    ticks(&game, .empty, 2);
    const anchor = &game.runs.anchor;
    try t.expectEqual(.back, anchor.phase);
    try t.expectEqual(.back, anchor.iron.where);
    try t.expectEqual(null, anchor.dive);
    ticks(&game, test_util.press(.swap), 1);
    try t.expectEqual(.swap, game.player.mode);
}

test "anchor: a blow lights three links, however many it strikes; off his hands none" {
    var game = sailor(3, .right);
    stands(&game, .crab, 3, .{ .{ 40, 0 }, .{ 50, 8 }, .{ 50, -8 } });
    ticks(&game, attack, 2);
    try until(&game, .empty, .light1, Swing.to);
    for (0..3) |i| try t.expect(lost(&game, i) > 0);
    try t.expectEqual(1, game.runs.anchor.lit);
    try t.expectEqual(1, left_of(&game, .links));

    // changed back the wave runs on, no hand holds a link
    game = sailor(3, .right);
    try until(&game, attack, fight_form_pirate_anchor.ends, 0);
    while (game.runs.anchor.wave == null) ticks(&game, attack, 1);
    const links = left_of(&game, .links);
    game.player.set_mode(.idle);
    game.player.form = .human;
    stands(&game, .crab, 1, .{.{ 118, 0 }});
    ticks(&game, .empty, 30);
    try t.expect(lost(&game, 0) > 0);
    try t.expectEqual(links, left_of(&game, .links));
}

fn left_of(game: *const Game, kind: Breaks.Kind) usize {
    var out: usize = 0;
    for (&game.runs.anchor.marks.list) |*mark| out += @intFromBool(mark.live and mark.kind == kind);
    return out;
}

test "anchor: a big one at the chain's end pulls it no farther, one gone elsewhere is let go" {
    for (1..4) |level| {
        var game = try dives(@intCast(level), .right);
        const reach = Drive.reach[level - 1];
        const drives = with(heavy, .right);
        ticks(&game, drives, 70);
        stands(&game, test_util.big, 1, .{.{ plane_far(&game) + 9, 0 }});
        ticks(&game, drives, 2);
        const anchor = &game.runs.anchor;
        try t.expectEqual(@as(?u8, 0), anchor.dive.?.tips);
        for (0..40) |_| {
            ticks(&game, drives, 1);
            try t.expect(plane_far(&game) < reach + 1.5);
        }
        const stood = anchor.ground;
        puts(&game, 0, .{ stood[0], stood[1] + 90 });
        ticks(&game, heavy, 1);
        try t.expectEqual(null, anchor.dive.?.tips);
        try t.expectApproxEqAbs(stood[1], anchor.ground[1], 2);
    }
}

test "anchor: before the water it sinks at its edge, not under his feet" {
    var game = sailor(2, .right);
    const edge = try shore(&game);
    test_util.feet_at(&game, fixed.from_floats(.{ edge[0] - 12, edge[1] }));
    const ahead = swim.digs(game.make_scene(), feet(&game), .{ Sink.ahead_px, 0 }).at[0];
    try t.expectApproxEqAbs(edge[0] + 6, ahead, 1.5);
}

test "anchor: struck as it springs at the first level it comes home before it sinks again" {
    var game = try dives(1, .right);
    ticks(&game, .empty, 4);
    while (game.runs.anchor.phase != .lies) {
        game.vitals.stamina = 0;
        game.vitals.stamina_rest = 40;
        game.step(.empty);
    }
    ticks(&game, heavy, 1);
    try t.expectEqual(.home, game.runs.anchor.phase);
    try until_phase(&game, .empty, .sinks);
}

test "anchor: a jerk leaves him a px off his place, wherever the stick takes it then" {
    var game = try dives(3, .right);
    const from = game.player.pos;
    for (0..6) |k| {
        var tugged: f32 = 0;
        // off right as it has him pulled, round to his other side
        const Shows = fight_form_pirate_anchor.Shows;
        for (0..80) |_| {
            if (game.player.niche.anchor.steer == Shows.dug_in) break;
            ticks(&game, heavy, 1);
            tugged = @max(tugged, @abs(game.runs.anchor.pull));
        } else return error.NeverCame;
        try t.expect(tugged > 5 and left_of(&game, .dirt) > 0);
        const aside: Action = if (k % 2 == 0) .down else .up;
        const over: Action = if (k % 2 == 0) .left else .right;
        ticks(&game, with(with(heavy, aside), over), 60);
        ticks(&game, with(heavy, over), 40);
    }
    ticks(&game, with(heavy, .up), 30);
    try t.expect(fixed.within(from, game.player.pos, fixed.one + 2));
}

fn drawn_crown(game: *const Game) [2]f32 {
    const iron = &game.runs.anchor.iron;
    const long = fight_form_pirate_anchor.long[game.player.gain] * iron.turn.long;
    const angle = std.math.degreesToRadians(-iron.turn.pitch);
    return .{
        iron.at[0] + @as(f32, @floatCast(@cos(angle) * long)),
        iron.at[1] + @as(f32, @floatCast(@sin(angle) * long)),
    };
}

test "anchor: up the field the ground breaks towards where its crown is drawn, else under it" {
    for (1..4) |level| for (dirs) |dir| {
        const ahead = ([_]f32{ 29, 32, 36 })[level - 1];
        for ([_]combat.Move{ .light3, fight_form_pirate_anchor.ends }) |move| {
            var game = sailor(@intCast(level), dir);
            if (move == .light3) {
                try chained_to(&game, .light3);
                try until(&game, .empty, .light3, Over.lands);
            } else {
                try until(&game, attack, move, if (level == 1) 0 else 4);
            }
            const kind: Breaks.Kind = if (move == .light3 or level == 1) .hole else .slab;
            const at = for (&game.runs.anchor.marks.list) |*mark| {
                if (mark.live and mark.kind == kind) break mark.at;
            } else return error.NoMark;
            const place = frame_of(&game).own(at);
            if (dir != .up) {
                if (move == .light3) try t.expectApproxEqAbs(0, place[1], 6);
                if (move == .light3) try t.expectApproxEqAbs(ahead, place[0], 6);
                continue;
            }
            const drawn = drawn_crown(&game);
            errdefer std.debug.print("{d} {t}: {any} drawn {any} feet {any}\n", .{
                level, move, at, drawn, feet(&game),
            });
            try t.expect(@abs(drawn[0] - at[0]) < 12);
            const straight = feet(&game)[0];
            try t.expect(@abs(drawn[0] - at[0]) < 0.6 * @abs(drawn[0] - straight) + 1);
        }
    };
}

test "anchor: up the field whom its drawn crown covers is struck, by both lights" {
    for (1..4) |level| for ([_]combat.Move{ .light1, .light3 }) |move| {
        var where: [2]f32 = undefined;
        for (0..2) |run| {
            var game = sailor(@intCast(level), .up);
            const lands: u32 = if (move == .light1) Swing.to - 1 else Over.lands;
            if (move == .light1) ticks(&game, attack, 2) else try chained_to(&game, .light3);
            if (run == 1) {
                stands(&game, .crab, 1, .{.{ 0, 0 }});
                puts(&game, 0, where);
            }
            try until(&game, .empty, move, lands);
            const crown = drawn_crown(&game);
            where = .{ crown[0], crown[1] + 6 };
            errdefer std.debug.print("{d} {t}: {any}\n", .{ level, move, where });
            if (run == 1) try t.expect(lost(&game, 0) > 0);
        }
    };
}

test "anchor: a level drives it quicker, a stage turns it slower, down the field it is slower" {
    const steered = 20;
    for (Drive.pace, 1..) |pace, level| for ([_]Dir{ .right, .down }) |way| {
        var game = try dives(@intCast(level), .right);
        ticks(&game, with(heavy, key(way)), steered);
        const dive = &game.runs.anchor.dive.?;
        const share = 1 - std.math.pow(f32, 1 - Drive.turns[0], steered);
        const down = way == .down;
        const full = if (down) pace * Drive.down_share else pace;
        try t.expectApproxEqAbs(full * share, dive.speed[@intFromBool(down)], 0.01);
        try t.expect(!dive.taut);
        ticks(&game, with(heavy, key(way)), 60);
        try t.expect(dive.taut);
    };
    for (Drive.turns, Drive.opens, 1..) |turn, held, stage| {
        var game = try dives(3, .right);
        const dive = &game.runs.anchor.dive.?;
        dive.held = held;
        ticks(&game, heavy, 1);
        try t.expectEqual(stage, dive.stage);
        // it swells, its links light up
        try t.expectEqual(stage > 1, dive.swell > 0.3);
        try t.expectEqual(stage, game.runs.anchor.lit);
        ticks(&game, with(heavy, .right), 5);
        const share = 1 - std.math.pow(f32, 1 - turn, 5);
        try t.expectApproxEqAbs(Drive.pace[2] * share, dive.speed[0], 0.01);
        ticks(&game, with(heavy, .right), 40);
        try t.expect(left_of(&game, .slab) > 0);
    }
}

test "anchor: he turns to it from the side later than back again" {
    for ([_]Dir{ .right, .down }) |dir| {
        var game = try dives(3, .right);
        game.runs.anchor.ground = .{ feet(&game)[0] + 30, feet(&game)[1] + 42 * Frame.flat };
        game.player.dir = dir;
        ticks(&game, heavy, 1);
        try t.expectEqual(dir, game.player.dir);
    }
}

test "anchor: who flies over the hump flies on, thrown by the spring he is free as he lands" {
    var game = try dives(3, .right);
    const anchor = &game.runs.anchor;
    stands(&game, .crab, 1, .{frame_of(&game).own(anchor.ground)});
    anchor.tosses.fling(test_util.context(&game), 0, .{
        .way = .{ fixed.one, 0 },
        .px = 0,
        .up = 40,
        .ticks = 40,
    });
    ticks(&game, heavy, 14);
    try t.expect(!anchor.dive.?.riders.isSet(0));

    ticks(&game, heavy, Drive.opens[2]);
    stands(&game, .crab, 1, .{frame_of(&game).own(anchor.ground)});
    ticks(&game, .empty, 1);
    while (anchor.dive != null) ticks(&game, .empty, 1);
    try t.expect(game.juice.impact > 0);
    while (anchor.tosses.list[0].live or anchor.tosses.list[1].live) ticks(&game, .empty, 1);
    try t.expect(game.mobs.state[0] != .stagger);
    // out of it the anchor goes home at once
    game = try dives(2, .right);
    ticks(&game, .empty, 1);
    while (anchor.phase == .spring or anchor.phase == .risen) ticks(&game, .empty, 1);
    try t.expectEqual(.home, anchor.phase);
}

test "anchor: the whirl meets who stands close, nobody before it has come round" {
    for (1..4) |level| for (dirs) |dir| {
        var game = sailor(@intCast(level), dir);
        try until(&game, attack, fight_form_pirate_anchor.whirls, 0);
        stands(&game, .crab, 2, .{ .{ 8, 0 }, .{ -24, 24 } });
        while (game.player.move == fight_form_pirate_anchor.whirls) {
            const yaw = fight_form_pirate_anchor.Whirl.held(level - 1, game.player.mode_ticks).yaw;
            if (yaw >= 80) try t.expectEqual(0, lost(&game, 0) + lost(&game, 1));
            ticks(&game, attack, 1);
        }
        try t.expect(lost(&game, 0) > 0);
    };
}

test "anchor: it takes him along as it flies out, its wave strikes whom it struck itself" {
    var game = sailor(3, .right);
    try until(&game, attack, fight_form_pirate_anchor.ends, 0);
    const from = feet(&game)[0];
    const anchor = &game.runs.anchor;
    test_wheel.placed(&game, .crab, 1, .{.{ 0, 0 }});
    for (0..End.wave_from + End.wave_apart) |_| {
        puts(&game, 0, leads.on_shank(anchor, 2, 1));
        ticks(&game, attack, 1);
    }
    const harm = fight_form_pirate_anchor.harm;
    try t.expectEqual(harm.fling[2] + harm.wave, lost(&game, 0));
    ticks(&game, attack, End.flies - End.wave_from - End.wave_apart - 1);
    try t.expect(frame_of(&game).own(anchor.ground)[0] < End.drags_px + 1);
    try t.expect(feet(&game)[0] > from + 4);
}

test "anchor: its chain, its furrow go by strip frames; at his back no link is lit" {
    var game = sailor(3, .right);
    const anchor = &game.runs.anchor;
    ticks(&game, test_util.press(.right), 60);
    var last: ?u32 = null;
    for (0..anchor.track.list.len) |i| {
        const piece = anchor.track.at(i);
        if (!piece.live) continue;
        if (last) |tick| try t.expectEqual(2, piece.tick - tick);
        last = piece.tick;
    }
    try t.expect(last != null);

    game = sailor(3, .right);
    stands(&game, .crab, 1, .{.{ 40, 0 }});
    ticks(&game, attack, 2);
    try until(&game, .empty, .light1, Swing.to);
    try t.expect(anchor.lit > 0);
    try until_phase(&game, .empty, .back);
    ticks(&game, .empty, 2);
    try t.expectEqual(0, anchor.lit);
}

test "anchor: thrown off where it lies he takes it along on its chain" {
    for (1..4) |level| {
        var game = sailor(@intCast(level), .right);
        ticks(&game, attack, 2);
        try until(&game, .empty, .light1, Swing.ticks + 2);
        game.player.set_mode(.idle);
        for (0..6) |_| {
            game.player.place(game.player.pos - fixed.from_px(.{ 14, 0 }));
            ticks(&game, .empty, 1);
            try t.expect(plane_far(&game) < Drive.reach[level - 1] + 1);
        }
    }
}
