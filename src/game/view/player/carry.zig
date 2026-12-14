//! the human's lift, carry and throw: its body frames and the carried object held at the chest
const Game = @import("../../Game.zig");
const carry = @import("../../systems/fight/carry.zig");
const timings = @import("../timings.zig");
const Sorted = @import("../Sorted.zig");
const art_player = @import("../../art/player.zig");
const engine = @import("engine");
const player_look = @import("../../player/look.zig");
const overworld = @import("../../world/overworld.zig");

const Pose = enum { squat, hold, walk, throw };
const Frame = struct { pose: Pose, at: u32 };

const walk_head_top = [_]f32{ 9, 10, 8, 9, 10, 8 };
const hold_head_top = 8;
const object_top = 5;
const chest_below_head_top = 10;
const side_reach = 6;
const up_depth = 4;
const up_side_peek = 5;
const carried_behind = -0.05;
const float_dy = 11;
const grip_over_object = 0.001;
const squat_reach = 7;
const squat_ground = 14;
const squat_up_ground = 10;

fn frame(game: *const Game) ?Frame {
    const p = &game.player;
    if (p.form != .human or p.flinching()) return null;
    if (p.mode != .idle and p.mode != .walk and p.mode != .run) return null;
    const throw = game.carry.hold.throw;
    if (throw > 0) return .{ .pose = .throw, .at = @intFromBool(throw <= carry.throw_ticks / 2) };
    if (game.carry.held == null) return null;
    if (game.carry.hold.lift > carry.lift_ticks / 2) return .{ .pose = .squat, .at = 0 };
    if (p.mode == .idle) return .{ .pose = .hold, .at = 1 };
    return .{ .pose = .walk, .at = player_look.frame(p) % @as(u32, walk_head_top.len) };
}

pub fn body(game: *const Game, me: engine.layout.Sprite) ?engine.layout.Sprite {
    const f = frame(game) orelse return null;
    const strips = switch (f.pose) {
        .squat, .hold => art_player.lift,
        .walk => art_player.carry,
        .throw => art_player.throw,
    };
    return engine.cell.sprite(me.x, me.y, strips.get(game.player.dir).cell(f.at), 1, 2);
}

pub fn add_object(
    sorted: *Sorted,
    game: *const Game,
    me: engine.layout.Sprite,
    feet_key: f32,
    i: usize,
) void {
    const key = feet_key + Sorted.key_bias.carried;
    const cell = timings.object_cell(overworld.baked.obj_kind[i]);
    const f = frame(game) orelse {
        sorted.add_keyed(engine.cell.sprite(me.x, me.y - float_dy, cell, 1, 1), key);
        return;
    };
    const d = game.player.dir;
    const ahead: f32 = switch (d) {
        .left => -1,
        .right => 1,
        else => 0,
    };
    if (f.pose == .squat) {
        const up = d == .up;
        const ground: f32 = if (up) squat_up_ground else squat_ground;
        const on_ground = engine.cell.sprite(me.x + ahead * squat_reach, me.y + ground, cell, 1, 1);
        sorted.add_keyed(on_ground, if (up) feet_key - 1 else key);
        return;
    }
    const top = if (f.pose == .walk) walk_head_top[f.at] else hold_head_top;
    const y = me.y + top + chest_below_head_top - object_top;
    if (d == .down) {
        sorted.add_keyed(engine.cell.sprite(me.x, y, cell, 1, 1), key);
        sorted.add_keyed(
            engine.cell.sprite(me.x, y, art_player.grip, 1, 1),
            key + grip_over_object,
        );
        return;
    }
    const behind = feet_key + carried_behind;
    if (d == .up) {
        sorted.add_keyed(engine.cell.sprite(me.x - up_side_peek, y - up_depth, cell, 1, 1), behind);
        return;
    }
    sorted.add_keyed(engine.cell.sprite(me.x + ahead * side_reach, y, cell, 1, 1), behind);
}
