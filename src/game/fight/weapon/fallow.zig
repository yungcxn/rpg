//! Fallow, the scythe: two rakes and the hook walking backward, three reaps in one press, the spin

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const Spray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
const fallowscythe = @import("../../art/weapon/fallowscythe.zig");
const fallow_beats = @import("../../art/weapon/fallow/beats.zig");

// kb/design/weapons.txt Fallow; what it lays, stands up and poisons: system/weapon/Fallow.zig; the
// light held goes on reaping, one side and the other, backward
// its strokes sound on their contacts: system/weapon/Fallow/din.zig
pub const class: combat.Class = .{ .bag = true, .own_swings = true };
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .fallow_reap,
    .hit = .fallow_hit,
    .clink = .fallow_clink,
    .motions = .{ .back = .fallow_back, .chop = .fallow_hook },
    .levels = .{
        .{},
        .{ .hit = .fallow_squirt },
        .{ .hit = .fallow_glass_crack },
    },
};
// its poison spurts out of the body instead (system/fx/particle.zig poison_spurts)
pub const hit_sprays = Spray.none;

const Drawn = std.enums.EnumArray(combat.Move, ?fallow_beats.Id);
const drawn_by: Drawn = blk: {
    var out: Drawn = .initFill(null);
    out.set(.light1, .rake);
    out.set(.light2, .rake_back);
    out.set(.light3, .hook);
    out.set(.arm_light1, .mow);
    out.set(.arm_light2, .mow_back);
    out.set(.heavy, .swathe);
    out.set(.heavy2, .swathe);
    out.set(.charged, .spin);
    out.set(.roll_attack, .roll_reap);
    out.set(.sprint_attack, .run_reap);
    out.set(.riposte, .open_hook);
    out.set(.parry, .guard);
    break :blk out;
};

/// how his body and the scythe go through `move`, null: none of its own
pub fn drawn(move: combat.Move, level: u2) ?fallow_beats.Move {
    return fallow_beats.of(drawn_by.get(move) orelse return null, level);
}

/// the moves at the first weapon level, and at the second and third
pub const moves = delta(0);
pub const raised = [2]Delta{ delta(1), delta(2) };

const Delta = struct {
    light1: combat.Spec,
    light2: combat.Spec,
    light3: combat.Spec,
    arm_light1: combat.Spec,
    arm_light2: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    charge: struct { motion: combat.Motion = .spin } = .{},
    charged: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
};

// what a blow says beside its beats
const Blow = struct {
    motion: combat.Motion,
    damage: u16 = 15,
    poise: u8 = 1,
    reach: i32,
    sweep: i32 = 42,
    step: i32 = 0,
    stamina: u16,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    // the light key still down goes on into this one
    on: ?combat.Move = null,
    charges: bool = false,
    invulnerable: bool = false,
    // ticks after its last stroke nothing else begins, null: a share of what is left
    waits: ?u16 = null,
};

// its ticks as he is drawn
fn timed(move: combat.Move, level: u2, own: Blow) combat.Spec {
    const beats = drawn(move, level).?;
    const strikes = beats.strikes();
    const end = strikes.from + strikes.ticks;
    const after = beats.ticks() - end;
    return .{
        .windup = strikes.from,
        .active = strikes.ticks,
        .recover = after,
        .motion = own.motion,
        .damage = own.damage,
        .poise = own.poise,
        .reach = own.reach,
        .sweep = own.sweep,
        .step = own.step,
        .invulnerable = own.invulnerable,
        .stamina = own.stamina,
        .chain = own.chain,
        .chain_heavy = own.chain_heavy,
        .chain_from = end + (own.waits orelse after / 4),
        .cancel_from = end + (own.waits orelse after / 2),
        .charges = own.charges,
        .niche = .{ .held = own.on },
    };
}

// px from his ground point to the rim of his feet's box
const feet_half = 8;

fn delta(level: u2) Delta {
    const half_blade = @as(i32, fallowscythe.long[level]) / 2;
    const rakes = @as(i32, fallow_beats.set_far[level]) + half_blade - feet_half;
    const reaps = @as(i32, fallowscythe.pole[level]) + half_blade - feet_half;
    return .{
        .light1 = timed(.light1, level, .{
            .motion = .reap,
            .reach = rakes,
            .stamina = 8,
            .chain = .light2,
            .on = .arm_light2,
        }),
        .light2 = timed(.light2, level, .{
            .motion = .back_reap,
            .reach = rakes,
            .stamina = 8,
            .chain = .light3,
            .on = .arm_light1,
        }),
        .light3 = timed(.light3, level, .{
            .motion = .hook,
            .damage = 25,
            .poise = 2,
            .reach = rakes + 4,
            .sweep = 26,
            .stamina = 9,
            .on = .arm_light1,
        }),
        .arm_light1 = timed(.arm_light1, level, .{
            .motion = .reap,
            .reach = rakes,
            .stamina = 8,
            .chain = .light3,
            .on = .arm_light2,
        }),
        .arm_light2 = timed(.arm_light2, level, .{
            .motion = .back_reap,
            .reach = rakes,
            .stamina = 8,
            .chain = .light3,
            .on = .arm_light1,
        }),
        .heavy = timed(.heavy, level, swathe(reaps, .heavy2)),
        .heavy2 = timed(.heavy2, level, swathe(reaps, .heavy)),
        .charged = timed(.charged, level, .{
            .motion = .spin,
            .poise = 3,
            .reach = reaps,
            .sweep = 2 * (reaps + feet_half),
            .stamina = 11,
        }),
        .roll_attack = timed(.roll_attack, level, .{
            .motion = .reap,
            .reach = reaps + 4,
            .step = fixed.sub(1.2),
            .stamina = 8,
        }),
        .sprint_attack = timed(.sprint_attack, level, .{
            .motion = .reap,
            .damage = 20,
            .poise = 2,
            .reach = reaps + 4,
            .step = fixed.sub(2.2),
            .stamina = 8,
        }),
        .riposte = timed(.riposte, level, .{
            .motion = .hook,
            .damage = 90,
            .poise = 0,
            .reach = rakes + 4,
            .stamina = 0,
            .chain = null,
            .invulnerable = true,
        }),
    };
}

// one press reaps three times: whom it struck the row falls on
fn swathe(comptime reach: i32, comptime next: combat.Move) Blow {
    return .{
        .motion = .broad_sweep,
        .poise = 2,
        .reach = reach,
        .stamina = 9,
        .chain_heavy = next,
        .charges = true,
        // what it let stand begins to fall first
        .waits = fallow_beats.row_waits + 2,
    };
}

test "fallow: every level's moves run as they are drawn, each level reaches farther" {
    const t = std.testing;
    const levels = [3]Delta{ moves, raised[0], raised[1] };
    for (levels, 0..) |own, i| {
        for ([_]combat.Move{ .light1, .heavy, .charged }, [_]combat.Spec{
            own.light1, own.heavy, own.charged,
        }) |move, spec| {
            const beats = drawn(move, @intCast(i)).?;
            try t.expectEqual(beats.ticks(), spec.windup + spec.active + spec.recover);
        }
        if (i == 0) continue;
        try t.expect(own.light1.reach > levels[i - 1].light1.reach);
        try t.expect(own.heavy.reach > levels[i - 1].heavy.reach);
    }
}
