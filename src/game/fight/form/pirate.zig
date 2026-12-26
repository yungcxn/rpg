//! the pirate's hats: the weapon each is, the swap's ticks, their moves and the body each shows

const std = @import("std");
const combat = @import("../combat.zig");
const held_sets = @import("held_sets.zig");
const BranchRow = @import("../BranchRow.zig");
const Sounds = @import("../Sounds.zig");
const fight_form_pirate_flag = @import("pirate/flag.zig");
const fight_form_pirate_gun = @import("pirate/gun.zig");
const fight_form_pirate_anchor = @import("pirate/anchor.zig");
const Spray = @import("../../fx/Spray.zig");
const pirate_pack = @import("../../art/form/pirate/pack.zig");

pub const Hat = pirate_pack.Hat;
pub const Levels = held_sets.Levels(Hat);
/// the skull tricorn is his from the start
pub const Held = held_sets.Held(Hat, .tricorn, weapon_of);
pub const hat_of = Held.id_of;

pub fn weapon_of(hat: Hat) combat.Weapon {
    return switch (hat) {
        .tricorn => .flag,
        .bicorn => .gun,
        .navy => .anchor,
        .feather => .cutlass,
        .scarf => .captain,
    };
}

/// the change of hats by the bow: a frame's ticks, all of it, and the tick from which the new hat
/// counts (it has turned under water)
pub const frame_ticks = 2;
pub const swap_ticks = (pirate_pack.loose_frames + 1) * frame_ticks;
pub const turned_at = pirate_pack.swap_turn * frame_ticks;

// shortcut: a plain blow and a heavy one a hat, until its weapon is built (pirate-anchor-game on)
pub const files = std.EnumArray(Hat, type).init(.{
    .tricorn = fight_form_pirate_flag,
    .bicorn = fight_form_pirate_gun,
    .navy = fight_form_pirate_anchor,
    .feather = plain(.{ .ticks = .{ 12, 6, 6 }, .reach = 26, .damage = 10 }, .{
        .ticks = .{ 18, 6, 14 },
        .reach = 26,
        .damage = 16,
    }),
    .scarf = plain(.{ .ticks = .{ 12, 6, 20 }, .reach = 36, .damage = 12 }, .{
        .ticks = .{ 20, 4, 22 },
        .reach = 26,
        .damage = 20,
    }),
});

const Blow = struct { ticks: [3]u16, reach: i32, damage: u16 };

const Move = struct {
    windup: u16,
    active: u16,
    recover: u16,
    motion: combat.Motion = .shoot,
    reach: i32,
    sweep: i32 = 26,
    step: i32 = 0,
    damage: u16,
    poise: u8 = 1,
    stamina: u16 = 5,
    charges: bool = false,
    chain_from: u16,
    cancel_from: u16,

    fn of(blow: Blow) Move {
        const windup, const active, const recover = blow.ticks;
        const whole = windup + active + recover;
        return .{
            .windup = windup,
            .active = active,
            .recover = recover,
            .reach = blow.reach,
            .damage = blow.damage,
            .chain_from = whole - 1,
            .cancel_from = windup + active + recover / 2,
        };
    }

    // the chain ends in a blow a little longer and harder
    fn last(move: Move) Move {
        var out = move;
        out.recover += 4;
        out.damage += 2;
        return out;
    }

    fn heavy(move: Move) Move {
        var out = move;
        out.poise = 3;
        out.stamina = 10;
        return out;
    }
};

fn plain(comptime light: Blow, comptime heavy: Blow) type {
    return struct {
        pub const class: combat.Class = .{ .kind = .form, .lights = 2 };
        pub const moves = .{
            .light1 = Move.of(light),
            .light2 = Move.of(light).last(),
            .heavy = Move.of(heavy).heavy(),
            .heavy2 = Move.of(heavy).heavy(),
            .roll_attack = Move.of(light),
            .sprint_attack = Move.of(light),
        };
        pub const finish = combat.Class.keeps_holds;
        pub const branches: []const BranchRow = &.{};
        pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank };
        pub const hit_sprays = Spray.none;
    };
}

pub const Pose = fight_form_pirate_gun.Pose;
pub const Look = fight_form_pirate_gun.Look;

/// the strip `move` shows under `hat` after `ticks`, the tick in it and the way it looks
pub fn pose(hat: Hat, move: combat.Move, gain: usize, ticks: u32, look: Look) Pose {
    const heavy = move == .heavy or move == .heavy2;
    return .{ .tick = ticks, .dir = look.dir, .move = switch (hat) {
        .tricorn => {
            const shown = fight_form_pirate_flag.pose(move, gain, ticks);
            return .{ .move = shown.move, .tick = shown.tick, .dir = look.dir };
        },
        .bicorn => return fight_form_pirate_gun.pose(move, gain, ticks, look),
        .navy => return fight_form_pirate_anchor.pose(move, gain, ticks, look.dir),
        .feather => if (heavy) .light3 else .light1,
        .scarf => if (heavy) .butt else .stab,
    } };
}

test "every hat is a weapon of its own and back" {
    for (std.enums.values(Hat)) |hat| {
        try std.testing.expectEqual(hat, hat_of(weapon_of(hat)).?);
    }
    try std.testing.expectEqual(null, hat_of(.moon));
}

test "the swap: its ticks are the bow's, at every hat, level and facing" {
    for (std.enums.values(Hat)) |hat| for (1..pirate_pack.levels + 1) |level| {
        for (std.enums.values(pirate_pack.Facing)) |facing| {
            const strip = pirate_pack.table.strip(hat, @intCast(level), .swap, facing);
            var ticks: u32 = 0;
            for (pirate_pack.table.ticks[strip.first..][0..strip.count]) |shown| ticks += shown;
            try std.testing.expectEqual(swap_ticks, ticks);
            try std.testing.expectEqual(pirate_pack.loose_frames + 1, strip.count);
        }
    };
}

test "a plain blow's blade is out on the frame its strip lands it" {
    const class = @import("../class.zig");
    const lands = @backingInt(pirate_pack.Flag.hit);
    for (std.enums.values(Hat)) |hat| for ([_]combat.Move{ .light1, .heavy }) |move| {
        switch (hat) {
            .tricorn, .bicorn, .navy => continue,
            .feather, .scarf => {},
        }
        const spec = class.spec(weapon_of(hat), move);
        const look: Look = .{ .dir = .right, .was = .right, .stage = 0 };
        const strip = pirate_pack.table.strip(hat, 1, pose(hat, move, 0, 0, look).move, .right);
        var at: u32 = 0;
        var out = false;
        for (strip.first..strip.first + strip.count) |frame| {
            const next = at + pirate_pack.table.ticks[frame];
            const landing = pirate_pack.table.flags[frame] & lands != 0;
            if (landing) for (at..next) |tick| {
                out = out or spec.out(@intCast(tick));
            };
            at = next;
        }
        try std.testing.expect(out);
        try std.testing.expect(spec.total() >= at);
    };
}
