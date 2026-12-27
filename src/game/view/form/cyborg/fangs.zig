//! the cyborg's fangs as drawn on the world

const std = @import("std");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const combat = @import("../../../fight/combat.zig");
const Fangs = @import("../../../system/weapon/Fangs.zig");
const fight_form_cyborg_fangs = @import("../../../fight/form/cyborg/fangs.zig");
const hands_fangs = @import("../../../art/form/cyborg/hands/fangs.zig");
const fang_blade = @import("../../../art/form/cyborg/fangs/fang_blade.zig");
const teeth = @import("../../../art/form/cyborg/fangs/teeth.zig");
const lines = @import("../../../art/form/cyborg/fangs/lines.zig");
const blink = @import("../../blink.zig");
const hand_grip = @import("hand_grip.zig");
const thrown = @import("fangs/thrown.zig");

/// the most sprites a frame, the test below finds the worst
pub const max_sprites = 800;

const over_body = 0.02;
const under_all = 12;
const furrow_ticks = 76;

pub fn add(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    body: layout.Sprite,
    feet_key: f32,
) void {
    const run = &game.runs.fangs;
    if (!run.awake) return;
    const player = &game.player;
    const level: usize = @min(player.gain, 2);
    const pen = layer.pen();
    const cam: [2]f32 = .{ @floatFromInt(layer.corner[0]), @floatFromInt(layer.corner[1]) };
    ploughed(pen, run, game.tick, level);
    layer.put(sorted, feet_key - under_all);
    layer.begin(cam);
    const now = spinner(game);
    if (now) |ring| lines.ring(pen, ring, .back);
    ghosts(pen, game, body);
    layer.put(sorted, feet_key - over_body);
    layer.begin(cam);
    if (now) |ring| lines.ring(pen, ring, .front);
    held(pen, game, body, level);
    stuck(pen, game, body, level);
    moved(pen, game, level);
    struck(pen, run, game.tick, level, feet_key);
    if (now) |ring| thrown.mown(pen, ring);
    thrown.ploughed(pen, run, game.tick);
    thrown.clashes(pen, run, game.tick);
    layer.put(sorted, feet_key + over_body);
    thrown.scars(sorted, layer, game, cam);
}

fn spinner(game: *const Game) ?lines.Ring {
    const run = &game.runs.fangs;
    const player = &game.player;
    if (!run.spins or player.mode != .attack) return null;
    const now = Fangs.spin_of(run.turn, player.gain, player.spec(), player.mode_ticks);
    const feet = fixed.to_float(player.feet_middle());
    const before = @min(run.turn, 5) + @as(usize, now.slow);
    const part = @as(f64, @floatFromInt(now.age + 1)) / @as(f64, @floatFromInt(now.pace));
    return .{
        .at = .{ @round(feet[0]), @round(feet[1]) - 9 },
        .level = @min(player.gain, 2),
        .turn = before,
        .age = now.age,
        .pace = now.pace,
        .degrees = 360 * (@as(f64, @floatFromInt(before)) + part),
        .slowing = now.slow > 0,
        .last = now.slow == 2,
        .r = if (player.gain == 2) 24 else 21,
        .ground = feet[1],
    };
}

/// the two fangs in his hands, one short for each that sticks in a foe
fn held(pen: anytype, game: *const Game, body: layout.Sprite, level: usize) void {
    const player = &game.player;
    const run = &game.runs.fangs;
    if (player.mode != .attack or run.spins or blink.off(game)) return;
    const winds = player.mode_ticks < player.spec().windup;
    // back low as he winds up, ahead as he bites
    const angles: [2]f64 = if (winds) .{ 184, 174 } else .{ 24, -26 };
    for ([2]@TypeOf(hands_fangs.hands).Which{ .fist, .other }, 0..) |which, k| {
        if (run.stuck[1 - k].live or (k == 1 and run.flight.live)) continue;
        const at = hand_grip.at(.fangs, &hands_fangs.hands, which, body, player.dir) orelse return;
        const deg = hand_grip.turned(player.dir, angles[k]);
        const hook: f64 = if ((k == 1) != (player.dir == .left)) -1 else 1;
        teeth.fang(pen, at, deg, 1, hook, false, teeth.looks[level]);
    }
}

const on_the_line = [_]combat.Move{
    .heavy,
    fight_form_cyborg_fangs.drags,
    fight_form_cyborg_fangs.slings,
    fight_form_cyborg_fangs.swings,
};

/// the fang in a foe: seen as long as it stays; in tow the line leads to his hand
fn stuck(pen: anytype, game: *const Game, body: layout.Sprite, level: usize) void {
    const run = &game.runs.fangs;
    const player = &game.player;
    const look = teeth.looks[level];
    const tows = player.mode == .attack and
        std.mem.findScalar(combat.Move, &on_the_line, player.move) != null;
    for (run.stuck, 0..) |fang, k| {
        if (!fang.live) continue;
        const middle = fixed.to_float(game.mobs.middle(fang.mob));
        const at: [2]f64 = .{ middle[0], middle[1] };
        if (tows) {
            const which: @TypeOf(hands_fangs.hands).Which = if (k == 0) .fist else .other;
            const hand = hand_grip.at(.fangs, &hands_fangs.hands, which, body, player.dir) orelse
                hand_grip.feet_of(body);
            const side: f64 = if (hand[0] > at[0]) 5 else -5;
            lines.leash(pen, hand, .{ at[0] + side, at[1] }, 0, game.tick / 2, false, look);
            continue;
        }
        const hums: f64 = if (fang.left / 4 % 2 == 0) 3 else -3;
        const deg = hand_grip.turned(player.dir, 58) + hums;
        teeth.fang(pen, fang_blade.tip(at, deg, -10), deg, 1, 1, fang.left % 24 < 6, look);
    }
}

/// the jaws, the pull's streak, the fang on its way
fn moved(pen: anytype, game: *const Game, level: usize) void {
    const run = &game.runs.fangs;
    const player = &game.player;
    if (player.mode != .attack) return;
    const look = teeth.looks[level];
    const ticks = player.mode_ticks;
    const feet = fixed.to_float(player.feet_middle());
    const way = player.dir.ahead();
    const heart: [2]f64 = .{ feet[0], feet[1] - 9 };
    const flat: f64 = if (player.dir == .left) -1 else 1;
    if (player.move == fight_form_cyborg_fangs.bites) for (0..if (level > 0) 2 else 1) |snap| {
        const shut = fight_form_cyborg_fangs.shut_at + 10 * snap;
        if (ticks < shut) continue;
        const more: f64 = @floatFromInt(2 * snap);
        const at: [2]f64 = .{ heart[0] + way[0] * 20, heart[1] + way[1] * 20 };
        teeth.jaws(pen, at, flat, (ticks - shut) / 2, .{
            .size = 18 + more,
            .teeth = 2 + level,
            .ground = feet[1] + 24,
        }, look);
    };
    const pulls = player.move == fight_form_cyborg_fangs.pulls and ticks >= 8;
    const leaps = player.move == .heavy and ticks >= 18;
    if (pulls or leaps) {
        const from = fixed.to_float(run.from);
        const age = (ticks - @as(u32, if (pulls) 8 else 18)) / 2;
        teeth.streak(pen, .{ from[0], from[1] - 8 }, heart, age, 5, look);
        thrown.started(pen, .{ from[0], from[1] }, way, age);
    }
    if (!run.flight.live) return;
    const at = fixed.to_float(run.flight.at);
    const age = (game.tick - run.flight.tick) / 2;
    teeth.flying(pen, heart, .{ at[0], at[1] - 9 }, age, 5, at[1] + 8, look);
}

// two copies behind him while the pull or the leap carries him, a straight even way
fn ghosts(pen: anytype, game: *const Game, body: layout.Sprite) void {
    const player = &game.player;
    if (player.mode != .attack) return;
    const pulls = player.move == fight_form_cyborg_fangs.pulls;
    if (!pulls and player.move != .heavy) return;
    const starts: u32 = if (pulls) 6 else fight_form_cyborg_fangs.leap_windup;
    const flies: u32 = if (pulls) 8 else 10;
    const age = player.mode_ticks -| starts;
    if (player.mode_ticks < starts or age >= flies + 6) return;
    const from = fixed.to_float(game.runs.fangs.from);
    const feet = fixed.to_float(player.feet_middle());
    const gone: f64 = @floatFromInt(@min(age + 1, flies));
    for ([_]palette.Color{ .purple, .navy }, 1..) |color, back| {
        const late: f64 = @floatFromInt(4 * back);
        const then = @max(0, @as(f64, @floatFromInt(age + 1)) - late);
        const short = 1 - @min(1, then / gone);
        const off: [2]f64 = .{ (from[0] - feet[0]) * short, (from[1] - feet[1]) * short };
        const far = @max(@abs(off[0]), @abs(off[1]));
        if (far < 5 * @as(f64, @floatFromInt(back))) continue;
        const keep = 0.6 - 0.15 * @as(f64, @floatFromInt(back));
        hand_grip.ghost(pen, player, body, off, color, keep);
    }
}

fn struck(pen: anytype, run: *const Fangs, tick: u32, level: usize, ground: f64) void {
    const mark = run.mark;
    if (!mark.live or tick - mark.tick > 32) return;
    const look = teeth.looks[level];
    const age = (tick - mark.tick) / 2;
    const at: [2]f64 = .{ mark.x, mark.y };
    const big: f64 = @floatFromInt(mark.big);
    const embers = if (mark.big > 1) look.embers else look.embers[1..];
    if (mark.big > 1) teeth.wound(pen, at, age, 10, if (mark.big > 2) 21 else 14, look);
    if (mark.big < 3) fang_blade.rays(pen, at, age, 7, 4 + 2 * big, embers);
    fang_blade.bits(pen, age, .{
        .at = at,
        .n = 3 + 3 * @as(usize, mark.big),
        .seed = mark.tick,
        .dir = -40,
        .spread = 60,
        .far = 12 + 6 * big,
        .ramp = embers,
        .shape = look.shape,
        .floor = ground + 4,
    });
}

fn ploughed(pen: anytype, run: *const Fangs, tick: u32, level: usize) void {
    for (&run.spots, 0..) |*spot, seed| {
        if (!spot.live or tick - spot.tick > furrow_ticks) continue;
        const age = @as(f64, @floatFromInt(tick - spot.tick)) / 2;
        const x = @round(spot.x);
        for (0..3) |k| {
            const px = x + @as(f64, @floatFromInt(k)) - 1;
            const col: usize = @intFromFloat(@max(0, px));
            lines.furrow(pen, px, @round(spot.y), age, col, 1, level, seed % 2);
        }
    }
}

test "fangs: spinner, drag, bite and throw at every level and tick within their sprites" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    var most: usize = 0;
    for (0..3) |gain| for (0..4) |dir| for ([_]bool{ false, true }) |heavy| {
        var game: Game = .init();
        game.player.form = .cyborg;
        game.player.arms.held = .fangs;
        game.skilltree.arms_undrawn = true;
        game.skilltree.put_arm_level(.fangs, @intCast(gain + 1));
        test_util.arena(&game, &.{.{ 40, 40 }}, &.{.crab});
        game.mobs.hp[0] = 9000;
        test_util.still(&game, 0);
        game.player.dir = @fromBackingInt(@intCast(dir));
        const ahead = game.player.dir.ahead();
        const back = fixed.from_floats(.{ ahead[0] * 26, ahead[1] * 26 });
        test_util.feet_at(&game, game.mobs.middle(0) - back);
        for (0..180) |tick| {
            const presses = if (heavy) tick < 90 else tick % 4 == 0 and tick < 120;
            game.step(if (presses) test_util.press(if (heavy) .heavy else .attack) else .empty);
            most = @max(most, drawn_sprites(&game));
        }
    };
    if (most > max_sprites) std.debug.print("WORST fangs {d}\n", .{most});
    try t.expect(most > 100 and most <= max_sprites);
}

fn drawn_sprites(game: *const Game) usize {
    const player_look = @import("../../../player/look.zig");
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(max_sprites * 4, 0) = .{};
    var sorted = buffers.sorted();
    const feet = fixed.to_float(game.player.feet_middle());
    layer.begin(.{ @max(0, feet[0] - 160), @max(0, feet[1] - 90) });
    const body = player_look.framed(&game.player, player_look.sprite(&game.player));
    add(&sorted, &layer, game, body, 0);
    return sorted.n;
}
