//! the cyborg's steel umbrella: its keys, its moves by level, its bodies

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const Stance = @import("../cyborg.zig").Stance;
const Body = @import("../../../art/form/cyborg/Body.zig");
const art_form_cyborg_umbrella = @import("../../../art/form/cyborg/umbrella.zig");

/// the light stabs it shut; the heavy opens it: taut at first it keeps what strikes it, then it
/// only stops it; let go it claps shut and what it kept goes off its tip
/// which: system/weapon/Umbrella.zig
pub const opens: combat.Move = .arm_heavy1;
pub const shoots: combat.Move = .arm_heavy2;
pub const great: combat.Move = .arm_heavy3;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 4,
    .keys = .{
        .light = .{ .tap = .light1 },
        .heavy = .{ .hold = opens, .let_go = shoots },
    },
};

/// the let go cloth's own ticks: shut, a drop each `apart` from then on, he straightens up
pub const Volley = struct {
    pub const shut = 10;
    pub const apart = 10;
    pub const most = 4;
    pub const done = shut + apart * (most - 1);
    const total = done + 16;
};
/// the tick the umbrella of light leaves the tip
pub const great_out = 16;
/// ticks after a stab's blow the light comes out behind its foe, in the next one
pub const further = 4;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// per move what differs from the hedgecutter's (fight/class.zig)
fn table(comptime gain: usize) Moves {
    return .{
        .light1 = light(9, 5 + gain, 12, .light2),
        .light2 = light(10, 6 + gain, 12, .light3),
        .light3 = light(14, 5 + gain, 12, .light4),
        .light4 = last: {
            var out = light(10, 9 + gain, 22, null);
            out.poise = 3;
            break :last out;
        },
        .arm_heavy1 = .{
            .active = 8,
            .recover = 8,
            .cancel_from = 8,
            .niche = .{ .walk = fixed.sub(0.6) },
        },
        .arm_heavy2 = .{
            .windup = Volley.shut,
            .active = Volley.done - Volley.shut,
            .recover = Volley.total - Volley.done,
            .damage = 14 + gain,
            .poise = 2,
            .chain_from = Volley.done + 10,
            .cancel_from = Volley.done,
        },
        .arm_heavy3 = .{
            .windup = great_out,
            .recover = 32,
            .damage = 16,
            .poise = 2,
            .chain_from = great_out + 24,
            .cancel_from = great_out + 8,
        },
    };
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
    chain_heavy: combat.Move = opens,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    light4: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
};

fn light(px: i32, damage: u16, recover: u16, next: ?combat.Move) Swing {
    const windup = 12;
    return .{
        .windup = windup,
        .recover = recover,
        .damage = damage,
        .poise = 1,
        .chain = next,
        .chain_from = windup + 4 + recover - 2,
        .cancel_from = windup + 4,
        .niche = .{ .lance = px * fixed.one },
    };
}
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_umbrella_swing_1, .hit = .cyborg_umbrella_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/umbrella.zig); how he stands: Umbrella.zig
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_umbrella.stab },
    .{ .move = .light2, .body = &art_form_cyborg_umbrella.turned_stab },
    .{ .move = .light3, .body = &art_form_cyborg_umbrella.stepped_stab },
    .{ .move = .light4, .body = &art_form_cyborg_umbrella.last_stab },
    .{ .move = opens, .body = &art_form_cyborg_umbrella.strolls },
    .{ .move = shoots, .body = &art_form_cyborg_umbrella.shoots },
    .{ .move = great, .body = &art_form_cyborg_umbrella.shoots_great },
};
/// shown in place of these while the umbrella's system says so
pub const stances: std.EnumArray(Stance, ?*const Body) = .init(.{
    .none = null,
    .leads = null,
    .stands = null,
    .backs = null,
    .sidles = null,
    .caught = null,
    .braced = &art_form_cyborg_umbrella.braced,
    .heels = &art_form_cyborg_umbrella.heels,
    .bears = null,
    .leans_back = null,
    .leans_ahead = null,
});
