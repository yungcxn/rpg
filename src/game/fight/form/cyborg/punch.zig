//! the cyborg's overdrive punch: its keys, its moves by level, its bodies

const std = @import("std");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const load = @import("load.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_punch = @import("../../../art/form/cyborg/punch.zig");
const stance = @import("../../../art/form/cyborg/punch/stance.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 1,
    .keys = .{ .light = .{ .tap = .light1, .loads = true }, .heavy = .{ .tap = gut_blow } },
};
/// the counter
pub const gut_blow: combat.Move = .arm_heavy1;
// the weapon level opens the stages (load.zig), the moves stay the same; what the gut blow takes
// goes by level in system/weapon/Punch.zig
pub const raised = null;
pub const moves = blk: {
    const Fields = struct {
        light1: combat.Spec,
        roll_attack: combat.Spec,
        sprint_attack: combat.Spec,
        stage1: combat.Spec,
        stage2: combat.Spec,
        stage3: combat.Spec,
        stage4: combat.Spec,
        stage5: combat.Spec,
        arm_heavy1: combat.Spec,
    };
    const stamina = [stance.rows.len]u16{ 2, 3, 4, 5, 6, 8 };
    // a row's harm in all, its waves not counted (system/weapon/Punch.zig shares it out)
    const damage = [stance.rows.len]u16{ 10, 20, 30, 40, 50, 70 };
    const poise = [stance.rows.len]u8{ 1, 2, 4, 6, 8, 12 };
    var out: Fields = undefined;
    for (stance.rows, 0..) |row, stage| {
        const name = if (stage == 0) "light1" else std.fmt.comptimePrint("stage{d}", .{stage});
        const first = row.hits[0] * stance.frame_ticks;
        const after = (row.last() + 2) * stance.frame_ticks;
        @field(out, name) = .{
            .windup = first,
            .active = after - first,
            .recover = row.end * stance.frame_ticks - after,
            .motion = .punch,
            .damage = damage[stage],
            .poise = poise[stage],
            .cast = .own,
            .step = 0,
            .stamina = stamina[stage],
            .chain_from = after,
            .cancel_from = after,
        };
    }
    // a press is a load whatever he does: out of a dash or a run it is the same tap
    out.light1.chain = .light1;
    out.roll_attack = out.light1;
    out.sprint_attack = out.light1;
    out.arm_heavy1 = .{
        .windup = stance.gut.hit * stance.frame_ticks,
        .active = 6,
        .recover = stance.gut.end * stance.frame_ticks - stance.gut.hit * stance.frame_ticks - 6,
        .motion = .punch,
        .damage = 12,
        .poise = 4,
        .cast = .own,
        .step = 0,
        .stamina = 4,
        .chain_from = stance.gut.wrench * stance.frame_ticks,
        .cancel_from = stance.gut.bury * stance.frame_ticks,
    };
    break :blk out;
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_punch_swing_1, .hit = .cyborg_punch_hit1_1 };
/// how loud its set plays, one for all of it: the last blow of a full load by the human's slam,
/// the first stage's engine still over the land; the shares in the set as the user picked them
pub const sound_share = 0.4;
pub const hit_sprays = Spray.none;
pub const loads = &art_form_cyborg_punch.loads;
/// the body each move shows (art/form/cyborg/punch.zig)
pub const bodies: []const Shown = blk: {
    var out: []const Shown = &.{.{ .move = gut_blow, .body = &art_form_cyborg_punch.gut_blow }};
    for (&art_form_cyborg_punch.rams, 0..) |*body, stage| {
        out = out ++ [_]Shown{.{ .move = load.release(stage), .body = body }};
    }
    break :blk out;
};
