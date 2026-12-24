//! the cyborg's glass pipe: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_pipe = @import("../../../art/form/cyborg/pipe.zig");

/// the held light whirls the glass, let go it runs out long; the held heavy blows: let go beside
/// a foe he taps the set bubble, with none near he bats it (system/weapon/Pipe.zig picks)
pub const whirls: combat.Move = .arm_light1;
pub const throws: combat.Move = .arm_light2;
pub const puffs: combat.Move = .heavy;
pub const blows: combat.Move = .arm_heavy2;
pub const taps: combat.Move = .arm_heavy4;
pub const bats_small: combat.Move = .arm_heavy1;
pub const carries: combat.Move = .arm_heavy3;
pub const bats: combat.Move = .heavy2;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .keys = .{
        .light = .{ .tap = .light1, .hold = whirls, .let_go = throws },
        .heavy = .{ .tap = puffs, .hold = blows, .let_go = taps },
    },
};

const Timing = struct { u16, u16, u16 };

fn own(timing: Timing, chain_from: u16, cancel_from: u16, damage: u16, poise: u8) combat.Spec {
    return .{
        .windup = timing[0],
        .active = timing[1],
        .recover = timing[2],
        .motion = .shoot,
        .damage = damage,
        .poise = poise,
        .cast = .own,
        .step = 0,
        .chain_from = chain_from,
        .cancel_from = cancel_from,
    };
}

fn chained(spec: combat.Spec, chain: ?combat.Move) combat.Spec {
    var out = spec;
    out.chain = chain;
    return out;
}

fn walked(spec: combat.Spec, pace: i32) combat.Spec {
    var out = spec;
    out.niche.walk = pace;
    return out;
}

// a step ahead as it lands, the strips' own way
fn stepped(spec: combat.Spec, px: i32) combat.Spec {
    var out = spec;
    out.niche.lance = fixed.sub(px);
    out.niche.ease = .quart;
    return out;
}

const Moves = struct {
    light1: combat.Spec,
    light2: combat.Spec,
    light3: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    arm_light1: combat.Spec,
    arm_light2: combat.Spec,
    arm_heavy1: combat.Spec,
    arm_heavy2: combat.Spec,
    arm_heavy3: combat.Spec,
    arm_heavy4: combat.Spec,
};

/// per move what differs from the hedgecutter's (fight/class.zig); `raised`: levels 2 and 3
pub const moves: Moves = .{
    .light1 = stepped(chained(own(.{ 10, 4, 18 }, 22, 20, 6, 1), .light2), 9),
    .light2 = stepped(chained(own(.{ 10, 12, 10 }, 26, 24, 6, 1), .light3), 5),
    .light3 = stepped(chained(own(.{ 20, 8, 14 }, 36, 30, 8, 3), .light1), 14),
    .arm_light1 = walked(own(.{ 0, 8, 8 }, 8, 8, 0, 0), fixed.sub(0.8)),
    .arm_light2 = stepped(chained(own(.{ 10, 10, 14 }, 22, 24, 8, 2), .light3), 8),
    .heavy = own(.{ 14, 10, 24 }, 36, 34, 16, 3),
    .arm_heavy1 = own(.{ 22, 4, 20 }, 36, 34, 12, 2),
    .arm_heavy2 = own(.{ 0, 8, 8 }, 8, 8, 0, 0),
    .arm_heavy3 = walked(own(.{ 0, 4, 1800 }, 1804, 8, 0, 0), fixed.sub(0.9)),
    .arm_heavy4 = own(.{ 32, 4, 14 }, 44, 40, 40, 6),
    .heavy2 = own(.{ 26, 4, 22 }, 44, 40, 40, 6),
};
const second: Moves = blk: {
    var out = moves;
    out.arm_heavy4.damage = 45;
    out.heavy2.damage = 45;
    break :blk out;
};
const third: Moves = blk: {
    var out = second;
    out.arm_heavy4.damage = 50;
    // three in a row, each struck into the last
    out.heavy2 = own(.{ 16, 74, 16 }, 96, 92, 50, 6);
    break :blk out;
};
pub const raised = .{ second, third };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{ .swing = .cyborg_pipe_lash_1, .hit = .cyborg_pipe_splash1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/pipe.zig)
pub const bodies: []const Shown = &.{
    .{ .move = .light1, .body = &art_form_cyborg_pipe.lash },
    .{ .move = .light2, .body = &art_form_cyborg_pipe.lash_back },
    .{ .move = .light3, .body = &art_form_cyborg_pipe.stab },
    .{ .move = whirls, .body = &art_form_cyborg_pipe.whirl },
    .{ .move = throws, .body = &art_form_cyborg_pipe.throw },
    .{ .move = puffs, .body = &art_form_cyborg_pipe.puff },
    .{ .move = blows, .body = &art_form_cyborg_pipe.blow },
    .{ .move = blows, .gain = 2, .body = &art_form_cyborg_pipe.blow_on },
    .{ .move = taps, .body = &art_form_cyborg_pipe.tap },
    .{ .move = bats_small, .body = &art_form_cyborg_pipe.bat_small },
    .{ .move = carries, .body = &art_form_cyborg_pipe.carry },
    .{ .move = carries, .gain = 2, .body = &art_form_cyborg_pipe.juggle },
    .{ .move = bats, .body = &art_form_cyborg_pipe.bat },
    .{ .move = bats, .gain = 2, .body = &art_form_cyborg_pipe.bat_row },
};
