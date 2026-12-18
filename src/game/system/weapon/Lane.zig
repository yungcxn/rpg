//! the lane ahead of the player's facing: the body Shears' run aims past

const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const EntityDummy = @import("../../entity/Dummy.zig");
const Player = @import("../../Player.zig");
const overworld = @import("../../overworld.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

const Lane = @This();

// the facing's axis (0 across the screen, 1 down it) and its sign; the player's feet across it
// and along it
along: usize,
sign: f32,
across: @Vector(2, f32),
own: @Vector(2, f32),

pub fn of(player: *const Player) Lane {
    const axis = axis_of(player.dir);
    const feet = player.feet();
    const side = 1 - axis.along;
    return .{
        .along = axis.along,
        .sign = axis.sign,
        .across = .{ feet[side], feet[side] + feet[side + 2] },
        .own = span(feet, axis.along, axis.sign),
    };
}

fn axis_of(dir: EngineSheetStrip.Dir) struct { along: usize, sign: f32 } {
    return switch (dir) {
        .right => .{ .along = 0, .sign = 1 },
        .left => .{ .along = 0, .sign = -1 },
        .down => .{ .along = 1, .sign = 1 },
        .up => .{ .along = 1, .sign = -1 },
    };
}

// along the facing: a box's edge nearest and farthest ahead, as px along the lane
fn span(box: [4]f32, axis: usize, sign: f32) @Vector(2, f32) {
    const low = box[axis] * sign;
    const high = (box[axis] + box[axis + 2]) * sign;
    return .{ @min(low, high), @max(low, high) };
}

pub fn cross(lane: Lane) usize {
    return 1 - lane.along;
}

/// the player's feet middle across the lane
pub fn middle(lane: Lane) f32 {
    return (lane.across[0] + lane.across[1]) / 2;
}

// px from the player's front edge to `body`'s near edge when it stands in the lane ahead within
// `reach` and nearer than `best`
fn gap(lane: Lane, body: [4]f32, reach: f32, best: f32) ?f32 {
    const side = lane.cross();
    const beside = body[side] >= lane.across[1] or body[side] + body[side + 2] <= lane.across[0];
    if (beside) return null;
    const body_span = span(body, lane.along, lane.sign);
    const distance = body_span[0] - lane.own[1];
    const missed = body_span[1] <= lane.own[1] or distance > reach or distance >= best;
    if (missed) return null;
    return distance;
}

/// the nearest live mob or the dummy whose near edge lies within `reach` px ahead in the lane
pub fn nearest(lane: Lane, scene: Scene, reach: f32) ?fight_hit.Target {
    var best: ?fight_hit.Target = null;
    var best_gap = std.math.floatMax(f32);
    if (lane.gap(EntityDummy.body(overworld.baked.dummy), reach, best_gap)) |distance| {
        best = .dummy;
        best_gap = distance;
    }
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        best_gap = lane.gap(scene.mobs.body_of(i), reach, best_gap) orelse continue;
        best = .{ .mob = @intCast(i) };
    }
    return best;
}

/// the body aimed past: a mob's (a struck one is knocked on ahead) or the dummy's
pub fn body_of(scene: Scene, target: fight_hit.Target) [4]f32 {
    return switch (target) {
        .mob => |i| scene.mobs.body_of(i),
        .dummy => EntityDummy.body(overworld.baked.dummy),
        .object => unreachable,
    };
}

/// px from the player's back edge to the far edge of `body` along the lane
pub fn to_far(lane: Lane, body: [4]f32) f32 {
    return span(body, lane.along, lane.sign)[1] - lane.own[0];
}

/// the player's back edge has gone past the far edge of `body`
pub fn passed(lane: Lane, body: [4]f32) bool {
    return lane.to_far(body) < 0;
}

/// the player moved by `by`; the dummy's foot tile opens for the steps past it when it is the
/// target
pub fn carry(scene: Scene, target: ?fight_hit.Target, by: @Vector(2, f32)) void {
    const through = if (target) |aim| aim == .dummy else false;
    const foot = overworld.tile_index(overworld.baked.dummy + EntityDummy.foot_tile);
    if (through) scene.solid[foot] = false;
    scene.player.move_by(engine_fixed.from_floats(by), scene.solid);
    if (through) scene.solid[foot] = true;
}
