//! Shears in play (kb/design.txt Shears moves): the second snip, back hits, grip, the run through

const std = @import("std");
const Game = @import("../Game.zig");
const Fatigue = @import("../fight/Fatigue.zig");
const combat = @import("../fight/combat.zig");
const daggers = combat.daggers;
const Status = @import("Status.zig");
const Dir = @import("../art/art.zig").Dir;

/// the run through under way: px a tick of a plain dash, or the machine it runs past and the px
/// it may still carry the player
pub const Run = struct { px: f32 = 0, past: ?u8 = null, left: f32 = 0 };

/// the off hand's blade on a snip and the run through: a snip's second blade cuts again what the
/// first one cut; the run measures the machine ahead as its blades come out, carries the player
/// past it and turns round behind it (with none in reach a plain dash, no turn)
pub fn step(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .daggers or p.mode != .attack) return;
    const s = p.spec();
    if (daggers.snips(p.move) and p.mode_ticks == s.windup + daggers.second_cut) {
        game.swing = .{};
        game.cue(.shears_snip_off, game.kit().strike.get(p.move), 0);
    }
    if (p.move != .charged) return;
    if (p.mode_ticks == s.windup) game.shears = plan(game, s.active);
    if (s.out(p.mode_ticks)) {
        const ticks_left: f32 = @floatFromInt(s.windup + s.active - p.mode_ticks);
        const px = if (game.shears.past) |i| to_past(game, i) / ticks_left else game.shears.px;
        const ahead = Game.facing_vec(p.dir);
        game.shears.left -= px;
        p.move_by(.{ ahead[0] * px, ahead[1] * px }, &game.solid);
    }
    if (p.mode_ticks != s.windup + s.active) return;
    const i = game.shears.past orelse return;
    if (passed(game, i)) p.dir = turned(p.dir);
}

// the axis of the facing (0 across the screen, 1 down it) and its sign
fn axis_of(d: Dir) struct { a: usize, sign: f32 } {
    return switch (d) {
        .right => .{ .a = 0, .sign = 1 },
        .left => .{ .a = 0, .sign = -1 },
        .down => .{ .a = 1, .sign = 1 },
        .up => .{ .a = 1, .sign = -1 },
    };
}

// along the facing: a box's edge nearest and farthest ahead, as px along the run
fn span(box: [4]f32, a: usize, sign: f32) [2]f32 {
    const lo = box[a] * sign;
    const hi = (box[a] + box[a + 2]) * sign;
    return .{ @min(lo, hi), @max(lo, hi) };
}

// px still to run to end `run_past` beyond machine i's far edge where it stands now (a struck
// one is knocked on ahead), never back and never past the run's most
fn to_past(game: *const Game, i: u8) f32 {
    const ax = axis_of(game.player.dir);
    const me = span(game.player.feet(), ax.a, ax.sign);
    const far = span(game.robots.body_of(i), ax.a, ax.sign)[1];
    return std.math.clamp(far + daggers.run_past - me[0], 0, game.shears.left);
}

// the nearest live machine whose near edge lies within the run's reach in its lane (the run
// then aims past it); none, a plain dash
fn plan(game: *const Game, ticks: u16) Run {
    const p = &game.player;
    const ax = axis_of(p.dir);
    const across = 1 - ax.a;
    const feet = p.feet();
    const me = span(feet, ax.a, ax.sign);
    const lane = [2]f32{ feet[across], feet[across] + feet[across + 2] };
    var best: ?u8 = null;
    var best_gap = std.math.floatMax(f32);
    for (0..game.robots.n) |i| {
        if (!game.robots.alive(i)) continue;
        const body = game.robots.body_of(i);
        if (body[across] >= lane[1] or body[across] + body[across + 2] <= lane[0]) continue;
        const it = span(body, ax.a, ax.sign);
        const gap = it[0] - me[1];
        if (it[1] <= me[1] or gap > daggers.run_reach or gap >= best_gap) continue;
        best = @intCast(i);
        best_gap = gap;
    }
    const plain = daggers.run_px / @as(f32, @floatFromInt(ticks));
    return .{ .px = plain, .past = best, .left = daggers.run_most };
}

// the player's back edge has gone past machine i's far edge
fn passed(game: *const Game, i: usize) bool {
    const ax = axis_of(game.player.dir);
    const me = span(game.player.feet(), ax.a, ax.sign);
    return me[0] > span(game.robots.body_of(i), ax.a, ax.sign)[1];
}

/// a Shears blow from `from` lands in machine i's back (before the blow turns it round)
pub fn behind(game: *const Game, i: usize, from: [2]f32) bool {
    if (game.player.fighter() != .daggers) return false;
    const m = game.robots.middle(i);
    const away = unit(.{ m[0] - from[0], m[1] - from[1] });
    return Fatigue.face_of(away, game.robots.face[i]) == .back;
}

/// the damage of a blow, twice as deep into the back
pub fn damage(base: u8, back: bool) u8 {
    return if (back) base *| 2 else base;
}

/// a cut landed on machine i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub fn cut(game: *Game, i: usize, from: [2]f32, back: bool) void {
    const at = game.robots.middle(i)[0];
    if (back) game.play_at(.shears_back, at);
    if (back and game.tree.has_class_art(.shears)) {
        const max = Status.max_for(game.robots.kind[i], .stun);
        if (game.statuses.stun(.robot(i), max)) game.play_at(.shears_stun, at);
    }
    const m = game.player.move;
    if (m != .heavy and m != .heavy2) return;
    _ = game.robots.stagger(i, from);
    game.robots.pin(i, daggers.grip_ticks);
    game.play_at(.shears_grip, at);
}

// FIXME: Dir's opposite, written again in view/scene.zig: a Dir method in art/strip.zig
fn turned(d: Dir) Dir {
    return switch (d) {
        .down => .up,
        .up => .down,
        .right => .left,
        .left => .right,
    };
}

// FIXME: a copy of machines/robots/vec.zig unit (Boulderhead.zig has a third): use the one
fn unit(v: [2]f32) [2]f32 {
    const l = @sqrt(v[0] * v[0] + v[1] * v[1]);
    return if (l == 0) .{ 0, 0 } else .{ v[0] / l, v[1] / l };
}

const t = std.testing;
const world_mod = @import("../land/world.zig");
const util = @import("test_util.zig");

fn shears_at(g: *Game, dx: f32, robot_faces: [2]f32) void {
    _ = util.robot_target(g, dx);
    g.player.weapon = .daggers;
    g.robots.hp[0] = 200;
    g.robots.face[0] = robot_faces;
}

fn swing(g: *Game, key: @import("../player/input.zig").Action, ticks: usize) void {
    g.step(util.press(key));
    for (0..ticks) |_| g.step(.empty);
}

test "shears: a snip cuts twice, one blade then the other" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    swing(&g, .attack, 40);
    try t.expectEqual(200 - 2 * combat.spec(.daggers, .light1).damage, g.robots.hp[0]);
}

test "shears: a blow into a machine's back cuts twice as deep, its front as plain" {
    var front = Game.init_plain(&world_mod.overworld);
    shears_at(&front, 18, .{ -1, 0 });
    var back = Game.init_plain(&world_mod.overworld);
    shears_at(&back, 18, .{ 1, 0 });
    swing(&front, .attack, 40);
    swing(&back, .attack, 40);
    try t.expectEqual(2 * (200 - front.robots.hp[0]), 200 - back.robots.hp[0]);
}

test "shears: the scissor snap grips a machine: it stands still for the grip" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 18, .{ -1, 0 });
    g.robots.state[0] = .chase;
    const s = combat.spec(.daggers, .heavy);
    g.step(util.press(.heavy));
    var caught: usize = 0;
    for (0..s.total()) |k| {
        g.step(.empty);
        if (g.robots.hp[0] < 200) {
            caught = k;
            break;
        }
    }
    try t.expect(caught > 0);
    const at = g.robots.middle(0);
    for (0..daggers.grip_ticks - 1) |_| g.step(.empty);
    try t.expect(g.robots.state[0] == .stagger or g.robots.state[0] == .open);
    try t.expectEqual(at, g.robots.middle(0));
}

// holds the attack key into the charged heavy, then steps to the end of the run's active part
fn charged_run(g: *Game) void {
    for (0..combat.charge_full + 4) |_| g.step(util.press(.attack));
    const s = combat.spec(.daggers, .charged);
    g.step(.empty);
    while (g.player.move == .charged and g.player.mode_ticks <= s.windup + s.active)
        g.step(.empty);
}

// px the player's back edge ended past machine 0's far edge, run toward the right
fn beyond(g: *const Game) f32 {
    const feet = g.player.feet();
    const body = g.robots.body_of(0);
    return feet[0] - (body[0] + body[2]);
}

test "shears: the run through ends just past the machine ahead, however wide, and turns round" {
    for ([_]@import("../machines/robots.zig").Kind{ .grazer, .crab }) |kind| {
        var g = Game.init_plain(&world_mod.overworld);
        g.robots.kind[0] = kind;
        shears_at(&g, 30, .{ -1, 0 });
        charged_run(&g);
        try t.expectApproxEqAbs(daggers.run_past, beyond(&g), 1);
        try t.expectEqual(.left, g.player.dir);
        try t.expect(g.robots.hp[0] < 200);
    }
}

test "shears: with no machine in reach the run through is a plain dash, no turn" {
    var g = Game.init_plain(&world_mod.overworld);
    shears_at(&g, 30, .{ -1, 0 });
    g.robots.n = 0;
    const x = g.player.pos[0];
    charged_run(&g);
    try t.expectApproxEqAbs(x + daggers.run_px, g.player.pos[0], 1);
    try t.expectEqual(.right, g.player.dir);
}

test "shears: with Snap shut a back cut stuns the machine, lamp out; a front cut or level 1 none" {
    const levels = [_]u2{ 3, 3, 1 };
    const faces = [_][2]f32{ .{ 1, 0 }, .{ -1, 0 }, .{ 1, 0 } };
    const stuns = [_]bool{ true, false, false };
    for (levels, faces, stuns) |level, face, want| {
        var g = Game.init_plain(&world_mod.overworld);
        shears_at(&g, 18, face);
        g.tree.set_blade_level(.shears, level);
        g.step(util.press(.attack));
        var stunned = false;
        var heard = false;
        for (0..14) |_| {
            g.step(.empty);
            stunned = stunned or g.statuses.is_stunned(Status.Carrier.robot(0));
            heard = heard or g.sounds.contains(.shears_stun);
        }
        try t.expectEqual(want, stunned);
        try t.expectEqual(want, heard);
    }
}
