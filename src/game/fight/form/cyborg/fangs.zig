//! the cyborg's spinning fangs: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_fangs = @import("../../../art/form/cyborg/fangs.zig");

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 1,
    .keys = .{
        .light = .{
            .tap = .light1,
            .rolled = .light1,
            .ran = .light1,
            .hold = throws,
            .let_go = lets_fly,
        },
        .heavy = .{ .tap = .heavy, .hold = drags, .let_go = slings },
    },
};
pub const bites: combat.Move = .light1;
/// a stuck fang and the light key: he is pulled to it; `swings` round the leg of a big foe
pub const pulls: combat.Move = .arm_light1;
pub const swings: combat.Move = .arm_heavy3;
/// the spinner, each turn quicker, the last goes on into itself
pub const turns = [_]combat.Move{ .arm_light2, .arm_light3, .arm_light4 };
pub const throws: combat.Move = .arm_heavy4;
pub const lets_fly: combat.Move = .light2;
pub const drags: combat.Move = .arm_heavy1;
pub const slings: combat.Move = .arm_heavy2;

/// the two slow turns after the last tap, ticks
pub const spin_out = [3][2]u8{ .{ 12, 18 }, .{ 10, 16 }, .{ 10, 16 } };
/// ticks: the jaws shut (past the wind up, where a held key turns), the leap's wind up ends, the
/// thrown fang leaves his hand
pub const shut_at = 14;
pub const leap_windup = 16;
pub const throw_at = 18;

fn own(comptime windup: u16, comptime active: u16, comptime recover: u16) combat.Spec {
    return .{
        .windup = windup,
        .active = active,
        .recover = recover,
        .motion = .shoot,
        .cast = .own,
        .step = 0,
        .chain_from = windup + active,
        .cancel_from = windup + active,
    };
}

fn turn(comptime ticks: u16, comptime out: [2]u8, comptime next: combat.Move) combat.Spec {
    var spec = own(0, ticks, out[0] + out[1]);
    spec.chain = next;
    spec.stamina = 4;
    return spec;
}

fn chained(comptime spec: combat.Spec, comptime next: combat.Move) combat.Spec {
    var out = spec;
    out.chain = next;
    return out;
}

fn drag(comptime pace: f64) combat.Spec {
    var spec = own(0, 10, 8);
    spec.niche = .{ .walk = fixed.sub(pace), .drain = 2 };
    return spec;
}

fn table(
    comptime lengths: [3]u16,
    comptime out: [2]u8,
    comptime bite: u16,
    comptime sling: u16,
) type {
    return struct {
        const moves = .{
            .roll_attack = .{ .chain = bites },
            .sprint_attack = .{ .chain = bites },
            .light1 = chained(own(11, bite, 10), pulls),
            .arm_light1 = chained(own(6, 8, 14), turns[0]),
            .arm_heavy3 = chained(own(6, 26, 10), turns[0]),
            .arm_light2 = turn(lengths[0], out, turns[1]),
            .arm_light3 = turn(lengths[1], out, turns[2]),
            .arm_light4 = turn(lengths[2], out, turns[2]),
            .arm_heavy4 = own(throw_at, 10, 8),
            .light2 = own(throw_at, 10, 8),
            .heavy = heavy: {
                var spec = own(leap_windup, 36, 18);
                spec.stamina = 12;
                spec.damage = sling;
                break :heavy spec;
            },
            .arm_heavy1 = drag(1.6),
            .arm_heavy2 = own(8, 12, 16),
        };
    };
}

/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3
pub const moves = table(.{ 18, 14, 10 }, spin_out[0], 17, 16).moves;
pub const raised = .{
    table(.{ 16, 12, 8 }, spin_out[1], 23, 20).moves,
    table(.{ 16, 12, 8 }, spin_out[2], 23, 26).moves,
};
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_fangs_swing_1, .hit = .cyborg_fangs_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/fangs.zig)
pub const bodies: []const Shown = &.{
    .{ .move = bites, .body = &art_form_cyborg_fangs.biting },
    .{ .move = pulls, .body = &art_form_cyborg_fangs.pulled },
    .{ .move = swings, .body = &art_form_cyborg_fangs.swaying },
    .{ .move = turns[0], .body = &art_form_cyborg_fangs.turning },
    .{ .move = turns[1], .body = &art_form_cyborg_fangs.turning },
    .{ .move = turns[2], .body = &art_form_cyborg_fangs.turning },
    .{ .move = throws, .body = &art_form_cyborg_fangs.throwing },
    .{ .move = lets_fly, .body = &art_form_cyborg_fangs.throwing },
    .{ .move = .heavy, .body = &art_form_cyborg_fangs.leaping },
    .{ .move = drags, .body = &art_form_cyborg_fangs.running },
    .{ .move = slings, .body = &art_form_cyborg_fangs.swaying },
};
