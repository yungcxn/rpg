//! the Lure: his lamps go out through the foes and home again; the beast of the deep takes who came

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const acts = @import("../wolf/acts.zig");

pub const sheet: alien_pack.Sheet = .lure;
pub const Strips = alien_pack.Tables.Of(sheet);
pub const Beasts = alien_pack.Tables.Of(.lurebeast);
const levels = alien_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    .own_hit_look = true,
    // his strip says how many px a tick of the leap goes
    .roll = .{ .ticks = leap_ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{
            .tap = .light1,
            .holds = &.{
                .{ .tap = .light1, .held = leads, .let_go = lets },
                .{ .tap = recalls, .held = leads, .let_go = lets },
            },
        },
        .heavy = .{ .tap = .heavy, .hold = calls, .hold_least = first_home, .let_go = casts },
    },
};

/// he may act again; the rest of his leap plays out as long as he stands
pub const leap_ticks = 26;

/// light held: the stick moves the lamp sent last, foes come after it; let go it flares
pub const leads: combat.Move = .arm_light1;
pub const lets: combat.Move = .arm_light2;
/// a light with every lamp out: the farthest comes home through whom it meets
pub const recalls: combat.Move = .arm_light3;
/// heavy held: the lamps come home, each shuts round him as a skin of light
pub const calls: combat.Move = .arm_heavy1;
/// let go: the skins grow to one great lamp, he heaves it, the greatest of the deep comes for it
pub const casts: combat.Move = .arm_heavy2;

pub const Act = enum { sends, leads, lets, recalls, bites, calls, casts };
pub const act_of = acts.Of(Act, .init(.{
    .sends = .light1,
    .leads = leads,
    .lets = lets,
    .recalls = recalls,
    .bites = .heavy,
    .calls = calls,
    .casts = casts,
})).act;

/// what he carries from move to move; how many lamps are out his system says
pub const Carried = struct {
    /// lamps that are not on his crest
    out: u2 = 0,
    /// skins of light round him
    skins: u2 = 0,
    /// they are in the great lamp, that is off his hand
    threw: bool = false,
    /// the lamp he leads is right before him
    near: bool = false,
    /// a light out of the end of a light: he does not stand up between them
    again: bool = false,
    last: ?Act = null,

    /// once a tick, whatever he does
    pub fn step(self: *Carried, strikes: bool) void {
        if (!strikes) self.last = null;
    }
};

pub fn pressed(move: combat.Move, carried: Carried, gain: usize) combat.Move {
    if (move != .light1) return move;
    return if (carried.out > gain) recalls else .light1;
}

pub fn moves_on(move: combat.Move, carried: Carried, ticks: u32, gain: usize) Carried {
    var out = carried;
    const act = act_of(move) orelse return out;
    if (ticks == 0) out.again = act == .sends and carried.last == .sends;
    out.threw = act == .casts and ticks >= heaves_at(gain);
    out.last = act;
    return out;
}

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

pub fn pose(move: combat.Move, ticks: u32, gain: usize, carried: Carried) Pose {
    const act = act_of(move) orelse return looped(.idle, ticks, gain);
    return switch (act) {
        .sends => in_row(&.{
            if (carried.again and gain > 0) .light2 else .light,
            .light_end,
        }, ticks, gain),
        .leads => leading: {
            const own = ticks_of(.held_in, gain);
            if (ticks < own) break :leading .{ .move = .held_in, .tick = ticks };
            const strip: Strips.Move = if (carried.near) .held_near else .held;
            break :leading looped(strip, ticks - own, gain);
        },
        .lets => in_row(&.{if (gain > 0) .flare else .held_out}, ticks, gain),
        .recalls => in_row(&.{.recall}, ticks, gain),
        .bites => in_row(&.{.heavy}, ticks, gain),
        .calls => calling: {
            const own = ticks_of(.home_in, gain);
            if (ticks < own) break :calling .{ .move = .home_in, .tick = ticks };
            break :calling looped(.home, ticks - own, gain);
        },
        .casts => casting: {
            // the coat was spent before he let it go
            const spent = carried.skins == 0 and !carried.threw;
            if (spent) break :casting last_of(.home_out, ticks, gain);
            // the great one is longer under the land than he hauls
            if (ticks >= rises_at(gain)) break :casting last_of(
                .last_end,
                ticks - rises_at(gain),
                gain,
            );
            break :casting in_row(&.{ .last, .fish, .tug, .haul }, ticks, gain);
        },
    };
}

// strips one after the other, the last frame of the last one stays
fn in_row(strips: []const Strips.Move, ticks: u32, gain: usize) Pose {
    var left = ticks;
    for (strips) |strip| {
        const whole = ticks_of(strip, gain);
        if (left < whole) return .{ .move = strip, .tick = left };
        left -= whole;
    }
    const last = strips[strips.len - 1];
    return .{ .move = last, .tick = ticks_of(last, gain) - 1 };
}

fn last_of(strip: Strips.Move, ticks: u32, gain: usize) Pose {
    return .{ .move = strip, .tick = @min(ticks, ticks_of(strip, gain) - 1) };
}

fn looped(move: Strips.Move, ticks: u32, gain: usize) Pose {
    const whole = ticks_of(move, gain);
    var tick = ticks;
    // a hold goes on for a few rounds at most: cheaper than a divide
    while (tick >= whole) tick -= whole;
    return .{ .move = move, .tick = tick };
}

/// the tick of a light the lamp is off his crest, and of a recall it is called
pub const leaves_at = 10;
pub const called_at = 14;
// a key still held then goes on into its held move
pub const held_from = 12;
/// ticks into the held heavy the lamps are called at, one after the other, and by which the first
/// is home however far it was
pub const calls_from = 8;
pub const calls_every = 12;
pub const first_home = 44;
/// the tick a held lamp let go flares, from the second level on
pub fn flares_at(gain: usize) ?u16 {
    return if (gain == 0) null else lands_at(.flare, gain);
}

/// ticks into the heavy the beast shuts its mouth; it breaks the turf with his first tick
fn bites_at(gain: usize) u16 {
    return lands_at(.heavy, gain);
}

/// ticks into the last one: the skins run up him; the great lamp leaves his hands; the tug; the
/// great one breaks the turf, shuts, and gives the lamps back
pub const climbs_at = 10;
pub fn heaves_at(gain: usize) u16 {
    return lands_at(.last, gain);
}
pub fn tugs_at(gain: usize) u16 {
    return ticks_of(.last, gain) + ticks_of(.fish, gain);
}
pub fn great_at(gain: usize) u16 {
    return tugs_at(gain) + ticks_of(.tug, gain) + 6;
}
fn shuts_at(gain: usize) u16 {
    return great_at(gain) + beast_ticks(.great, gain);
}
pub fn rises_at(gain: usize) u16 {
    return shuts_at(gain) + 36;
}

/// px from his feet a lamp flies to, to the side and up or down the field
pub const sent_px = [2]i32{ 78, 62 };
/// and the great one
pub const thrown_px = [levels][2]i32{ .{ 72, 58 }, .{ 60, 58 }, .{ 66, 58 } };

/// what each takes, by the weapon's level
pub const harm = struct {
    /// an eye on its way out or home
    pub const eye = [levels]u16{ 7, 8, 9 };
    /// one the stick leads into a foe, and as it flares
    pub const led = 3;
    pub const flare = [levels]u16{ 0, 13, 16 };
    pub const bite = [levels]u16{ 24, 28, 32 };
    /// each more it has in its mouth
    pub const bite_more = 3;
    /// who touches the coat
    pub const coat = 6;
    /// the great one, a skin more a third more
    pub const great = [levels]u16{ 40, 36, 34 };
    pub const great_more = 12;
};

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Swing = struct {
    windup: u16,
    active: u16 = 1,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    // his lamps strike, never his hands
    cast: combat.Cast = .own,
    stamina: u16 = 0,
    // his strips say how far he goes
    step: i32 = 0,
    armor: bool = false,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn table(comptime gain: usize) Moves {
    const sends = tapped(ticks_of(.light, gain) + ticks_of(.light_end, gain), leaves_at + 8);
    const held: Swing = .{
        .windup = 0,
        .recover = 1,
        .cancel_from = 1,
        .niche = .{ .drain = 2 },
    };
    const lets_go = ticks_of(if (gain > 0) .flare else .held_out, gain);
    const flares = flares_at(gain) orelse 4;
    const bites = ticks_of(.heavy, gain);
    const last = rises_at(gain) + ticks_of(.last_end, gain);
    return .{
        .light1 = sends,
        // never pressed: his keys name his moves
        .roll_attack = sends,
        .sprint_attack = sends,
        .arm_light1 = held,
        .arm_light2 = .{
            .windup = 0,
            .recover = lets_go - 1,
            .chain = .light1,
            .chain_from = flares + 8,
            .cancel_from = flares + 2,
        },
        .arm_light3 = tapped(ticks_of(.recall, gain), called_at + 6),
        .heavy = .{
            .windup = held_from,
            .recover = bites - held_from - 1,
            .stamina = 8,
            .chain = .light1,
            .chain_from = bites_at(gain) + 12,
            .cancel_from = bites_at(gain) + 4,
        },
        .arm_heavy1 = held,
        .arm_heavy2 = .{
            .windup = heaves_at(gain),
            .recover = last - heaves_at(gain) - 1,
            // both hands under it: a blow hurts him, he heaves it all the same
            .armor = true,
            .stamina = 4,
            .chain = .light1,
            .chain_from = last - 6,
            // it is in the air: the great one comes for it whatever he does
            .cancel_from = heaves_at(gain) + 14,
        },
    };
}

fn tapped(whole: u16, free: u16) Swing {
    return .{
        .windup = held_from,
        .recover = whole - held_from - 1,
        .stamina = 4,
        .chain = .light1,
        .chain_from = free,
        .cancel_from = free,
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until his own are picked (alien-lure-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

/// the strips run alike to every side (test)
pub fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}
fn beast_ticks(strip: Beasts.Move, gain: usize) u16 {
    return Beasts.ticks(strip, @intCast(gain + 1), .right);
}

test "lure: his strips take as long to every side and land on the same tick" {
    const t = std.testing;
    const facings = std.enums.values(@import("form_pack").Facing);
    for (std.enums.values(Strips.Move)) |move| for (1..levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        for (facings) |facing| {
            try t.expectEqual(
                Strips.ticks(move, level, .right),
                Strips.ticks(move, level, facing),
            );
            const lands = Strips.lands(move, level, .right);
            try t.expectEqual(lands, Strips.lands(move, level, facing));
        }
    };
}

test "lure: every tick of every move of his shows a frame of his sheet" {
    const t = std.testing;
    for (std.enums.values(combat.Move)) |move| for (0..levels) |gain| for (0..500) |tick| {
        for ([_]bool{ false, true }) |yes| {
            const now = pose(move, @intCast(tick), gain, .{ .near = yes, .again = yes });
            try t.expect(now.tick < ticks_of(now.move, gain));
        }
    };
}

test "lure: with every lamp out a light calls one home, else it sends the next" {
    const t = std.testing;
    for (0..levels) |gain| for (0..gain + 2) |out| {
        const move = pressed(.light1, .{ .out = @intCast(out) }, gain);
        try t.expectEqual(if (out == gain + 1) recalls else combat.Move.light1, move);
    };
}
