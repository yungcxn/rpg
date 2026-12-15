//! Shears in play: the second snip, back hits, grip, the run through
// kb/design/weapons.txt Shears moves

const std = @import("std");
const Scene = @import("../Scene.zig");
const EntitiesMobsFatigue = @import("../../entities/mobs/Fatigue.zig");
const EntitiesStatus = @import("../../entities/Status.zig");
const fight_hits = @import("../fight/hits.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const Player = @import("../../Player.zig");
const overworld = @import("../../overworld.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const fight_weapons_shears = @import("../../fight/weapons/shears.zig");
const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Shears = @This();

// the run through under way: px a tick of a plain dash, or the mob or dummy it runs past and
// the px it may still carry the player
px: f32 = 0,
past: ?fight_hits.Target = null,
left: f32 = 0,

/// the blade drawn after the off hand and the run through moved the player (lead)
pub fn blade(self: *Shears, context: Context, box: ?[4]f32) ?[4]f32 {
    self.lead(context.scene);
    const player = context.scene.player;
    return if (player.fighter() == .shears) player.sword_box() else box;
}

pub fn step(_: *Shears, _: Context, _: ?[4]f32) void {}
pub fn landed(_: *Shears, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Shears, _: Context) void {}
pub fn reset(_: *Shears, _: Context) void {}

/// the off hand's blade on a snip and the run through: a snip's second blade cuts again what the
/// first one cut; the run measures the mob ahead as its blades come out, carries the player
/// past it and turns round behind it (with none in reach a plain dash, no turn)
fn lead(self: *Shears, scene: Scene) void {
    const player = scene.player;
    if (player.fighter() != .shears or player.mode != .attack) return;
    const spec = player.spec();
    if (fight_weapons_shears.snips(player.move) and player.mode_ticks == spec.windup +
        fight_weapons_shears.second_cut)
    {
        scene.swing.* = .{ .second = true };
        const strike = scene.kit().strike.get(player.move);
        scene.cue(.shears_snip_off, strike, 0);
    }
    if (player.move != .charged) return;
    if (player.mode_ticks == spec.windup) self.* = plan(scene, spec.active);
    if (spec.out(player.mode_ticks)) {
        const ticks_left: f32 = @floatFromInt(spec.windup + spec.active - player.mode_ticks);
        const past = self.past;
        const stride = if (past) |target| self.to_past(scene, target) / ticks_left else self.px;
        const ahead = player.dir.ahead();
        self.left -= stride;
        // the dummy's foot tile opens for the run's own steps past it
        const through = if (past) |target| target == .dummy else false;
        const foot = overworld.tile_index(overworld.baked.dummy + EntitiesDummy.foot_tile);
        if (through) scene.solid[foot] = false;
        player.move_by(.{ ahead[0] * stride, ahead[1] * stride }, scene.solid);
        if (through) scene.solid[foot] = true;
    }
    if (player.mode_ticks != spec.windup + spec.active) return;
    const past = self.past orelse return;
    if (passed(scene, past)) player.dir = player.dir.opposite();
}

// the axis of the facing (0 across the screen, 1 down it) and its sign
fn axis_of(dir: EngineSheetStrip.Dir) struct { along: usize, sign: f32 } {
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
fn body_of(scene: Scene, past: fight_hits.Target) [4]f32 {
    return switch (past) {
        .mob => |i| scene.mobs.body_of(i),
        .dummy => EntitiesDummy.body(overworld.baked.dummy),
        .object => unreachable,
    };
}

// px still to run to end `run_past` beyond the far edge of what the run aims past where it
// stands now, never back and never past the run's most
fn to_past(self: *Shears, scene: Scene, past: fight_hits.Target) f32 {
    const axis = axis_of(scene.player.dir);
    const own = span(scene.player.feet(), axis.along, axis.sign);
    const far = span(body_of(scene, past), axis.along, axis.sign)[1];
    return std.math.clamp(far + fight_weapons_shears.run_past - own[0], 0, self.left);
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
        const missed = body_span[1] <= lane.own[1] or distance > fight_weapons_shears.run_reach or
            distance >= best;
        if (missed) return null;
        return distance;
    }
};

// the nearest live mob or the dummy whose near edge lies within the run's reach in its lane
// (the run then aims past it); none, a plain dash
fn plan(scene: Scene, ticks: u16) Shears {
    const lane: Lane = .of(scene.player);
    var best: ?fight_hits.Target = null;
    var best_gap = std.math.floatMax(f32);
    if (lane.gap(EntitiesDummy.body(overworld.baked.dummy), best_gap)) |distance| {
        best = .dummy;
        best_gap = distance;
    }
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        best_gap = lane.gap(scene.mobs.body_of(i), best_gap) orelse continue;
        best = .{ .mob = @intCast(i) };
    }
    const plain = fight_weapons_shears.run_px / @as(f32, @floatFromInt(ticks));
    return .{ .px = plain, .past = best, .left = fight_weapons_shears.run_most };
}

// the player's back edge has gone past the far edge of what the run aimed past
fn passed(scene: Scene, past: fight_hits.Target) bool {
    const axis = axis_of(scene.player.dir);
    const own = span(scene.player.feet(), axis.along, axis.sign);
    return own[0] > span(body_of(scene, past), axis.along, axis.sign)[1];
}

/// a blow on mob `mob` (null: the dummy) from `from`: a snip's second cut a bit weaker, one in
/// the back (before the blow turns it round) twice as deep
pub fn bite(_: *Shears, context: Context, base: u16, mob: ?usize, from: @Vector(2, f32)) Bite {
    const first = if (context.scene.swing.second) fight_weapons_shears.second(base) else base;
    const i = mob orelse return .{ .damage = first };
    const back = behind(context.scene, i, from);
    return .{ .damage = if (back) first *| 2 else first, .back = back };
}

fn behind(scene: Scene, i: usize, from: @Vector(2, f32)) bool {
    const middle = scene.mobs.middle(i);
    const away = engine_vecmath.unit_or(middle - from, .{ 0, 0 });
    return EntitiesMobsFatigue.face_of(away, scene.mobs.face[i]) == .back;
}

/// a cut landed on mob i: a back cut bites with its own sound, and with Snap shut (the
/// level 3 node) puts its lamp out, a stun stack; the scissor snap grips what it caught, it
/// stands where it is
pub fn cut(_: *Shears, context: Context, blow: Blow) void {
    if (blow.taken == 0) return;
    const scene = context.scene;
    const i = blow.mob;
    const from = blow.from;
    const back = blow.back;
    const at = scene.mobs.middle(i)[0];
    if (back) scene.play_at(.shears_back, at);
    if (back and scene.skilltree.has_class_art(.shears)) {
        const max = EntitiesStatus.max_for(scene.mobs.kind[i], .stun);
        if (scene.statuses.stun(.mob(i), max)) scene.play_at(.shears_stun, at);
    }
    const move = scene.player.move;
    if (move != .heavy and move != .heavy2) return;
    _ = scene.mobs.stagger(i, from);
    scene.mobs.pin(i, fight_weapons_shears.grip_ticks);
    scene.play_at(.shears_grip, at);
}
