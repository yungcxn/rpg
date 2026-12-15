//! the human's lift, carry and throw: its body frames and the carried object held at the chest
const PlayerCarry = @import("../../player/Carry.zig");
const timing = @import("../timing.zig");
const EngineSorted = @import("engine:Sorted.zig");
const key_bias = @import("../key_bias.zig");
const art_player = @import("../../art/player.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const player_look = @import("../../player/look.zig");
const overworld = @import("../../overworld.zig");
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

fn frame(player: *const Player, carrying: *const PlayerCarry) ?Frame {
    if (player.form != .human or player.flinching()) return null;
    const on_feet = switch (player.mode) {
        .idle, .walk, .run => true,
        .roll, .attack, .morph => false,
    };
    if (!on_feet) return null;
    const throw = carrying.hold.throw;
    const late = throw <= PlayerCarry.throw_ticks / 2;
    if (throw > 0) return .{ .pose = .throw, .at = @intFromBool(late) };
    if (carrying.held == null) return null;
    if (carrying.hold.lift > PlayerCarry.lift_ticks / 2) return .{ .pose = .squat, .at = 0 };
    if (player.mode == .idle) return .{ .pose = .hold, .at = 1 };
    return .{ .pose = .walk, .at = player_look.frame(player) % @as(u32, walk_head_top.len) };
}

pub fn body(
    player: *const Player,
    carrying: *const PlayerCarry,
    figure: engine_shader_layout.Sprite,
) ?engine_shader_layout.Sprite {
    const carry_frame = frame(player, carrying) orelse return null;
    const strips = switch (carry_frame.pose) {
        .squat, .hold => art_player.lift,
        .walk => art_player.carry,
        .throw => art_player.throw,
    };
    const cell = strips.get(player.dir).cell(carry_frame.at);
    return engine_sheet_cell.sprite(figure.x, figure.y, cell, 1, 2);
}

pub fn add_object(
    sorted: *EngineSorted,
    player: *const Player,
    carrying: *const PlayerCarry,
    figure: engine_shader_layout.Sprite,
    feet_key: f32,
    object: usize,
) void {
    const key = feet_key + key_bias.carried;
    const cell = timing.object_cell(overworld.baked.obj_kind[object]);
    const carry_frame = frame(player, carrying) orelse {
        sorted.add_keyed(engine_sheet_cell.sprite(figure.x, figure.y - float_dy, cell, 1, 1), key);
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
        const on_ground = engine_sheet_cell.sprite(x, figure.y + ground, cell, 1, 1);
        sorted.add_keyed(on_ground, if (up) feet_key - 1 else key);
        return;
    }
    const top = if (carry_frame.pose == .walk) walk_head_top[carry_frame.at] else hold_head_top;
    const y = figure.y + top + chest_below_head_top - object_top;
    if (dir == .down) {
        sorted.add_keyed(engine_sheet_cell.sprite(figure.x, y, cell, 1, 1), key);
        sorted.add_keyed(
            engine_sheet_cell.sprite(figure.x, y, art_player.grip, 1, 1),
            key + grip_over_object,
        );
        return;
    }
    const behind = feet_key + carried_behind;
    if (dir == .up) {
        const peek = engine_sheet_cell.sprite(figure.x - up_side_peek, y - up_depth, cell, 1, 1);
        sorted.add_keyed(peek, behind);
        return;
    }
    sorted.add_keyed(
        engine_sheet_cell.sprite(figure.x + ahead * side_reach, y, cell, 1, 1),
        behind,
    );
}
