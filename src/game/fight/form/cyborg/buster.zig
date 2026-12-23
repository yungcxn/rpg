//! the cyborg's arm buster: its keys, its moves by level, its bodies

const std = @import("std");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const load = @import("load.zig");
const Shown = @import("Shown.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{ .light = .{ .tap = .light1, .loads = true }, .heavy = .{ .tap = .heavy } },
};
// the weapon level opens the stages (load.zig), the moves stay the same
pub const raised = null;
pub const moves = blk: {
    var out: load.Moves(combat.Spec) = undefined;
    const open = [load.stages]u16{ 6, 6, 9, 9, 12 };
    const recoil = [load.stages]u16{ 10, 12, 16, 22, 30 };
    const damage = [load.stages]u16{ 10, 20, 30, 40, 60 };
    const poise = [load.stages]u8{ 1, 2, 4, 6, 10 };
    for (0..load.stages) |k| {
        @field(out, std.fmt.comptimePrint("stage{d}", .{k + 1})) = .{
            .windup = open[k],
            .active = 2,
            .recover = recoil[k],
            .motion = .shoot,
            .damage = damage[k],
            .poise = poise[k],
            .cast = .own,
            .cancel_from = open[k] + 2 + recoil[k] / 2,
        };
    }
    // the tap, stage 0
    out.light1 = out.stage1;
    out.light1.damage = 5;
    out.light1.poise = 1;
    out.light1.chain_from = out.light1.cancel_from;
    break :blk out;
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_cannon_1, .hit = .clank_heavy };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/buster.zig)
pub const bodies: []const Shown = &.{};
