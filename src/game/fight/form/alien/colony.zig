//! the Colony: a line of beads made of those he felled; each press the first does its trade

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const Facing = @import("form_pack").Facing;
const acts = @import("../wolf/acts.zig");
pub const BeadLine = @import("BeadLine.zig");

pub const sheet: alien_pack.Sheet = .colony;
pub const Strips = alien_pack.Tables.Of(sheet);
const levels = alien_pack.levels;

pub const class: combat.Class = .{
    .kind = .form,
    .lights = 1,
    .own_chains = true,
    .own_swings = true,
    // his strip says how many px a tick of the dash goes
    .roll = .{ .ticks = dash_ticks, .speed = fixed.one, .stamina = 4 },
    .keys = .{
        .light = .{
            .tap = .light1,
            .hold = works,
            .hold_from = .light1,
            .hold_least = works_least,
        },
        .heavy = .{ .tap = .heavy, .hold = wakes, .let_go = looses },
    },
};
const dash_ticks = 22;
/// what the sting takes grown big, at the first level; 3 more a level
pub const sting_harm = 30;

/// light held: the first works on, he watches it
pub const works: combat.Move = .arm_light1;
/// heavy held: one after another they wake; let go, each goes for the same spot
pub const wakes: combat.Move = .arm_heavy1;
pub const looses: combat.Move = .arm_heavy2;

pub const Act = enum { sends, works, great, wakes, looses };
pub const act_of = acts.Of(Act, .init(.{
    .sends = .light1,
    .works = works,
    .great = .heavy,
    .wakes = wakes,
    .looses = looses,
})).act;

/// what he carries from move to move, from weapon to weapon and from body to body
pub const Carried = struct {
    line: BeadLine = .{},
    /// ticks since he took a part up
    taken: u16 = std.math.maxInt(u16),

    pub fn step(self: *Carried) void {
        self.taken +|= 1;
    }
};

pub fn pressed(move: combat.Move, _: Carried, _: usize) combat.Move {
    return move;
}

// the held light begins here: as the first bead is at the foe
const works_from = 18;
// his own arm is home by then
const works_least = ticks_of(.light, 0) - works_from;
// ticks into the heavy at which the key still held wakes the line instead
const heavy_held_at = 12;

/// a strip of his sheet and the tick in it
pub const Pose = struct { move: Strips.Move, tick: u32 };

/// his arm is home sooner to one side than to another: each strip by its own length
pub fn pose(move: combat.Move, ticks: u32, gain: usize, facing: Facing) Pose {
    const look: Look = .{ .level = @intCast(gain + 1), .facing = facing };
    return switch (act_of(move) orelse return look.looped(.idle, ticks)) {
        .sends => look.ended(.light, ticks),
        .works => look.ended(.light, ticks + works_from),
        .great => look.ended(.heavy, ticks),
        .wakes => waking: {
            const own = look.ticks(.wake);
            if (ticks < own) break :waking .{ .move = .wake, .tick = ticks };
            break :waking look.looped(.held, ticks - own);
        },
        .looses => look.ended(.line, ticks),
    };
}

const Look = struct {
    level: u2,
    facing: Facing,

    fn ticks(self: Look, strip: Strips.Move) u16 {
        return Strips.ticks(strip, self.level, self.facing);
    }

    fn ended(self: Look, strip: Strips.Move, tick: u32) Pose {
        const whole = self.ticks(strip);
        if (tick < whole) return .{ .move = strip, .tick = tick };
        return self.looped(.idle, tick - whole);
    }

    fn looped(self: Look, strip: Strips.Move, from: u32) Pose {
        const whole = self.ticks(strip);
        var tick = from;
        // a hold goes on for a few rounds at most: cheaper than a divide
        while (tick >= whole) tick -= whole;
        return .{ .move = strip, .tick = tick };
    }
};

/// the tick the bead leaves his arm
pub fn throws_at(act: Act, gain: usize) u16 {
    return switch (act) {
        .sends => lands_at(.light, gain),
        .great => lands_at(.heavy, gain),
        .looses => lands_at(.line, gain),
        .works, .wakes => 0,
    };
}

/// how many of his line are awake at tick `ticks` of the held heavy
pub fn awake(ticks: u32, gain: usize) usize {
    const strip = Strips.strip(.wake, @intCast(gain + 1), .right);
    var count: usize = 0;
    var from: u32 = 0;
    for (alien_pack.Tables.frames[strip.first..][0..strip.count]) |*frame| {
        if (from > ticks) break;
        if (Strips.blow(frame) != null) count += 1;
        from += frame.ticks;
    }
    return count;
}

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Swing = struct {
    windup: u16,
    active: u16 = 1,
    recover: u16,
    // his body is the pack's: no pose of the sheet
    motion: combat.Motion = .shoot,
    // the beads strike, on their own clocks (system/weapon/Colony.zig)
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    knock: i32 = 0,
    stamina: u16 = 0,
    step: i32 = 0,
    chain: ?combat.Move = .light1,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = 1,
    cancel_from: u16 = 1,
    niche: combat.Niche = .{},
};
const Moves = struct {
    light1: Swing,
    roll_attack: Swing,
    sprint_attack: Swing,
    arm_light1: Swing,
    heavy: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
};

fn table(comptime gain: usize) Moves {
    const sends: Swing = .{
        .windup = works_from,
        .recover = ticks_of(.light, gain) - works_from - 1,
        .stamina = 4,
        .chain_from = 26,
        .cancel_from = 20,
    };
    const held: Swing = .{ .windup = 0, .recover = 1 };
    return .{
        .light1 = sends,
        .roll_attack = sends,
        .sprint_attack = sends,
        .arm_light1 = held,
        .heavy = .{
            .windup = heavy_held_at,
            .recover = ticks_of(.heavy, gain) - heavy_held_at - 1,
            .damage = sting_harm + 3 * gain,
            .stamina = 8,
            .chain_from = 44,
            .cancel_from = 30,
        },
        .arm_heavy1 = held,
        .arm_heavy2 = .{
            .windup = lands_at(.line, gain),
            .recover = ticks_of(.line, gain) - lands_at(.line, gain) - 1,
            .stamina = 8,
            .chain_from = 44,
            .cancel_from = 34,
        },
    };
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: stand-ins, until its own are picked (alien-colony-game)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .thud };
pub const hit_sprays = Spray.none;

fn ticks_of(strip: Strips.Move, gain: usize) u16 {
    return Strips.ticks(strip, @intCast(gain + 1), .right);
}
fn lands_at(strip: Strips.Move, gain: usize) u16 {
    return Strips.lands(strip, @intCast(gain + 1), .right).?;
}

test {
    _ = BeadLine;
}

test "colony: he throws on the same tick to every side" {
    const t = std.testing;
    for ([_]Strips.Move{ .light, .heavy, .wake, .line }) |move| for (1..levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        for (std.enums.values(Facing)) |facing| {
            const lands = Strips.lands(move, level, .right).?;
            try t.expectEqual(lands, Strips.lands(move, level, facing).?);
        }
    };
}

test "colony: every tick of every move shows a frame; held, as many wake as the line holds" {
    const t = std.testing;
    for (0..levels) |gain| {
        for (std.enums.values(combat.Move)) |move| for (std.enums.values(Facing)) |facing| {
            for (0..400) |tick| {
                const now = pose(move, @intCast(tick), gain, facing);
                try t.expect(now.tick < Strips.ticks(now.move, @intCast(gain + 1), facing));
            }
        };
        try t.expectEqual(1, awake(0, gain));
        try t.expectEqual(BeadLine.holds[gain], awake(300, gain));
    }
}
