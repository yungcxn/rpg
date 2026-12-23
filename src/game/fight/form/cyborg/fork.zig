//! the cyborg's tuning fork: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_fork = @import("../../../art/form/cyborg/fork.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{
        .light = .{ .tap = .light1, .hold = string, .let_go = plucks },
        .heavy = .{ .tap = stamps, .hold = plows, .let_go = lifts },
    },
};
/// the fourth blow, the string held out, let go; the fork driven in, walked on, torn out
pub const breaks: combat.Move = .arm_light1;
pub const string: combat.Move = .arm_light2;
pub const plucks: combat.Move = .arm_light3;
pub const stamps: combat.Move = .arm_heavy1;
pub const plows: combat.Move = .arm_heavy2;
pub const lifts: combat.Move = .arm_heavy3;

/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3. The
/// blows are the system's own (system/weapon/Fork.zig), out as the wind up ends
pub const moves = .{
    .light1 = .{
        .windup = 10,
        .active = 8,
        .recover = 18,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .stamina = 6,
        .damage = 10,
        .poise = 1,
        .chain = .light2,
        .chain_heavy = stamps,
        .chain_from = 20,
        .cancel_from = 20,
    },
    .light2 = .{
        .windup = 10,
        .active = 8,
        .recover = 16,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .stamina = 6,
        .chain = .light3,
        .chain_heavy = stamps,
        .chain_from = 20,
        .cancel_from = 20,
    },
    .light3 = .{
        .windup = 12,
        .active = 8,
        .recover = 24,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .stamina = 6,
        .damage = 12,
        .poise = 2,
        .chain = breaks,
        .chain_heavy = stamps,
        .chain_from = 22,
        .cancel_from = 22,
    },
    .arm_light1 = .{
        .windup = 18,
        .active = 10,
        .recover = 18,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .stamina = 6,
        .chain = .light1,
        .chain_heavy = stamps,
        .chain_from = 30,
        .cancel_from = 30,
    },
    .arm_light2 = .{
        .windup = 0,
        .active = 8,
        .recover = 8,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .cancel_from = 8,
        .niche = .{ .walk = fixed.sub(0.6) },
    },
    .arm_light3 = .{
        .windup = 8,
        .active = 2,
        .recover = 26,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .chain = .light1,
        .chain_heavy = stamps,
        .chain_from = 18,
        .cancel_from = 18,
    },
    // a tap: the waves sink in and all is thrown by itself
    .arm_heavy1 = .{
        .windup = 20,
        .active = 44,
        .recover = 26,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .stamina = 14,
        .chain_from = 72,
        .cancel_from = 72,
    },
    .arm_heavy2 = .{
        .windup = 0,
        .active = 8,
        .recover = 8,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .cancel_from = 8,
        .niche = .{ .walk = fixed.sub(0.6) },
    },
    .arm_heavy3 = .{
        .windup = 4,
        .active = 2,
        .recover = 28,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .chain = .light1,
        .chain_heavy = stamps,
        .chain_from = 14,
        .cancel_from = 14,
    },
};
pub const raised = null;

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_fork_swing_1, .hit = .cyborg_fork_hit };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/fork.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_fork.cut },
    .{ .move = .light2, .body = &art_form_cyborg_fork.back },
    .{ .move = .light3, .body = &art_form_cyborg_fork.stab },
    .{ .move = breaks, .body = &art_form_cyborg_fork.breaks },
    .{ .move = string, .body = &art_form_cyborg_fork.string },
    .{ .move = plucks, .body = &art_form_cyborg_fork.lets_go },
    .{ .move = plucks, .gain = 2, .body = &art_form_cyborg_fork.pluck },
    .{ .move = stamps, .body = &art_form_cyborg_fork.stamp },
    .{ .move = plows, .body = &art_form_cyborg_fork.plow },
    .{ .move = lifts, .body = &art_form_cyborg_fork.lift },
};
