//! the cyborg's overdrive punch: its keys, its moves by level, its bodies

const std = @import("std");
const fixed = @import("engine:fixed.zig");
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
    const lunge = [load.stages]i32{
        fixed.sub(10), fixed.sub(18), fixed.sub(28),
        fixed.sub(40), fixed.sub(54),
    };
    const lunge_ticks = [load.stages]u16{ 6, 9, 12, 15, 18 };
    const windup = [load.stages]u16{ 3, 4, 5, 6, 8 };
    const recover = [load.stages]u16{ 12, 14, 18, 22, 28 };
    const damage = [load.stages]u16{ 20, 30, 40, 50, 70 };
    const poise = [load.stages]u8{ 2, 4, 6, 8, 12 };
    const stamina = [load.stages]u16{ 3, 4, 5, 6, 8 };
    for (0..load.stages) |k| {
        @field(out, std.fmt.comptimePrint("stage{d}", .{k + 1})) = .{
            .windup = windup[k],
            .active = lunge_ticks[k],
            .recover = recover[k],
            .motion = .punch,
            .damage = damage[k],
            .poise = poise[k],
            .reach = 16 + 2 * @as(i32, k),
            .sweep = 18 + 2 * @as(i32, k),
            .step = 0,
            .stamina = stamina[k],
            .cancel_from = windup[k] + lunge_ticks[k] + recover[k] / 2,
            .niche = .{ .lance = lunge[k], .ease = .quart },
        };
    }
    // the tap, stage 0
    out.light1 = out.stage1;
    out.light1.damage = 10;
    out.light1.poise = 1;
    out.light1.chain_from = out.light1.cancel_from;
    out.light1.niche.lance = fixed.sub(6);
    out.light1.stamina = 2;
    break :blk out;
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_punch_1, .hit = .clank_heavy };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/punch.zig)
pub const bodies: []const Shown = &.{};
