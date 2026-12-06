//! the human's lift, carry and throw: its body frames and the carried object on its fists

const art = @import("../art.zig");
const Game = @import("../Game.zig");
const Carry = @import("../Game/Carry.zig");
const common = @import("frames.zig");
const Dynamic = @import("dynamic.zig");

const Pose = enum { squat, hold, walk, throw };
const Frame = struct { pose: Pose, at: u32 };

const walk_head_top = [_]f32{ 9, 9, 8, 9, 9, 8 };
const hold_head_top = 8;
const object_bottom = 15;
const float_dy = 11;
const grip_over_object = 0.001;
const squat_reach = 7;
const squat_ground = 14;
const squat_up_ground = 10;

fn frame(game: *const Game) ?Frame {
    const p = &game.player;
    if (p.form != .human or p.flinching()) return null;
    if (p.mode != .idle and p.mode != .walk and p.mode != .run) return null;
    if (game.hold.throw > 0) {
        return .{ .pose = .throw, .at = @intFromBool(game.hold.throw <= Carry.throw_ticks / 2) };
    }
    if (game.carry == null) return null;
    if (game.hold.lift > Carry.lift_ticks / 2) return .{ .pose = .squat, .at = 0 };
    if (p.mode == .idle) return .{ .pose = .hold, .at = 1 };
    return .{ .pose = .walk, .at = p.frame() % @as(u32, walk_head_top.len) };
}

pub fn body(game: *const Game, me: art.Sprite) ?art.Sprite {
    const f = frame(game) orelse return null;
    const strips = switch (f.pose) {
        .squat, .hold => art.player.lift,
        .walk => art.player.carry,
        .throw => art.player.throw,
    };
    return art.sprite(me.x, me.y, art.strip_cell(strips.get(game.player.dir), f.at), 1, 2);
}

pub fn add_object(dyn: *Dynamic, game: *const Game, me: art.Sprite, feet_key: f32, i: usize) void {
    const key = feet_key + Dynamic.key_bias.carried;
    const cell = common.object_cell(game.world.obj_kind[i]);
    const f = frame(game) orelse {
        dyn.add_keyed(art.sprite(me.x, me.y - float_dy, cell, 1, 1), key);
        return;
    };
    if (f.pose == .squat) {
        const d = game.player.dir;
        const dx: f32 = switch (d) {
            .left => -squat_reach,
            .right => squat_reach,
            else => 0,
        };
        const up = d == .up;
        const ground: f32 = if (up) squat_up_ground else squat_ground;
        const y = me.y + ground;
        dyn.add_keyed(art.sprite(me.x + dx, y, cell, 1, 1), if (up) feet_key - 1 else key);
        return;
    }
    const top = if (f.pose == .walk) walk_head_top[f.at] else hold_head_top;
    const y = me.y + top - object_bottom;
    dyn.add_keyed(art.sprite(me.x, y, cell, 1, 1), key);
    dyn.add_keyed(art.sprite(me.x, y, art.player.grip, 1, 1), key + grip_over_object);
}
