//! Shears in play: the second snip, back hits, grip, the run through
// kb/design/weapons.txt Shears moves

const std = @import("std");
const Game = @import("../../Game.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const combat = @import("../../fight/combat.zig");
const Status = @import("../fight/Status.zig");
const hits = @import("../fight/hits.zig");
const Dummy = @import("../../entities/Dummy.zig");
const Player = @import("../../Player.zig");
const overworld = @import("../../world/overworld.zig");

/// the run through under way: px a tick of a plain dash, or the mob or dummy it runs past and
/// the px it may still carry the player
pub const Run = struct { px: f32 = 0, past: ?hits.Target = null, left: f32 = 0 };

/// the off hand's blade on a snip and the run through: a snip's second blade cuts again what the
/// first one cut; the run measures the mob ahead as its blades come out, carries the player
/// past it and turns round behind it (with none in reach a plain dash, no turn)
pub fn lead(game: *Game) void {
    const p = &game.player;
    if (p.fighter() != .shears or p.mode != .attack) return;
    const s = p.spec();
    if (shears.snips(p.move) and p.mode_ticks == s.windup + shears.second_cut) {
        game.swing = .{ .second = true };
        game_sound.cue(game, .shears_snip_off, game_sound.sound_kit(game).strike.get(p.move), 0);
    }
    if (p.move != .charged) return;
    if (p.mode_ticks == s.windup) game.shears = plan(game, s.active);
    if (s.out(p.mode_ticks)) {
        const ticks_left: f32 = @floatFromInt(s.windup + s.active - p.mode_ticks);
        const past = game.shears.past;
        const px = if (past) |it| to_past(game, it) / ticks_left else game.shears.px;
        const ahead = p.dir.ahead();
        game.shears.left -= px;
        // the dummy's foot tile opens for the run's own steps past it
        const through = if (past) |it| it == .dummy else false;
        const foot = overworld.tile_index(overworld.baked.dummy + Dummy.foot_tile);
        if (through) game.solid[foot] = false;
        p.move_by(.{ ahead[0] * px, ahead[1] * px }, &game.solid);
        if (through) game.solid[foot] = true;
    }
    if (p.mode_ticks != s.windup + s.active) return;
    const past = game.shears.past orelse return;
    if (passed(game, past)) p.dir = p.dir.opposite();
}

// the axis of the facing (0 across the screen, 1 down it) and its sign
fn axis_of(d: engine.Strip.Dir) struct { a: usize, sign: f32 } {
    return switch (d) {
        .right => .{ .a = 0, .sign = 1 },
        .left => .{ .a = 0, .sign = -1 },
        .down => .{ .a = 1, .sign = 1 },
        .up => .{ .a = 1, .sign = -1 },
    };
}

// along the facing: a box's edge nearest and farthest ahead, as px along the run
fn span(box: [4]f32, a: usize, sign: f32) @Vector(2, f32) {
    const lo = box[a] * sign;
    const hi = (box[a] + box[a + 2]) * sign;
    return .{ @min(lo, hi), @max(lo, hi) };
}

// the body the run aims past: a mob's (a struck one is knocked on ahead) or the dummy's
fn body_of(game: *const Game, past: hits.Target) [4]f32 {
    return switch (past) {
        .mob => |i| game.mobs.body_of(i),
        .dummy => Dummy.body(overworld.baked.dummy),
        .object => unreachable,
    };
}

// px still to run to end `run_past` beyond the far edge of what the run aims past where it
// stands now, never back and never past the run's most
fn to_past(game: *const Game, past: hits.Target) f32 {
    const ax = axis_of(game.player.dir);
    const me = span(game.player.feet(), ax.a, ax.sign);
    const far = span(body_of(game, past), ax.a, ax.sign)[1];
    return std.math.clamp(far + shears.run_past - me[0], 0, game.shears.left);
}

// the run's lane across the facing and the player's span along it
const Lane = struct {
    a: usize,
    sign: f32,
    across: @Vector(2, f32),
    me: @Vector(2, f32),

    fn of(p: *const Player) Lane {
        const ax = axis_of(p.dir);
        const feet = p.feet();
        const x = 1 - ax.a;
        return .{
            .a = ax.a,
            .sign = ax.sign,
            .across = .{ feet[x], feet[x] + feet[x + 2] },
            .me = span(feet, ax.a, ax.sign),
        };
    }

    // px from the player's front edge to `body`'s near edge when it stands in the lane ahead
    // within the run's reach and nearer than `best`
    fn gap(lane: Lane, body: [4]f32, best: f32) ?f32 {
        const x = 1 - lane.a;
        if (body[x] >= lane.across[1] or body[x] + body[x + 2] <= lane.across[0]) return null;
        const it = span(body, lane.a, lane.sign);
        const px = it[0] - lane.me[1];
        if (it[1] <= lane.me[1] or px > shears.run_reach or px >= best) return null;
        return px;
    }
};

// the nearest live mob or the dummy whose near edge lies within the run's reach in its lane
// (the run then aims past it); none, a plain dash
fn plan(game: *const Game, ticks: u16) Run {
    const lane: Lane = .of(&game.player);
    var best: ?hits.Target = null;
    var best_gap = std.math.floatMax(f32);
    if (lane.gap(Dummy.body(overworld.baked.dummy), best_gap)) |px| {
        best = .dummy;
        best_gap = px;
    }
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i)) continue;
        best_gap = lane.gap(game.mobs.body_of(i), best_gap) orelse continue;
        best = .{ .mob = @intCast(i) };
    }
    const plain = shears.run_px / @as(f32, @floatFromInt(ticks));
    return .{ .px = plain, .past = best, .left = shears.run_most };
}

// the player's back edge has gone past the far edge of what the run aimed past
fn passed(game: *const Game, past: hits.Target) bool {
    const ax = axis_of(game.player.dir);
    const me = span(game.player.feet(), ax.a, ax.sign);
    return me[0] > span(body_of(game, past), ax.a, ax.sign)[1];
}

/// a Shears blow from `from` lands in mob i's back (before the blow turns it round)
pub fn behind(game: *const Game, i: usize, from: @Vector(2, f32)) bool {
    if (game.player.fighter() != .shears) return false;
    const m = game.mobs.middle(i);
    const away = engine.vecmath.unit_or(m - from, .{ 0, 0 });
    return Fatigue.face_of(away, game.mobs.face[i]) == .back;
}

/// the damage of a blow: a snip's second cut a bit weaker, twice as deep into the back
pub fn damage(base: u16, back: bool, second: bool) u16 {
    const bite = if (second) shears.second(base) else base;
    return if (back) bite *| 2 else bite;
}

/// a cut landed on mob i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub const weapon: combat.Weapon = .shears;

pub fn cut(game: *Game, i: usize, from: @Vector(2, f32), back: bool) void {
    const at = game.mobs.middle(i)[0];
    if (back) game_sound.play_at(game, .shears_back, at);
    if (back and game.skilltree.has_class_art(.shears)) {
        const max = Status.max_for(game.mobs.kind[i], .stun);
        if (game.statuses.stun(.mob(i), max)) game_sound.play_at(game, .shears_stun, at);
    }
    const m = game.player.move;
    if (m != .heavy and m != .heavy2) return;
    _ = game.mobs.stagger(i, from);
    game.mobs.pin(i, shears.grip_ticks);
    game_sound.play_at(game, .shears_grip, at);
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const shears = @import("../../fight/weapons/shears.zig");
const game_sound = @import("../audio/sound.zig");

fn shears_at(g: *Game, dx: f32, mob_faces: @Vector(2, f32)) void {
    _ = test_util.mob_target(g, dx);
    g.player.weapon = .shears;
    g.mobs.hp[0] = 2000;
    g.mobs.face[0] = mob_faces;
}

fn swing(g: *Game, key: @import("../../input/controls.zig").Action, ticks: usize) void {
    g.step(test_util.press(key));
    for (0..ticks) |_| g.step(.empty);
}

test "shears: a snip cuts twice, one blade then the other" {
    var g = Game.init_plain();
    shears_at(&g, 18, .{ -1, 0 });
    swing(&g, .attack, 40);
    const first = combat.spec(.shears, .light1).damage;
    try t.expect(shears.second(first) < first);
    try t.expectEqual(2000 - first - shears.second(first), g.mobs.hp[0]);
}

test "shears: a blow into a mob's back cuts twice as deep, its front as plain" {
    var front = Game.init_plain();
    shears_at(&front, 18, .{ -1, 0 });
    var back = Game.init_plain();
    shears_at(&back, 18, .{ 1, 0 });
    swing(&front, .attack, 40);
    swing(&back, .attack, 40);
    try t.expectEqual(2 * (2000 - front.mobs.hp[0]), 2000 - back.mobs.hp[0]);
}

test "shears: the scissor snap grips a mob: it stands still for the grip" {
    var g = Game.init_plain();
    shears_at(&g, 18, .{ -1, 0 });
    g.mobs.state[0] = .chase;
    const s = combat.spec(.shears, .heavy);
    g.step(test_util.press(.heavy));
    var caught: usize = 0;
    for (0..s.total()) |k| {
        g.step(.empty);
        if (g.mobs.hp[0] < 2000) {
            caught = k;
            break;
        }
    }
    try t.expect(caught > 0);
    const at = g.mobs.middle(0);
    for (0..shears.grip_ticks - 1) |_| g.step(.empty);
    try t.expect(g.mobs.state[0] == .stagger or g.mobs.state[0] == .open);
    try t.expectEqual(at, g.mobs.middle(0));
}

// holds the heavy key into the charged heavy, then steps to the end of the run's active part
fn charged_run(g: *Game) void {
    for (0..combat.charge_full + 4) |_| g.step(test_util.press(.heavy));
    const s = combat.spec(.shears, .charged);
    g.step(.empty);
    while (g.player.move == .charged and g.player.mode_ticks <= s.windup + s.active)
        g.step(.empty);
}

// px the player's back edge ended past mob 0's far edge, run toward the right
fn beyond(g: *const Game) f32 {
    const feet = g.player.feet();
    const body = g.mobs.body_of(0);
    return feet[0] - (body[0] + body[2]);
}

test "shears: the run through ends just past the mob ahead, however wide, and turns round" {
    for ([_]@import("../../entities/mobs/types.zig").Kind{ .grazer, .crab }) |kind| {
        var g = Game.init_plain();
        g.mobs.kind[0] = kind;
        shears_at(&g, 30, .{ -1, 0 });
        charged_run(&g);
        try t.expectApproxEqAbs(shears.run_past, beyond(&g), 1);
        try t.expectEqual(.left, g.player.dir);
        try t.expect(g.mobs.hp[0] < 2000);
    }
}

test "shears: the run through takes the dummy like a mob: past it, turned round, struck" {
    var g = Game.init_plain();
    g.mobs.n = 0;
    g.player.weapon = .shears;
    const body = Dummy.body(overworld.baked.dummy);
    test_util.feet_at(&g, .{ body[0] - 30, body[1] + body[3] - 4 });
    g.player.dir = .right;
    charged_run(&g);
    const feet = g.player.feet();
    try t.expectApproxEqAbs(shears.run_past, feet[0] - (body[0] + body[2]), 1);
    try t.expectEqual(.left, g.player.dir);
    try t.expect(g.dummy.hits >= 1);
    try t.expect(g.solid[overworld.tile_index(overworld.baked.dummy + Dummy.foot_tile)]);
}

test "shears: with no mob in reach the run through is a plain dash, no turn" {
    var g = Game.init_plain();
    shears_at(&g, 30, .{ -1, 0 });
    g.mobs.n = 0;
    const x = g.player.pos[0];
    charged_run(&g);
    try t.expectApproxEqAbs(x + shears.run_px, g.player.pos[0], 1);
    try t.expectEqual(.right, g.player.dir);
}

test "shears: with Snap shut a back cut stuns the mob, lamp out; a front cut or level 1 none" {
    const levels = [_]u2{ 3, 3, 1 };
    const faces = [_]@Vector(2, f32){ .{ 1, 0 }, .{ -1, 0 }, .{ 1, 0 } };
    const stuns = [_]bool{ true, false, false };
    for (levels, faces, stuns) |level, face, want| {
        var g = Game.init_plain();
        shears_at(&g, 18, face);
        g.skilltree.set_blade_level(.shears, level);
        g.step(test_util.press(.attack));
        var stunned = false;
        var heard = false;
        for (0..14) |_| {
            g.step(.empty);
            stunned = stunned or g.statuses.is_stunned(Status.Carrier.mob(0));
            heard = heard or g.sounds.contains(.shears_stun);
        }
        try t.expectEqual(want, stunned);
        try t.expectEqual(want, heard);
    }
}
