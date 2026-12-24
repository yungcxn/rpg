//! the human's lift, carry and throw: its body frames and the carried object held at the chest
const Carry = @import("../../player/Carry.zig");
const timing = @import("../timing.zig");
const Sorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const art_player = @import("../../art/player.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const player_look = @import("../../player/look.zig");
const game_overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");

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

fn frame(player: *const Player, carrying: *const Carry) ?Frame {
    if (player.form != .human or player.flinching()) return null;
    const on_feet = switch (player.mode) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph, .swap => false,
    };
    if (!on_feet) return null;
    const throw = carrying.hold.throw;
    const late = throw <= Carry.throw_ticks / 2;
    if (throw > 0) return .{ .pose = .throw, .at = @intFromBool(late) };
    if (carrying.held == null) return null;
    if (carrying.hold.lift > Carry.lift_ticks / 2) return .{ .pose = .squat, .at = 0 };
    if (player.mode == .idle) return .{ .pose = .hold, .at = 1 };
    return .{ .pose = .walk, .at = player_look.frame(player) % @as(u32, walk_head_top.len) };
}

pub fn body(
    player: *const Player,
    carrying: *const Carry,
    figure: layout.Sprite,
) ?layout.Sprite {
    const carry_frame = frame(player, carrying) orelse return null;
    const strips = switch (carry_frame.pose) {
        .squat, .hold => art_player.lift,
        .walk => art_player.carry,
        .throw => art_player.throw,
    };
    const sheet_cell = strips.get(player.dir).cell(carry_frame.at);
    return cell.sprite(figure.x, figure.y, sheet_cell, 1, 2);
}

pub fn add_object(
    sorted: *Sorted,
    player: *const Player,
    carrying: *const Carry,
    figure: layout.Sprite,
    feet_key: f32,
    object: usize,
) void {
    const key = feet_key + key_bias.carried;
    const sheet_cell = timing.object_cell(game_overworld.built.obj_kind[object]);
    const carry_frame = frame(player, carrying) orelse {
        sorted.add_keyed(cell.sprite(figure.x, figure.y - float_dy, sheet_cell, 1, 1), key);
        return;
    };
    const dir = player.dir;
    const ahead: f32 = switch (dir) {
        .left => -1,
        .right => 1,
        .down, .up => 0,
    };
    if (carry_frame.pose == .squat) {
        const up = dir == .up;
        const ground: f32 = if (up) squat_up_ground else squat_ground;
        const x = figure.x + ahead * squat_reach;
        const on_ground = cell.sprite(x, figure.y + ground, sheet_cell, 1, 1);
        sorted.add_keyed(on_ground, if (up) feet_key - 1 else key);
        return;
    }
    const top = if (carry_frame.pose == .walk) walk_head_top[carry_frame.at] else hold_head_top;
    const y = figure.y + top + chest_below_head_top - object_top;
    if (dir == .down) {
        sorted.add_keyed(cell.sprite(figure.x, y, sheet_cell, 1, 1), key);
        sorted.add_keyed(
            cell.sprite(figure.x, y, art_player.grip, 1, 1),
            key + grip_over_object,
        );
        return;
    }
    const behind = feet_key + carried_behind;
    if (dir == .up) {
        const peek = cell.sprite(figure.x - up_side_peek, y - up_depth, sheet_cell, 1, 1);
        sorted.add_keyed(peek, behind);
        return;
    }
    sorted.add_keyed(
        cell.sprite(figure.x + ahead * side_reach, y, sheet_cell, 1, 1),
        behind,
    );
}
