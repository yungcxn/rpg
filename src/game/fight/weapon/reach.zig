//! Shepherd's Reach, the spear: thrusts, levelled run, bell strike, rake (kb/design/weapons.txt)

const std = @import("std");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const reach_beats = @import("../../art/weapon/reach/beats.zig");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");

// px short of its full reach a thrust's point holds a light mob off at
pub const bay_short = 4;
// px a tick the levelled run throws a light mob aside, and how far that throw leans ahead
// (1: as much ahead as aside)
pub const aside_knock = fixed.sub(4);
pub const aside_ahead = 40;
// the heavies hop back off a heavy body this far, and the px short of one that ends the run in a
// hop back
const hop = fixed.sub(30);
pub const bump_px = 4;
const Rounds = reach_beats.Rounds;
/// px from between his feet its point goes round in, by blade level
pub const round_reach = [3]i32{ 36, 39, 43 };

/// the beats `move` is drawn and strikes by, null: it has none
pub fn drawn(move: combat.Move, view: reach_beats.View) ?BladeBeat.Move {
    return reach_beats.of(beats_of(move) orelse return null, view);
}

pub fn beats_of(move: combat.Move) ?reach_beats.Id {
    return drawn_by.get(move);
}

pub const rake_rounds = Rounds.count;

const drawn_by: std.enums.EnumArray(combat.Move, ?reach_beats.Id) = blk: {
    var out: std.enums.EnumArray(combat.Move, ?reach_beats.Id) = .initFill(null);
    out.set(.light1, .low);
    out.set(.light2, .rising);
    out.set(.light3, .long);
    out.set(.heavy, .heavy);
    out.set(.heavy2, .spring);
    out.set(.roll_attack, .low);
    out.set(.sprint_attack, .run_out);
    out.set(.riposte, .long);
    break :blk out;
};
const low = ticks_of(.low);
const rising = ticks_of(.rising);
const long = ticks_of(.long);
const heavy = ticks_of(.heavy);
const spring = ticks_of(.spring);

const Ticks = struct { windup: u16, active: u16, recover: u16 };

// what is drawn strikes, the same ticks from every side
fn ticks_of(id: reach_beats.Id) Ticks {
    const beats = reach_beats.of(id, .side);
    const strikes = beats.strikes();
    return .{
        .windup = strikes.from,
        .active = strikes.ticks,
        .recover = beats.ticks() - strikes.from - strikes.ticks,
    };
}

// stamina each stride of the held run
const ram_stamina = 1;

// the point holds light mobs off at its end; the heavy strikes with the bell, the held heavy
// rakes the herd into one heap
pub const class: combat.Class = .{ .bag = true };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// the hits by move and level: system/weapon/Reach.zig hit_sound
pub const sounds: Sounds = .{
    .swing = .reach_jab,
    .hit = .reach_stab,
    .clink = .reach_clink,
    .motions = .{
        .reach_thrust = .reach_thrust,
        .reach_level = .reach_level,
        .reach_hook = .reach_hook,
        .reach_rake = .reach_rake,
    },
    .levels = .{
        .{ .swing = .reach_ding },
        .{ .swing = .reach_dang },
        .{ .swing = .reach_dong },
    },
};
// the plain crook kicks up dust, the bell's sparks of brass, the leaf blade steel and the
// ribbon's flecks
pub const hit_sprays: [3][]const Spray = .{
    &.{Spray.of(.dust, 3, 1.2, 0.8, 0.6)},
    &.{Spray.of(.spark, 3, 1.4, 1.0, 1.2)},
    &.{ Spray.of(.spark, 3, 0.6, 1.8, 1.0), Spray.of(.paint, 3, 1.2, 1.0, 1.2) },
};
// px from his feet's edge to where its point is drawn, by blade level
const Point = struct { thrust: i32, long: i32, run: i32, fall: i32 };
const points = [3]Point{
    .{ .thrust = 32, .long = 35, .run = 29, .fall = 33 },
    .{ .thrust = 35, .long = 38, .run = 32, .fall = 36 },
    .{ .thrust = 39, .long = 42, .run = 36, .fall = 40 },
};

pub const moves = Leveled(0).table;
pub const raised = .{ Leveled(1).table, Leveled(2).table };

fn Leveled(comptime gain: u2) type {
    const point = points[gain];
    return struct {
        const table = .{
            .light1 = .{
                .windup = low.windup,
                .active = low.active,
                .recover = low.recover,
                .motion = .reach_jab,
                .reach = point.thrust,
                .sweep = 12,
                .step = fixed.sub(0.5),
                .stamina = 5,
                .chain_from = 13,
                .cancel_from = 16,
                .niche = .{ .stance = .reach_level },
            },
            .light2 = .{
                .windup = rising.windup,
                .active = rising.active,
                .recover = rising.recover,
                .motion = .reach_jab,
                .reach = point.thrust,
                .sweep = 12,
                .step = fixed.sub(0.5),
                .stamina = 5,
                .chain_from = 12,
                .cancel_from = 16,
                .niche = .{ .stance = .reach_level },
            },
            .light3 = .{
                .windup = long.windup,
                .active = long.active,
                .recover = long.recover,
                .motion = .reach_thrust,
                .reach = point.long,
                .sweep = 14,
                .step = fixed.sub(1.6),
                .stamina = 6,
                .chain_from = 18,
                .cancel_from = 22,
                .niche = .{ .stance = .reach_level },
            },
            // the stance a held light comes level in, until the run starts (Player.leveling)
            .reach_level = .{
                .windup = combat.charge_min,
                .active = 0,
                .recover = 0,
                .motion = .reach_level,
            },
            .reach_run = .{
                .windup = 1,
                .active = 9,
                .recover = 2,
                .motion = .reach_level,
                .damage = 10,
                .poise = 1,
                .reach = point.run,
                .sweep = 18,
                .step = 0,
                .stamina = ram_stamina,
                .chain_from = 10,
                .cancel_from = 10,
                .niche = .{
                    .walk = fixed.sub(1.6),
                    .steers = true,
                    .held = .reach_run,
                    .let_go = .sprint_attack,
                },
            },
            .heavy = .{
                .windup = heavy.windup,
                .active = heavy.active,
                .recover = heavy.recover,
                .motion = .reach_hook,
                .reach = point.fall,
                .sweep = 20,
                .step = fixed.sub(0.8),
                .stamina = 8,
                .charges = true,
                .chain_from = 36,
                .cancel_from = 24,
                .niche = .{ .back_hop = hop },
            },
            // pressed again it springs back in over the ground the hop gave
            .heavy2 = .{
                .windup = spring.windup,
                .active = spring.active,
                .recover = spring.recover,
                .motion = .reach_hook,
                .reach = point.fall,
                .sweep = 20,
                .step = fixed.sub(0.8),
                .stamina = 8,
                .chain_from = 34,
                .cancel_from = 22,
                .niche = .{ .back_hop = hop, .spring = fixed.sub(3.0) },
            },
            .charge = .{ .motion = .reach_rake },
            // `area` is the widest level's round; the pole itself strikes where it is drawn
            .charged = .{
                .windup = Rounds.windup,
                .active = Rounds.active,
                .recover = Rounds.recover,
                .motion = .reach_rake,
                .damage = 30,
                .reach = 0,
                .step = 0,
                .stamina = 18,
                .cancel_from = Rounds.windup + Rounds.active + 8,
                .niche = .{ .area = round_reach[gain], .back_hop = hop },
            },
            // the run stopped short of a heavy body: the level spear held, a hop back
            .run_hop = .{
                .windup = 1,
                .active = 1,
                .recover = combat.hop_wait + combat.back_hop_ticks + 2,
                .motion = .reach_level,
                .damage = 0,
                .reach = 0,
                .step = 0,
                .stamina = 0,
                .niche = .{ .back_hop = hop },
            },
            .roll_attack = .{ .motion = .reach_jab, .reach = point.thrust, .sweep = 12 },
            .sprint_attack = .{ .motion = .reach_thrust, .reach = point.long, .sweep = 14 },
            .riposte = .{ .motion = .reach_thrust, .reach = 24 },
        };
    };
}
