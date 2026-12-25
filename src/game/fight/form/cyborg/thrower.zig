//! the cyborg's foe thrower: its keys, its moves by level, its bodies

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const Stance = @import("../cyborg.zig").Stance;
const Body = @import("../../../art/form/cyborg/Body.zig");
const art_form_cyborg_thrower = @import("../../../art/form/cyborg/thrower.zig");

/// a small foe in the hand is the weapon; the heavy stacks foes on the palm and fells them
/// which: system/weapon/Thrower.zig
pub const drags: combat.Move = .arm_light1;
pub const throws: combat.Move = .arm_light2;
pub const heels: combat.Move = .arm_light3;
/// what the first press goes on into once a foe is in his hand
pub const brings: combat.Move = .arm_light4;
pub const picks: combat.Move = .arm_heavy1;
pub const sways: combat.Move = .arm_heavy2;
pub const fells: combat.Move = .arm_heavy3;
pub const drops: combat.Move = .arm_heavy4;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 4,
    .keys = .{
        .light = .{ .tap = .light1, .hold = drags, .let_go = throws },
        .heavy = .{ .tap = picks, .hold = sways, .let_go = fells },
    },
};

/// the hand shuts on a foe
pub const grab_tick = 16;
/// a blow's tick after its move began
pub const first_blow = 26;
pub const round_blow = 16;
pub const rising_blow = 14;
pub const last_blow = 14;
pub const blows = [4]u32{ first_blow, round_blow, rising_blow, last_blow };
/// the four blows with the held one, in the order of the chain
pub const swings = [4]combat.Move{ brings, .light2, .light3, .light4 };
/// how long the first one his heels struck is on its way to his hand
pub const hop_ticks = heels_catch - heels_blow;
/// the ticks the next one takes to fall into his hand as the held one breaks
pub const falls_ticks = 26;
pub const taken_tick = rising_blow + falls_ticks;
/// his heels go once round his hand, strike halfway, and the struck one lands in it
pub const heels_from = 4;
pub const heels_ticks = 28;
pub const heels_blow = 18;
pub const heels_catch = 38;
/// a foe goes onto the palm at `picked`, lies there `rises` later
pub const picked = 8;
pub const rises = 14;
/// the tower comes down for so long, then a big foe under it is struck a body each beat
pub const falls = 18;
pub const fell_beat = 6;
/// it comes down on him: from here on he is off his feet
pub const floored = 8;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// per move what differs from the hedgecutter's (fight/class.zig)
fn table(comptime gain: usize) Moves {
    const catches: u16 = if (gain == 1) falls_ticks else 0;
    return .{
        .light1 = .{
            .windup = grab_tick,
            .recover = 6,
            .chain_from = grab_tick + 8,
            .cancel_from = grab_tick + 4,
        },
        .arm_light4 = blow(22, first_blow, 6 + gain, 14, .light2, 12),
        .light2 = blow(12, round_blow, 7 + gain, 14, .light3, 14),
        .light3 = blow(12, rising_blow, 8 + 2 * gain, 14 + catches, .light4, 10),
        .light4 = last(gain),
        .arm_light1 = .{
            .active = 8,
            .recover = 8,
            .damage = 5 + gain,
            .poise = 1,
            .cancel_from = 8,
            .niche = .{ .walk = fixed.sub(0.9), .drain = 4 },
        },
        .arm_light2 = last(gain),
        .arm_light3 = .{
            .windup = heels_from,
            .active = heels_ticks,
            .recover = 20,
            .damage = 5 + gain,
            .poise = 1,
            .chain = .light1,
            .chain_from = heels_catch + 2,
            .cancel_from = heels_from + heels_ticks,
            .niche = .{ .lance = 5 * fixed.one },
        },
        .arm_heavy1 = .{
            .windup = picked,
            .recover = 10,
            .chain_from = picked + rises - 2,
            .cancel_from = picked + 4,
        },
        .arm_heavy2 = .{
            .active = 8,
            .recover = 8,
            .cancel_from = 8,
            .niche = .{ .walk = fixed.sub(0.6), .drain = 6 },
        },
        .arm_heavy3 = .{
            .windup = falls,
            .recover = 26,
            .damage = 14 + 3 * gain,
            .poise = 3,
            .chain_from = falls + 20,
            // past the blow of its last body
            .cancel_from = falls + 8 + fell_beat * gain,
        },
        .arm_heavy4 = .{
            .windup = floored,
            .recover = 56,
            .chain_from = 60,
            .cancel_from = 52,
        },
    };
}

fn last(gain: usize) Swing {
    var out = blow(10, last_blow, 12 + 3 * gain, 22, null, 12);
    out.poise = 3;
    return out;
}

const Swing = struct {
    windup: u16 = 0,
    active: u16 = 4,
    recover: u16,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = picks,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    light4: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    arm_light4: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
};

fn blow(
    windup: u16,
    comptime strikes: u16,
    damage: u16,
    recover: u16,
    next: ?combat.Move,
    px: i32,
) Swing {
    const active = strikes + 2 - windup;
    return .{
        .windup = windup,
        .active = active,
        .recover = recover,
        .damage = damage,
        .poise = 1,
        .chain = next,
        .chain_from = strikes + recover - 4,
        .cancel_from = strikes + 2,
        .niche = .{ .lance = px * fixed.one },
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_thrower_swing_1, .hit = .cyborg_thrower_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/thrower.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_thrower.grabs },
    .{ .move = brings, .body = &art_form_cyborg_thrower.brings },
    .{ .move = .light2, .body = &art_form_cyborg_thrower.round },
    .{ .move = .light3, .body = &art_form_cyborg_thrower.rising },
    .{ .move = .light4, .body = &art_form_cyborg_thrower.throws },
    .{ .move = drags, .body = &art_form_cyborg_thrower.drags },
    .{ .move = throws, .body = &art_form_cyborg_thrower.throws },
    .{ .move = heels, .body = &art_form_cyborg_thrower.heels },
    .{ .move = picks, .body = &art_form_cyborg_thrower.picks },
    .{ .move = sways, .body = &art_form_cyborg_thrower.bears },
    .{ .move = fells, .body = &art_form_cyborg_thrower.fells },
    .{ .move = drops, .body = &art_form_cyborg_thrower.drops },
};
/// shown in place of these while the thrower's system says so
pub const stances: std.EnumArray(Stance, ?*const Body) = .init(.{
    .none = null,
    .leads = null,
    .stands = null,
    .backs = null,
    .sidles = null,
    .caught = null,
    .braced = null,
    .heels = null,
    .bears = &art_form_cyborg_thrower.bears,
    .leans_back = &art_form_cyborg_thrower.leans_back,
    .leans_ahead = &art_form_cyborg_thrower.leans_ahead,
});
