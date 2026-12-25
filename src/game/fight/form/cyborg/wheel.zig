//! the cyborg's sleeper wheel: its keys, its moves by level, its bodies

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const Stance = @import("../cyborg.zig").Stance;
const Body = @import("../../../art/form/cyborg/Body.zig");
const art_form_cyborg_wheel = @import("../../../art/form/cyborg/wheel.zig");

/// the light throws it, held it draws him after it; with the wheel out it is the call home;
/// the heavy drives it before him, let go it shoves the foes off or, hot, launches it
/// which: system/weapon/Wheel.zig
pub const throws: combat.Move = .light1;
pub const calls: combat.Move = .arm_light1;
pub const tows: combat.Move = .arm_light2;
pub const drives: combat.Move = .arm_heavy1;
pub const shoves: combat.Move = .arm_heavy2;
pub const launches: combat.Move = .arm_heavy3;
pub const spent: combat.Move = .arm_heavy4;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 1,
    .keys = .{
        .light = .{ .tap = throws, .hold = tows, .let_go = calls },
        .heavy = .{ .hold = drives, .let_go = shoves },
    },
};

/// ticks: the wheel leaves the arm after the press; wound up before the launch
pub const throw_tick = 11;
pub const launch_tick = 10;

const Swing = struct {
    windup: u16 = 0,
    active: u16 = 4,
    recover: u16,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = drives,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
// its keys never pick these: only their link must lie in the class
const Linked = struct { chain: combat.Move };
const Moves = struct {
    roll_attack: Linked,
    sprint_attack: Linked,
    light1: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
};

// its system ends it as the wheel is home
const long = 240;

/// per move what differs from the hedgecutter's (fight/class.zig); its harm goes by the wheel's
/// heat, not by the level (Wheel.zig)
pub const moves: Moves = .{
    .roll_attack = .{ .chain = throws },
    .sprint_attack = .{ .chain = throws },
    // a press as it rolls out is the call
    .light1 = .{
        .windup = throw_tick,
        .recover = 14,
        .chain = throws,
        .chain_from = throw_tick + 8,
        .cancel_from = throw_tick + 6,
    },
    .arm_light1 = .{ .recover = long, .cancel_from = 8 },
    .arm_light2 = .{
        .active = 8,
        .recover = 8,
        .cancel_from = 8,
        .niche = .{ .drain = 12 },
    },
    .arm_heavy1 = .{
        .active = 8,
        .recover = 8,
        .cancel_from = 8,
        .niche = .{ .walk = fixed.sub(1.1), .drain = 24 },
    },
    .arm_heavy2 = .{ .recover = 14, .cancel_from = 8 },
    .arm_heavy3 = .{ .windup = launch_tick, .recover = 22, .cancel_from = launch_tick + 14 },
    .arm_heavy4 = .{ .recover = 36, .cancel_from = 26 },
};
/// all levels alike: the level is how hot it gets, how many it holds and what the call does
pub const raised = null;
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
/// its system plays them all, off what the wheel does
pub const sounds: Sounds = .{ .swing = .cyborg_wheel_swing_1, .hit = .cyborg_wheel_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/wheel.zig); which way he steps: Wheel.zig
pub const bodies: []const Shown = &.{
    .{ .move = throws, .body = &art_form_cyborg_wheel.throws },
    .{ .move = calls, .body = &art_form_cyborg_wheel.calls },
    .{ .move = tows, .body = &art_form_cyborg_wheel.tows },
    .{ .move = drives, .body = &art_form_cyborg_wheel.drives },
    .{ .move = shoves, .body = &art_form_cyborg_wheel.shoves },
    .{ .move = launches, .body = &art_form_cyborg_wheel.launches },
    .{ .move = spent, .body = &art_form_cyborg_wheel.spent },
};
/// shown in place of these while the wheel's system says so
pub const stances: std.EnumArray(Stance, ?*const Body) = .init(.{
    .none = null,
    .leads = &art_form_cyborg_wheel.leads,
    .stands = &art_form_cyborg_wheel.stands,
    .backs = &art_form_cyborg_wheel.backs,
    .sidles = &art_form_cyborg_wheel.sidles,
    .caught = &art_form_cyborg_wheel.caught,
    .braced = null,
    .heels = null,
    .bears = null,
    .leans_back = null,
    .leans_ahead = null,
});
