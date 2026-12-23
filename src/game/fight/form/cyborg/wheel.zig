//! the cyborg's sleeper wheel: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{ .light = .{ .tap = .light1 }, .heavy = .{ .hold = runs, .let_go = shoves } },
};
/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3
pub const moves = .{
    .arm_heavy1 = .{
        .windup = 0,
        .active = 8,
        .recover = 8,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .cancel_from = 8,
        .niche = .{ .walk = fixed.sub(1.1), .drain = 3 },
    },
    .arm_heavy2 = .{
        .windup = 2,
        .active = 4,
        .recover = 10,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .cancel_from = 8,
    },
};
// the wheel out before him while the heavy key is held, and what lets it go
const runs: combat.Move = .arm_heavy1;
const shoves: combat.Move = .arm_heavy2;
pub const raised = null;
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_saber_1, .hit = .clank_heavy };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/wheel.zig)
pub const bodies: []const Shown = &.{};
