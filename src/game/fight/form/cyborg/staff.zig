//! the cyborg's vaulting staff: its keys, its moves by level, its bodies

const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_staff = @import("../../../art/form/cyborg/staff.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{ .light = .{ .tap = .light1 }, .heavy = .{ .tap = .heavy } },
};
/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3
pub const moves = .{
    .light1 = .{
        .windup = 10,
        .active = 4,
        .recover = 16,
        .chain_from = 16,
        .cancel_from = 20,
        .cast = .own,
    },
    .heavy = .{
        .windup = 32,
        .active = 4,
        .recover = 16,
        .cast = .own,
        .step = 0,
        .chain_from = 44,
        .cancel_from = 44,
    },
};
pub const raised = null;
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_saber_1, .hit = .clank_heavy };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/staff.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_staff.stab },
    .{ .move = .heavy, .body = &art_form_cyborg_staff.vault },
};
