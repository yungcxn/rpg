//! Shears in play: the second snip, back hits, grip, the run through
// kb/design/weapons.txt Shears moves

const std = @import("std");
const Game = @import("../../Game.zig");
const Fatigue = @import("../../entities/mobs/Fatigue.zig");
const combat = @import("../../fight/combat.zig");
const Status = @import("../../entities/Status.zig");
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
    const player = &game.player;
    if (player.fighter() != .shears or player.mode != .attack) return;
    const spec = player.spec();
    if (shears.snips(player.move) and player.mode_ticks == spec.windup + shears.second_cut) {
        game.swing = .{ .second = true };
        const strike = game_sound.sound_kit(game).strike.get(player.move);
        game_sound.cue(game, .shears_snip_off, strike, 0);
    }
    if (player.move != .charged) return;
    if (player.mode_ticks == spec.windup) game.shears = plan(game, spec.active);
    if (spec.out(player.mode_ticks)) {
        const ticks_left: f32 = @floatFromInt(spec.windup + spec.active - player.mode_ticks);
        const past = game.shears.past;
        const stride = if (past) |target| to_past(game, target) / ticks_left else game.shears.px;
        const ahead = player.dir.ahead();
        game.shears.left -= stride;
        // the dummy's foot tile opens for the run's own steps past it
        const through = if (past) |target| target == .dummy else false;
        const foot = overworld.tile_index(overworld.baked.dummy + Dummy.foot_tile);
        if (through) game.solid[foot] = false;
        player.move_by(.{ ahead[0] * stride, ahead[1] * stride }, &game.solid);
        if (through) game.solid[foot] = true;
    }
    if (player.mode_ticks != spec.windup + spec.active) return;
    const past = game.shears.past orelse return;
    if (passed(game, past)) player.dir = player.dir.opposite();
}

// the axis of the facing (0 across the screen, 1 down it) and its sign
fn axis_of(dir: engine.Strip.Dir) struct { along: usize, sign: f32 } {
    return switch (dir) {
        .right => .{ .along = 0, .sign = 1 },
        .left => .{ .along = 0, .sign = -1 },
        .down => .{ .along = 1, .sign = 1 },
        .up => .{ .along = 1, .sign = -1 },
    };
}

// along the facing: a box's edge nearest and farthest ahead, as px along the run
fn span(box: [4]f32, axis: usize, sign: f32) @Vector(2, f32) {
    const low = box[axis] * sign;
    const high = (box[axis] + box[axis + 2]) * sign;
    return .{ @min(low, high), @max(low, high) };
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
    const axis = axis_of(game.player.dir);
    const own = span(game.player.feet(), axis.along, axis.sign);
    const far = span(body_of(game, past), axis.along, axis.sign)[1];
    return std.math.clamp(far + shears.run_past - own[0], 0, game.shears.left);
}

// the run's lane across the facing and the player's span along it
const Lane = struct {
    along: usize,
    sign: f32,
    across: @Vector(2, f32),
    own: @Vector(2, f32),

    fn of(player: *const Player) Lane {
        const axis = axis_of(player.dir);
        const feet = player.feet();
        const cross = 1 - axis.along;
        return .{
            .along = axis.along,
            .sign = axis.sign,
            .across = .{ feet[cross], feet[cross] + feet[cross + 2] },
            .own = span(feet, axis.along, axis.sign),
        };
    }

    // px from the player's front edge to `body`'s near edge when it stands in the lane ahead
    // within the run's reach and nearer than `best`
    fn gap(lane: Lane, body: [4]f32, best: f32) ?f32 {
        const cross = 1 - lane.along;
        const beside = body[cross] >= lane.across[1] or
            body[cross] + body[cross + 2] <= lane.across[0];
        if (beside) return null;
        const body_span = span(body, lane.along, lane.sign);
        const distance = body_span[0] - lane.own[1];
        const missed = body_span[1] <= lane.own[1] or distance > shears.run_reach or
            distance >= best;
        if (missed) return null;
        return distance;
    }
};

// the nearest live mob or the dummy whose near edge lies within the run's reach in its lane
// (the run then aims past it); none, a plain dash
fn plan(game: *const Game, ticks: u16) Run {
    const lane: Lane = .of(&game.player);
    var best: ?hits.Target = null;
    var best_gap = std.math.floatMax(f32);
    if (lane.gap(Dummy.body(overworld.baked.dummy), best_gap)) |distance| {
        best = .dummy;
        best_gap = distance;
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
    const axis = axis_of(game.player.dir);
    const own = span(game.player.feet(), axis.along, axis.sign);
    return own[0] > span(body_of(game, past), axis.along, axis.sign)[1];
}

/// a Shears blow from `from` lands in mob i's back (before the blow turns it round)
pub fn behind(game: *const Game, i: usize, from: @Vector(2, f32)) bool {
    if (game.player.fighter() != .shears) return false;
    const middle = game.mobs.middle(i);
    const away = engine.vecmath.unit_or(middle - from, .{ 0, 0 });
    return Fatigue.face_of(away, game.mobs.face[i]) == .back;
}

/// the damage of a blow: a snip's second cut a bit weaker, twice as deep into the back
pub fn damage(base: u16, back: bool, second: bool) u16 {
    const bite = if (second) shears.second(base) else base;
    return if (back) bite *| 2 else bite;
}

pub const weapon: combat.Weapon = .shears;

/// a cut landed on mob i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub fn cut(game: *Game, i: usize, from: @Vector(2, f32), back: bool) void {
    const at = game.mobs.middle(i)[0];
    if (back) game_sound.play_at(game, .shears_back, at);
    if (back and game.skilltree.has_class_art(.shears)) {
        const max = Status.max_for(game.mobs.kind[i], .stun);
        if (game.statuses.stun(.mob(i), max)) game_sound.play_at(game, .shears_stun, at);
    }
    const move = game.player.move;
    if (move != .heavy and move != .heavy2) return;
    _ = game.mobs.stagger(i, from);
    game.mobs.pin(i, shears.grip_ticks);
    game_sound.play_at(game, .shears_grip, at);
}

const t = std.testing;
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const shears = @import("../../fight/weapons/shears.zig");
const game_sound = @import("../audio/sound.zig");

fn shears_at(game: *Game, dx: f32, mob_faces: @Vector(2, f32)) void {
    _ = test_util.mob_target(game, dx);
    game.player.weapon = .shears;
    game.mobs.hp[0] = 2000;
    game.mobs.face[0] = mob_faces;
}

fn swing(game: *Game, key: @import("../../input/controls.zig").Action, ticks: usize) void {
    game.step(test_util.press(key));
    for (0..ticks) |_| game.step(.empty);
}

test "shears: a snip cuts twice, one blade then the other" {
    var game = Game.init_plain();
    shears_at(&game, 18, .{ -1, 0 });
    swing(&game, .attack, 40);
    const first = combat.spec(.shears, .light1).damage;
    try t.expect(shears.second(first) < first);
    try t.expectEqual(2000 - first - shears.second(first), game.mobs.hp[0]);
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
    var game = Game.init_plain();
    shears_at(&game, 18, .{ -1, 0 });
    game.mobs.state[0] = .chase;
    const spec = combat.spec(.shears, .heavy);
    game.step(test_util.press(.heavy));
    var caught: usize = 0;
    for (0..spec.total()) |k| {
        game.step(.empty);
        if (game.mobs.hp[0] < 2000) {
            caught = k;
            break;
        }
    }
    try t.expect(caught > 0);
    const at = game.mobs.middle(0);
    for (0..shears.grip_ticks - 1) |_| game.step(.empty);
    try t.expect(game.mobs.state[0] == .stagger or game.mobs.state[0] == .open);
    try t.expectEqual(at, game.mobs.middle(0));
}

// holds the heavy key into the charged heavy, then steps to the end of the run's active part
fn charged_run(game: *Game) void {
    for (0..combat.charge_full + 4) |_| game.step(test_util.press(.heavy));
    const spec = combat.spec(.shears, .charged);
    game.step(.empty);
    while (game.player.move == .charged and game.player.mode_ticks <= spec.windup + spec.active)
        game.step(.empty);
}

// px the player's back edge ended past mob 0's far edge, run toward the right
fn beyond(game: *const Game) f32 {
    const feet = game.player.feet();
    const body = game.mobs.body_of(0);
    return feet[0] - (body[0] + body[2]);
}

test "shears: the run through ends just past the mob ahead, however wide, and turns round" {
    for ([_]@import("../../entities/mobs/types.zig").Kind{ .grazer, .crab }) |kind| {
        var game = Game.init_plain();
        game.mobs.kind[0] = kind;
        shears_at(&game, 30, .{ -1, 0 });
        charged_run(&game);
        try t.expectApproxEqAbs(shears.run_past, beyond(&game), 1);
        try t.expectEqual(.left, game.player.dir);
        try t.expect(game.mobs.hp[0] < 2000);
    }
}

test "shears: the run through takes the dummy like a mob: past it, turned round, struck" {
    var game = Game.init_plain();
    game.mobs.n = 0;
    game.player.weapon = .shears;
    const body = Dummy.body(overworld.baked.dummy);
    test_util.feet_at(&game, .{ body[0] - 30, body[1] + body[3] - 4 });
    game.player.dir = .right;
    charged_run(&game);
    const feet = game.player.feet();
    try t.expectApproxEqAbs(shears.run_past, feet[0] - (body[0] + body[2]), 1);
    try t.expectEqual(.left, game.player.dir);
    try t.expect(game.dummy.hits >= 1);
    try t.expect(game.solid[overworld.tile_index(overworld.baked.dummy + Dummy.foot_tile)]);
}

test "shears: with no mob in reach the run through is a plain dash, no turn" {
    var game = Game.init_plain();
    shears_at(&game, 30, .{ -1, 0 });
    game.mobs.n = 0;
    const start_x = game.player.pos[0];
    charged_run(&game);
    try t.expectApproxEqAbs(start_x + shears.run_px, game.player.pos[0], 1);
    try t.expectEqual(.right, game.player.dir);
}

test "shears: with Snap shut a back cut stuns the mob, lamp out; a front cut or level 1 none" {
    const levels = [_]u2{ 3, 3, 1 };
    const faces = [_]@Vector(2, f32){ .{ 1, 0 }, .{ -1, 0 }, .{ 1, 0 } };
    const stuns = [_]bool{ true, false, false };
    for (levels, faces, stuns) |level, face, want| {
        var game = Game.init_plain();
        shears_at(&game, 18, face);
        game.skilltree.set_blade_level(.shears, level);
        game.step(test_util.press(.attack));
        var stunned = false;
        var heard = false;
        for (0..14) |_| {
            game.step(.empty);
            stunned = stunned or game.statuses.is_stunned(Status.Carrier.mob(0));
            heard = heard or game.sounds.contains(.shears_stun);
        }
        try t.expectEqual(want, stunned);
        try t.expectEqual(want, heard);
    }
}
