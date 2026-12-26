//! the cyborg's beam saber: its keys, its moves by level, its bodies

const std = @import("std");
const Stance = @import("../cyborg.zig").Stance;
const Body = @import("../../../art/form/cyborg/Body.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_saber = @import("../../../art/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");

/// every cut bites as long as its blade is in a body; held it saws, let go it tears free
/// which: system/weapon/Saber.zig
pub const saws: combat.Move = .arm_light1;
pub const tears: combat.Move = .arm_light2;
/// the four heavies by what he is doing, each with a hold of its own: standing
pub const cleaves: combat.Move = .heavy;
pub const sinks: combat.Move = .arm_heavy1;
/// after the light chain, then what its system follows it with
pub const rises: combat.Move = .arm_light3;
pub const crouches: combat.Move = .arm_light4;
pub const falls: combat.Move = .heavy2;
pub const hammers: combat.Move = .charged;
/// out of a dash
pub const winds: combat.Move = .arm_heavy2;
pub const coils: combat.Move = .arm_heavy3;
pub const rolls: combat.Move = .late_heavy;
pub const splits: combat.Move = .lunge;
/// the stick pushed ahead
pub const hews: combat.Move = .arm_heavy4;
pub const twists: combat.Move = .finisher;
pub const turns: combat.Move = .catch_cut;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{
        .light = .{
            .tap = .light1,
            // out of a dash or a run he has the lance's way already
            .rolled = .light3,
            .ran = .light3,
            .opened = .riposte,
            .hold = saws,
            .let_go = tears,
        },
        .heavy = .{
            .tap = cleaves,
            .rolled = winds,
            .pushed = hews,
            .holds = &.{
                .{ .tap = cleaves, .held = sinks, .let_go = cleaves },
                .{ .tap = rises, .held = crouches, .let_go = rises },
                .{ .tap = winds, .held = coils, .let_go = winds },
                .{ .tap = hews, .held = twists, .let_go = hews },
            },
        },
    },
};

/// `small`: each bite but the last, `last`: the one that lets go; what else a heavy strikes with
pub const Harm = struct { small: u16, last: u16 };
pub const Heavy = struct { tap: Harm, full: Harm };

pub const chop_harm = [3]Harm{
    .{ .small = 2, .last = 5 }, .{ .small = 2, .last = 5 }, .{ .small = 2, .last = 6 },
};
pub const lance_harm = [3]Harm{
    .{ .small = 2, .last = 7 }, .{ .small = 2, .last = 8 }, .{ .small = 2, .last = 9 },
};
pub const saw_harm = [3]Harm{
    .{ .small = 2, .last = 10 }, .{ .small = 3, .last = 12 }, .{ .small = 4, .last = 15 },
};
pub const cleave_harm = heavies(9, 14);
pub const rise_harm = heavies(8, 12);
/// nailed to the ground: the blade through a small one, or into a big one's foot
pub const nail_harm = heavies(8, 10);
/// its last one is the chop, or the bite that throws a small one out behind him
pub const wheel_harm = [3]Heavy{
    .{ .tap = .{ .small = 3, .last = 8 }, .full = .{ .small = 4, .last = 10 } },
    .{ .tap = .{ .small = 3, .last = 11 }, .full = .{ .small = 4, .last = 18 } },
    .{ .tap = .{ .small = 3, .last = 13 }, .full = .{ .small = 4, .last = 20 } },
};
/// a turn of the wheel at a big one's front: held it bites twice as often, each bite lighter
pub const grind_harm = struct {
    pub const tap = 3;
    pub const full = 2;
};
pub const boot_harm = heavies(9, 14);
pub const turn_harm = heavies(8, 10);
pub const slam_harm: u16 = 16;
pub const ring_harm: u16 = 8;
pub const spear_harm = [3]u16{ 0, 6, 8 };
pub const crown_harm = [2]u16{ 10, 16 };

fn heavies(tap: u16, full: u16) [3]Heavy {
    var out: [3]Heavy = undefined;
    for (&out, 0..) |*each, gain| each.* = .{
        .tap = .{ .small = 3, .last = tap + 2 * @as(u16, gain) },
        .full = .{ .small = 4, .last = full + 2 * @as(u16, gain) },
    };
    return out;
}

/// what a whole cut takes off a foe that stays in it
fn whole(harm: Harm, ticks: []const u16) u16 {
    return harm.small * @as(u16, @intCast(ticks.len - 1)) + harm.last;
}

// every level bites as often with a heavy only pressed
fn pressed(harm: Heavy, ticks: *const bite_ticks.Heavy) u16 {
    return whole(harm.tap, ticks.tap[0]);
}

/// ticks he stands on his own feet again after a cut
const recovers = 18;
const heavy_stamina = 10;

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

/// per move what differs from the hedgecutter's (fight/class.zig)
fn table(comptime gain: usize) Moves {
    const chop = bite_ticks.chop[gain];
    const lance = bite_ticks.lance[gain];
    const chopped = whole(chop_harm[gain], chop);
    var third = light(lance, whole(lance_harm[gain], lance), .light1);
    third.chain_heavy = rises;
    // the lance into a foe laid open: it ends the chain as that one does
    var opened = third;
    opened.invulnerable = true;
    opened.stamina = 0;
    opened.cancel_from = combat.never;
    return .{
        .light1 = light(chop, chopped, .light2),
        .light2 = light(chop, chopped, .light3),
        .light3 = third,
        .riposte = opened,
        .arm_light1 = .{
            .active = 8,
            .recover = 8,
            .damage = saw_harm[gain].small,
            .poise = 1,
            .cancel_from = 8,
            .niche = .{ .drain = 5 },
        },
        .arm_light2 = .{
            .windup = bite_ticks.tear,
            .recover = 18,
            .damage = saw_harm[gain].last,
            .poise = 3,
            .chain = .light1,
            .chain_from = bite_ticks.tear + 12,
            .cancel_from = bite_ticks.tear + 4,
        },
        .heavy = heavy(26, bite_ticks.cleave.slot, pressed(cleave_harm[gain], &bite_ticks.cleave)),
        .arm_heavy1 = held,
        .arm_light3 = heavy(28, bite_ticks.rise.slot, pressed(rise_harm[gain], &bite_ticks.rise)),
        .arm_light4 = held,
        .heavy2 = later(bite_ticks.Fall.torn, nail_harm[gain].tap.last),
        .charged = later(bite_ticks.ring, slam_harm),
        .arm_heavy2 = heavy(bite_ticks.winds, bite_ticks.winds + 2, wheel_harm[gain].tap.small),
        .arm_heavy3 = held,
        // over when its system says so
        .late_heavy = .{ .active = 400, .recover = 8, .cancel_from = 400 },
        .lunge = later(bite_ticks.again, wheel_harm[gain].tap.last),
        .arm_heavy4 = heavy(20, bite_ticks.hew.slot, pressed(boot_harm[gain], &bite_ticks.hew)),
        .finisher = held,
        .catch_cut = later(bite_ticks.turn_front, turn_harm[gain].tap.last),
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
    stamina: u16 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = cleaves,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    invulnerable: bool = false,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    light2: Swing,
    light3: Swing,
    riposte: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_light3: Swing,
    arm_light4: Swing,
    heavy2: Swing,
    charged: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    late_heavy: Swing,
    lunge: Swing,
    arm_heavy4: Swing,
    finisher: Swing,
    catch_cut: Swing,
};

const held: Swing = .{ .active = 8, .recover = 8, .cancel_from = 8 };

fn light(comptime ticks: []const u16, harm: u16, next: combat.Move) Swing {
    const last = ticks[ticks.len - 1];
    return .{
        .windup = ticks[0],
        .active = last + 2 - ticks[0],
        .recover = recovers,
        .damage = harm,
        .poise = 2,
        .stamina = 4,
        .chain = next,
        .chain_from = last + bite_ticks.hangs,
        .cancel_from = last + 3,
    };
}

fn heavy(windup: u16, slot: u16, harm: u16) Swing {
    return .{
        .windup = windup,
        .active = slot + 2 - windup,
        .recover = 32,
        .damage = harm,
        .poise = 4,
        .stamina = heavy_stamina,
        .chain = .light1,
        .chain_from = slot + 22,
        .cancel_from = slot + 10,
    };
}

// what a heavy goes on into, paid for already
fn later(strikes: u16, harm: u16) Swing {
    return .{
        .active = strikes + 2,
        .recover = 24,
        .damage = harm,
        .poise = 4,
        .chain = .light1,
        .chain_from = strikes + 16,
        .cancel_from = strikes + 8,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_saber_swing_1, .hit = .cyborg_saber_hit1_1 };
pub const hit_sprays = Spray.none;
/// a heavy held on through its wind up
pub const stances: std.EnumArray(Stance, ?*const Body) = .init(.{
    .none = null,
    .leads = null,
    .stands = null,
    .backs = null,
    .sidles = null,
    .caught = null,
    .heels = null,
    .bears = null,
    .braced = &art_form_cyborg_saber.drawn_back,
    .leans_back = &art_form_cyborg_saber.coils,
    .leans_ahead = &art_form_cyborg_saber.twists,
});
/// the body each move shows (art/form/cyborg/saber.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_saber.chop[0] },
    .{ .move = .light1, .gain = 1, .body = &art_form_cyborg_saber.chop[1] },
    .{ .move = .light1, .gain = 2, .body = &art_form_cyborg_saber.chop[2] },
    .{ .move = .light2, .body = &art_form_cyborg_saber.back[0] },
    .{ .move = .light2, .gain = 1, .body = &art_form_cyborg_saber.back[1] },
    .{ .move = .light2, .gain = 2, .body = &art_form_cyborg_saber.back[2] },
    .{ .move = .light3, .body = &art_form_cyborg_saber.lance[0] },
    .{ .move = .light3, .gain = 1, .body = &art_form_cyborg_saber.lance[1] },
    .{ .move = .light3, .gain = 2, .body = &art_form_cyborg_saber.lance[2] },
    .{ .move = .riposte, .body = &art_form_cyborg_saber.lance[0] },
    .{ .move = .riposte, .gain = 1, .body = &art_form_cyborg_saber.lance[1] },
    .{ .move = .riposte, .gain = 2, .body = &art_form_cyborg_saber.lance[2] },
    .{ .move = saws, .body = &art_form_cyborg_saber.saws },
    .{ .move = tears, .body = &art_form_cyborg_saber.tears },
    .{ .move = cleaves, .body = &art_form_cyborg_saber.cleaves },
    .{ .move = sinks, .body = &art_form_cyborg_saber.sinks },
    .{ .move = rises, .body = &art_form_cyborg_saber.rises },
    .{ .move = crouches, .body = &art_form_cyborg_saber.crouches },
    .{ .move = falls, .body = &art_form_cyborg_saber.falls },
    .{ .move = hammers, .body = &art_form_cyborg_saber.hammers },
    .{ .move = winds, .body = &art_form_cyborg_saber.winds },
    .{ .move = coils, .body = &art_form_cyborg_saber.coils },
    .{ .move = rolls, .body = &art_form_cyborg_saber.rolls },
    .{ .move = splits, .body = &art_form_cyborg_saber.splits },
    .{ .move = hews, .body = &art_form_cyborg_saber.hews },
    .{ .move = twists, .body = &art_form_cyborg_saber.twists },
    .{ .move = turns, .body = &art_form_cyborg_saber.turns },
};

test "the longer held the harder: full never softer than pressed, by bite and by blow" {
    const t = @import("std").testing;
    for ([_][3]Heavy{
        cleave_harm, rise_harm, nail_harm, wheel_harm, boot_harm, turn_harm,
    }) |own| for (own) |by_hold| {
        try t.expect(by_hold.full.small >= by_hold.tap.small);
        try t.expect(by_hold.full.last > by_hold.tap.last);
    };
}
