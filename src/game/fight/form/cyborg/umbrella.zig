//! the cyborg's steel umbrella: its keys, its moves by level, its bodies

const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{ .light = .{ .tap = .light1 }, .heavy = .{ .tap = .heavy } },
};
/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3
pub const moves = .{};
pub const raised = null;
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_saber_1, .hit = .clank_heavy };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/umbrella.zig)
pub const bodies: []const Shown = &.{};
