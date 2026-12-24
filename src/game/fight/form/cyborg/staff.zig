//! the cyborg's vaulting staff: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_staff = @import("../../../art/form/cyborg/staff.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 4,
    .keys = .{
        .light = .{ .tap = .light1 },
        .heavy = .{ .tap = .heavy, .hold = bends, .let_go = springs },
    },
};
/// the staff bent under him while the heavy key stays down, and what lets it go
pub const bends: combat.Move = .arm_heavy1;
pub const springs: combat.Move = .arm_heavy2;

/// the heavy's ticks: its move's tick is his place here, the system jumps it from leap to leap
pub const Beat = struct {
    pub const plant = 12;
    pub const flight = 24;
    pub const rise = 36;
    pub const fall = 50;
    pub const strike = 54;
    const total = 86;
};
/// the let go staff's own ticks; from `rise` on the heavy's, so many later
pub const Spring = struct {
    const leap = 4;
    pub const rise = 14;
    const later = Beat.rise - rise;
    pub const strike = Beat.strike - later;
    const total = Beat.total - later;
};
/// ticks until the bent staff holds the level's full count
pub const bend_full = [3]u16{ 30, 24, 18 };
pub const leaps_most = [3]u8{ 3, 4, 5 };
/// the light's second hit, so many ticks after its first, while the leaves burn
pub const again = 12;
pub const wheel_turns = [3]u16{ 72, 60, 60 };
/// ticks the wheel's last stab comes after it is let go
pub const flung = 8;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// per move what differs from the hedgecutter's (fight/class.zig)
fn table(comptime gain: usize) Moves {
    const wheel = wheel_turns[gain] + flung;
    const slam = 10 + 2 * gain;
    return .{
        .light1 = light(.{ 10, 16 }, 14, 5 + gain, .light2),
        .light2 = light(.{ 10, 10 }, 11, 5 + gain, .light3),
        .light3 = light(if (gain == 0) .{ 12, 16 } else .{ 14, 24 }, 12, 8 + 2 * gain, .light4),
        .light4 = .{
            .windup = wheel,
            .recover = 22,
            .damage = 10 + 3 * gain,
            .poise = 3,
            .chain_from = wheel + 16,
            .cancel_from = wheel + 4,
            .niche = .{ .lance = 10 * fixed.one },
        },
        .heavy = .{
            .windup = Beat.plant,
            .active = Beat.strike - Beat.plant,
            .recover = Beat.total - Beat.strike,
            .damage = slam,
            .poise = 4,
            .chain_from = Beat.strike + 20,
            .cancel_from = Beat.strike + 6,
        },
        .arm_heavy1 = .{ .windup = 0, .active = 8, .recover = 8, .cancel_from = 8 },
        .arm_heavy2 = .{
            .windup = Spring.leap,
            .active = Spring.strike - Spring.leap,
            .recover = Spring.total - Spring.strike,
            .damage = slam,
            .poise = 4,
            .chain_from = Spring.strike + 20,
            .cancel_from = Spring.strike + 6,
        },
    };
}

const Swing = struct {
    windup: u16,
    active: u16 = 4,
    recover: u16,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    chain: ?combat.Move = null,
    // else the move under it, a sword's, goes on into its own second heavy
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    charges: bool = false,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    light4: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn light(ticks: [2]u16, px: i32, damage: u16, next: combat.Move) Swing {
    return .{
        .windup = ticks[0],
        .recover = ticks[1],
        .damage = damage,
        .poise = 1,
        .chain = next,
        .chain_from = ticks[0] + 4 + ticks[1] - 2,
        .cancel_from = ticks[0] + 4,
        .niche = .{ .lance = px * fixed.one },
    };
}
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
/// its system plays them all, off its moves' ticks
pub const sounds: Sounds = .{ .swing = .cyborg_staff_swing_1, .hit = .cyborg_staff_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/staff.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_staff.stab },
    .{ .move = .light2, .body = &art_form_cyborg_staff.bat },
    .{ .move = .light3, .body = &art_form_cyborg_staff.long_stab },
    .{ .move = .light3, .gain = 1, .body = &art_form_cyborg_staff.shot },
    .{ .move = .light4, .body = &art_form_cyborg_staff.wheel },
    .{ .move = .light4, .gain = 1, .body = &art_form_cyborg_staff.wheel_short },
    .{ .move = .heavy, .body = &art_form_cyborg_staff.vault },
    .{ .move = bends, .body = &art_form_cyborg_staff.bend },
    .{ .move = springs, .body = &art_form_cyborg_staff.spring },
};
