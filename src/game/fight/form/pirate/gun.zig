//! the pirate's swivel gun: its keys, its moves by level, his way and height through each of them

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");

pub const class: combat.Class = .{
    .kind = .form,
    .lights = combat.lights.len,
    .own_chains = true,
    .own_swings = true,
    .keys = .{
        .light = .{ .tap = .light1, .hold = digs, .hold_from = .light3, .let_go = braced },
        // a tick past the first load: its system must have seen it slide in
        .heavy = .{ .tap = .heavy, .hold = mounts, .hold_least = Ride.least + 1, .let_go = bursts },
    },
};
/// light held as the stamp ends: he digs in, let go he shoots and keeps his place
pub const digs: combat.Move = .arm_light1;
pub const braced: combat.Move = .arm_light2;
/// heavy held: up on to the gun, a load a stage, let go they go off below him
pub const mounts: combat.Move = .arm_heavy1;
pub const bursts: combat.Move = .arm_heavy2;

/// what he does in a move of his
const Deed = enum { none, shove, turn, stamp, volley, digs, braced, leap, ride, burst };
pub const deeds = std.enums.EnumArray(combat.Move, Deed).initDefault(.none, .{
    .light1 = .shove,
    .light2 = .turn,
    .light3 = .stamp,
    .light4 = .volley,
    .arm_light1 = .digs,
    .arm_light2 = .braced,
    .heavy = .leap,
    .arm_heavy1 = .ride,
    .arm_heavy2 = .burst,
});

/// in the order they slide in, so the last one is the first out
pub const Load = enum(u2) { ball, chain, grape };
pub const levels = 3;
/// px of the barrel from his sword hand to its mouth
pub const long = [levels]i32{ 15, 27, 35 };
const frame_ticks = 2;

/// the shove lands on one tick, the turn sweeps from one to the other, the breech comes down
pub const shoves_at = 16;
pub const Turn = struct {
    pub const from = 12;
    pub const to = 34;
    const ticks = 42;

    /// what a frame shows: how far round the gun lies, degrees on the ground from where he looks,
    /// and the body for it, a quarter each and a frame of that quarter's strip
    const Step = struct { degrees: f32, quarter: u2, frame: u8 };
    const steps = [ticks / frame_ticks]Step{
        .{ .degrees = 9, .quarter = 0, .frame = 2 },
        .{ .degrees = 9, .quarter = 0, .frame = 2 },
        .{ .degrees = 9, .quarter = 0, .frame = 2 },
        .{ .degrees = -25, .quarter = 0, .frame = 1 },
        .{ .degrees = -44, .quarter = 0, .frame = 0 },
        .{ .degrees = -52, .quarter = 3, .frame = 3 },
        .{ .degrees = -40, .quarter = 0, .frame = 0 },
        .{ .degrees = -19, .quarter = 0, .frame = 1 },
        .{ .degrees = 9, .quarter = 0, .frame = 2 },
        .{ .degrees = 41, .quarter = 0, .frame = 3 },
        .{ .degrees = 79, .quarter = 1, .frame = 1 },
        .{ .degrees = 120, .quarter = 1, .frame = 3 },
        .{ .degrees = 304, .quarter = 3, .frame = 3 },
        .{ .degrees = 335, .quarter = 0, .frame = 1 },
        .{ .degrees = 357, .quarter = 0, .frame = 2 },
        .{ .degrees = 370, .quarter = 0, .frame = 2 },
        .{ .degrees = 374, .quarter = 0, .frame = 2 },
        .{ .degrees = 378, .quarter = 0, .frame = 2 },
        .{ .degrees = 380, .quarter = 0, .frame = 2 },
        .{ .degrees = 378, .quarter = 0, .frame = 2 },
        .{ .degrees = 374, .quarter = 0, .frame = 2 },
    };

    pub fn degrees(ticks_in: u32) f32 {
        return steps[@min(ticks_in / frame_ticks, steps.len - 1)].degrees;
    }
};
pub const Stamp = struct {
    pub const lands: u32 = 24;
    /// the first load slides home, the next ones so many ticks on
    pub const first = 26;
    pub const apart = 6;
    /// the tick of the strip his hands let go of it: it stands by itself in the turf
    pub const leaves = 16;
    /// up and down the field he rams it down from over his shoulder
    pub const leaves_upright = 22;
    const rest = 4;
    const lay = 8;

    /// the tick the last band is lit and stood, he lays it down
    fn laid(gain: usize) u16 {
        return first + apart * @as(u16, @intCast(gain + 1)) + rest;
    }
};
/// a load's own shot; the ball's is the kick
const shot_ticks = 12;
/// the ball throws him back: press, up, down, skid
const Kick = struct {
    press: u16 = 6,
    up: u16,
    down: u16,
    skid: u16,

    fn whole(self: Kick) u16 {
        return self.press + self.up + self.down + self.skid;
    }
};
const kicks = [levels]Kick{
    .{ .up = 8, .down = 0, .skid = 16 },
    .{ .up = 10, .down = 6, .skid = 20 },
    .{ .up = 12, .down = 8, .skid = 24 },
};
const settle_ticks = 10;
const brace_ticks = 26;
const brace_press = 4;

/// heavy tapped: ready, the gun swung behind him, its shot, the flight, the skid, before him again
pub const Leap = struct {
    pub const swings = 8;
    pub const shot = 26;
    pub const flies = 28;
    pub const flight = [levels]u16{ 16, 18, 22 };
    /// the way and the height of it, px
    pub const far = [levels]f32{ 46, 58, 84 };
    const high = [levels]f32{ 6, 8, 10 };
    const high_along = [levels]f32{ 4, 5, 5.5 };
    const skid = 10;
    const bring = 12;
    const turn_ticks = 6;
    const heel_ticks = 4;
    /// the ticks of their strips it lies behind him from and till
    pub const swing_lies = 8;
    pub const bring_lies = 6;

    pub fn lands(gain: usize) u32 {
        return flies + flight[gain];
    }

    /// of the whole way, 0 to 1, `ticks` into the move
    pub fn share(gain: usize, ticks: u32) f32 {
        if (ticks < flies) return 0;
        const flown: f32 = @floatFromInt(ticks - flies);
        return @min(1, flown * per_tick[gain]);
    }

    // a stop ahead of a runtime divide
    const per_tick = blk: {
        var out: [levels]f32 = undefined;
        for (&out, flight) |*per, ticks| per.* = 1.0 / @as(f32, ticks);
        break :blk out;
    };

    /// how far along its way it is, quick at first
    pub fn way(gain: usize, ticks: u32) f32 {
        return far[gain] * ways.at(share(gain, ticks));
    }

    const ways = Curve(struct {
        fn of(q: f64) f64 {
            return 1 - std.math.pow(f64, 1 - q, 1.8);
        }
    });
};

pub const Ride = struct {
    /// up and on to it, then a load a stage
    pub const up = 18;
    /// the mouth bites into the turf as he comes down on it
    pub const bites = up;
    /// the tick of the mount's strip it stands on its mouth from
    pub const stands_from = 12;
    pub const stage = [levels]u16{ 10, 16, 16 };
    const loop = 12;
    /// sooner let go he still stands there till the first load is in
    pub const least = up + stage[0];

    /// the stage open after `held` ticks at a level, from 1; 0: still on the way
    pub fn stage_at(held: u32, gain: usize) u2 {
        var opens: u32 = up;
        var out: u2 = 0;
        for (stage[0 .. gain + 1]) |ticks| {
            opens += ticks;
            if (held < opens) break;
            out += 1;
        }
        return out;
    }

    const rises = [levels][9]f32{
        .{ 8, 13, 16, 17, 18, 18, 18, 17, 15 },
        .{ 12, 20, 25, 28, 29, 29, 29, 28, 26 },
        .{ 14, 24, 30, 33, 34, 34, 34, 33, 31 },
    };
    const top = [levels]f32{ 15, 26, 31 };
    const sinks = [levels]f32{ 1, 1, 2 };

    fn stands(gain: usize, loads: u2) f32 {
        return top[gain] - sinks[gain] * @as(f32, @floatFromInt(loads));
    }
};

/// let go it goes off by the stage it had: the longer it was held, the longer he is thrown up
pub const Burst = struct {
    const longest = 20;
    const strip_up = 16;
    const hang = 6;
    const fall = 12;
    const land = 12;
    const back = 6;
    const above = [levels][levels]f32{ .{ 18, 18, 18 }, .{ 15, 25, 25 }, .{ 12, 19, 27 } };

    /// the tick the move is entered at: a lower stage skips what it does not climb
    pub fn from(stage: u2) u16 {
        return 4 * (levels - @as(u16, stage));
    }

    /// px it has carried him so far, against his look
    pub fn way(stage: u2, ticks: u32) f32 {
        return -back * thrown(stage, ticks);
    }

    // of the throw up, 0 to 1
    fn thrown(stage: u2, ticks: u32) f32 {
        const per = strip_per_tick[stage] / strip_up;
        return @min(1, @as(f32, @floatFromInt(ticks -| from(stage))) * per);
    }

    const strip_per_tick = blk: {
        var out: [levels + 1]f32 = @splat(1);
        for (out[1..], 1..) |*per, stage|
            per.* = @as(f32, strip_up) / @as(f32, longest - from(@intCast(stage)));
        break :blk out;
    };

    fn height(gain: usize, stage: u2, ticks: u32) f32 {
        const loads = @max(1, stage);
        const base = Ride.stands(gain, loads);
        const top = base + above[gain][loads - 1];
        if (ticks < longest) {
            const left = 1 - thrown(loads, ticks);
            return base + (top - base) * (1 - left * left * left);
        }
        if (ticks < longest + hang) return top - 1;
        const fell = @as(f32, @floatFromInt(ticks - longest - hang)) * (1.0 / @as(f32, fall));
        return if (fell >= 1) 0 else (top - 1) * (1 - fell * fell * fell);
    }
};

/// what a blow takes and how it feels; the gun's shots and blows are its system's
/// (system/weapon/Gun.zig)
pub const harm = struct {
    pub const shove = [levels]u16{ 12, 14, 16 };
    pub const turn = [levels]u16{ 12, 14, 16 };
    pub const stamp = [levels]u16{ 8, 10, 12 };
    /// a shard of seven
    pub const grape = [levels]u16{ 3, 3, 4 };
    pub const chain = [levels]u16{ 12, 14, 16 };
    pub const ball = [levels]u16{ 16, 20, 24 };
    pub const leap_shot = [levels]u16{ 14, 18, 22 };
    pub const leap = [levels]u16{ 20, 26, 32 };
    /// by its stage
    pub const burst = [levels]u16{ 20, 30, 42 };
};

pub const moves = table(0);
pub const raised = .{ table(1), table(2) };

const Move = struct {
    windup: u16 = 0,
    active: u16 = 1,
    recover: u16,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    damage: u16 = 0,
    poise: u8 = 0,
    stamina: u16 = 0,
    step: i32 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = .heavy,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    charges: bool = false,
    niche: combat.Niche = .{ .quits = true },

    // all of it `ticks` long, the blow out from `out[0]` to `out[1]`
    fn lasting(ticks: u16, out: [2]u16, cancel_from: u16) Move {
        return .{
            .windup = out[0],
            .active = out[1] - out[0],
            .recover = ticks - out[1],
            .cancel_from = cancel_from,
        };
    }
};
const Moves = struct {
    light1: Move,
    light2: Move,
    light3: Move,
    light4: Move,
    arm_light1: Move,
    arm_light2: Move,
    heavy: Move,
    arm_heavy1: Move,
    arm_heavy2: Move,
};

fn table(comptime gain: usize) Moves {
    const kick = kicks[gain];
    const ball_from = volley_ticks(gain);
    const kick_down = ball_from + kick.press + kick.up;
    const burst_down = Burst.longest + Burst.hang + Burst.fall;
    var out: Moves = .{
        .light1 = .lasting(26 + settle_ticks, .{ 12, 17 }, 20),
        .light2 = .lasting(Turn.ticks + settle_ticks, .{ Turn.from, Turn.to }, Turn.to),
        .light3 = undefined,
        .light4 = .lasting(ball_from + kick.whole() + settle_ticks, .{ 0, 1 }, kick_down),
        .arm_light1 = .lasting(2, .{ 0, 1 }, 1),
        .arm_light2 = .lasting(ball_from + brace_ticks + settle_ticks, .{ 0, 1 }, ball_from + 12),
        .heavy = undefined,
        .arm_heavy1 = .lasting(2, .{ 0, 1 }, 1),
        .arm_heavy2 = .lasting(burst_down + Burst.land, .{ 0, 1 }, burst_down),
    };
    out.light1.stamina = 5;
    out.light1.chain = .light2;
    out.light1.chain_from = 18;
    out.light2.stamina = 6;
    out.light2.chain = .light3;
    out.light2.chain_from = Turn.to;

    // held on past the laying down it is the dug in shot
    const laid = Stamp.laid(gain) + Stamp.lay;
    out.light3 = .{
        .windup = laid,
        .active = 1,
        .recover = settle_ticks,
        .stamina = 6,
        .chain = .light4,
        .chain_from = laid + 1,
        .cancel_from = laid + 1,
    };
    out.light4.stamina = 4;
    out.light4.chain = .light1;
    out.light4.chain_from = out.light4.recover - settle_ticks;
    out.arm_light2.stamina = 4;
    out.arm_light2.chain = .light1;
    out.arm_light2.chain_from = ball_from + brace_ticks;

    const lands = Leap.flies + Leap.flight[gain];
    out.heavy = .{
        .windup = Leap.swings,
        .active = 1,
        .recover = lands + Leap.skid + Leap.bring - Leap.swings - 1,
        .damage = harm.leap[gain],
        .stamina = 10,
        .chain = .light1,
        .chain_from = lands + Leap.skid,
        .cancel_from = lands,
    };
    out.arm_heavy2.stamina = 10;
    out.arm_heavy2.chain = .light1;
    out.arm_heavy2.chain_from = out.arm_heavy2.cancel_from + Burst.land / 2;
    return out;
}

// the ticks of the loads that go before the ball
fn volley_ticks(gain: usize) u16 {
    return shot_ticks * @as(u16, @intCast(gain));
}

/// the tick a volley of `loads` is entered at: what it does not hold is over already
pub fn volley_from(gain: usize, loads: u2) u16 {
    return shot_ticks * (@as(u16, @intCast(gain)) + 1 - @max(1, loads));
}

/// the load that leaves on this tick of either volley
pub fn shot_at(gain: usize, ticks: u32) ?Load {
    var at: u32 = 0;
    var nth: u2 = @intCast(gain);
    while (at <= volley_ticks(gain)) : (at += shot_ticks) {
        if (ticks == at) return @fromBackingInt(nth);
        nth -|= 1;
    }
    return null;
}

/// the load that slides home on this tick of the stamp
pub fn load_at(gain: usize, ticks: u32) ?Load {
    for (0..gain + 1) |nth| {
        const load: Load = @fromBackingInt(@as(u2, @intCast(nth)));
        if (ticks == Stamp.first + Stamp.apart * nth) return load;
    }
    return null;
}

pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
// shortcut: borrowed sounds, until the gun's own are picked (pirate-sounds-5)
pub const sounds: Sounds = .{ .swing = .swing, .hit = .clank };
pub const hit_sprays = Spray.none;

/// px he is ahead of where the move began, along his look; the leap and the burst have their own
pub fn way(move: combat.Move, gain: usize, ticks: u32) f32 {
    return switch (deeds.get(move)) {
        .shove => between(&shove_way, ticks),
        .stamp => between(&stamp_way, ticks),
        .volley => volley_way(gain, ticks) + kicked(gain, ticks),
        .braced => volley_way(gain, ticks) + slid(gain, ticks),
        .none, .turn, .digs, .leap, .ride, .burst => 0,
    };
}

/// the ticks his heels tear the turf from and to as a shot slides him back; null: they do not
pub fn skids(move: combat.Move, gain: usize) ?[2]u32 {
    const begun = volley_ticks(gain);
    const kick = kicks[gain];
    const down = begun + kick.press + kick.up + kick.down;
    return switch (deeds.get(move)) {
        .volley => if (gain == 0) null else .{ down, down + kick.skid },
        .braced => .{ begun + brace_press, begun + brace_ticks },
        .none, .shove, .turn, .stamp, .digs, .leap, .ride, .burst => null,
    };
}

/// how wide the third level's jaws are thrown open in a move, from which tick, for how many
pub const Bite = struct { wide: f64, from: u32, held: u32 };

/// null: they only breathe
pub fn bites(move: combat.Move, gain: usize, stage: u2) ?Bite {
    const kick = kicks[gain];
    const begun = volley_ticks(gain);
    const thrown = Burst.from(@max(1, stage));
    return switch (deeds.get(move)) {
        .stamp => .{ .wide = 1, .from = Stamp.lands, .held = Stamp.laid(gain) - Stamp.lands },
        .volley => .{ .wide = 1.3, .from = 0, .held = begun + kick.press + kick.up },
        .braced => .{ .wide = 1.3, .from = 0, .held = begun + brace_press },
        .leap => .{ .wide = 1.3, .from = Leap.shot, .held = 10 },
        .ride => .{ .wide = 1.2, .from = 12, .held = Ride.up - 12 },
        .burst => .{ .wide = 1.4, .from = thrown, .held = Burst.longest - thrown },
        .none, .shove, .turn, .digs => null,
    };
}

/// the ticks the barrel tears the air on: the shove's push, over his shoulder and back
pub fn tears(move: combat.Move, gain: usize, ticks: u32) bool {
    const brings = Leap.lands(gain) + Leap.skid;
    return switch (deeds.get(move)) {
        .shove => ticks >= 12 and ticks < 16,
        .leap => (ticks >= Leap.swings and ticks < Leap.swings + 14) or
            (ticks >= brings and ticks < brings + Leap.bring),
        .none, .turn, .stamp, .volley, .digs, .braced, .ride, .burst => false,
    };
}

const Point = struct { ticks: u32, px: f32 };
const shove_way = [_]Point{
    .{ .ticks = 0, .px = 0 },
    .{ .ticks = 12, .px = -3 },
    .{ .ticks = 16, .px = 10 },
    .{ .ticks = 26, .px = 11 },
};
const stamp_way = [_]Point{
    .{ .ticks = 6, .px = 0 },
    .{ .ticks = 16, .px = 3 },
    .{ .ticks = 18, .px = 3 },
    .{ .ticks = 24, .px = 6 },
};
// a grape or a chain pushes him a step back
fn volley_way(gain: usize, ticks: u32) f32 {
    var out: f32 = 0;
    for (0..gain) |nth| {
        const begun = shot_ticks * nth;
        if (ticks < begun) break;
        out += between(&shot_way, ticks - @as(u32, @intCast(begun)));
    }
    return out;
}
const shot_way = [_]Point{
    .{ .ticks = 0, .px = 0 },
    .{ .ticks = 4, .px = -5 },
    .{ .ticks = 12, .px = -6 },
};

fn between(points: []const Point, ticks: u32) f32 {
    if (ticks <= points[0].ticks) return points[0].px;
    for (points[0 .. points.len - 1], points[1..]) |a, b| {
        if (ticks >= b.ticks) continue;
        const share = @as(f32, @floatFromInt(ticks - a.ticks)) /
            @as(f32, @floatFromInt(b.ticks - a.ticks));
        return a.px + (b.px - a.px) * share;
    }
    return points[points.len - 1].px;
}

/// px over the ground, his boots; `loads` those he stands on or let go
pub fn height(move: combat.Move, gain: usize, loads: u2, ticks: u32, along: bool) f32 {
    return switch (deeds.get(move)) {
        .stamp => lifted(&stamp_high[gain], ticks -| 6),
        .volley => if (ticks < volley_ticks(gain))
            0
        else
            lifted(kick_high[gain], ticks - volley_ticks(gain)),
        .leap => leaps(gain, ticks, along),
        .ride => if (ticks < Ride.up)
            lifted(&Ride.rises[gain], ticks)
        else
            Ride.stands(gain, loads),
        .burst => Burst.height(gain, loads, ticks),
        .none, .shove, .turn, .digs, .braced => 0,
    };
}

const stamp_high = [levels][9]f32{
    .{ 5, 8, 9, 10, 10, 10, 10, 7, 0 },
    .{ 6, 9, 11, 12, 12, 12, 12, 8, 0 },
    .{ 7, 11, 13, 14, 14, 14, 13, 10, 0 },
};
const kick_high = [levels][]const f32{
    &.{ 0, 0, 0, 1, 2, 2, 2, 0 },
    &.{ 0, 0, 0, 3, 5, 6, 6, 6, 6, 4, 0 },
    &.{ 0, 0, 0, 5, 8, 10, 12, 12, 12, 12, 10, 7, 0 },
};
const kick_way = [levels][]const f32{
    &.{ -1, -2, -3, -7, -9, -9, -10 },
    &.{ -1, -2, -3, -9, -13, -15, -16, -16, -16, -18, -21 },
    &.{ -1, -2, -3, -12, -18, -21, -23, -24, -24, -24, -25, -28, -32 },
};
const kick_far = [levels]f32{ -13, -29, -45 };
const brace_far = [levels]f32{ -15, -19, -23 };

// a value a frame, the last one kept
fn lifted(frames: []const f32, ticks: u32) f32 {
    return frames[@min(ticks / frame_ticks, frames.len - 1)];
}

fn kicked(gain: usize, ticks: u32) f32 {
    const begun = volley_ticks(gain);
    if (ticks < begun) return 0;
    const since = ticks - begun;
    const kick = kicks[gain];
    const landed = kick.press + kick.up + kick.down;
    const frames = kick_way[gain];
    if (since < landed) return lifted(frames, since);
    return eased(frames[frames.len - 1], kick_far[gain], since - landed, kick.skid);
}

fn slid(gain: usize, ticks: u32) f32 {
    const begun = volley_ticks(gain);
    if (ticks < begun) return 0;
    const since = ticks - begun;
    if (since < brace_press) return -3 * @as(f32, @floatFromInt(since)) * 0.25;
    return eased(-3, brace_far[gain], since - brace_press, brace_ticks - brace_press);
}

// out quickly, then to a rest
fn eased(from: f32, to: f32, ticks: u32, whole: u16) f32 {
    const left = 1 - @min(1, @as(f32, @floatFromInt(ticks)) / @as(f32, @floatFromInt(whole)));
    return to + (from - to) * left * left;
}

fn leaps(gain: usize, ticks: u32, along: bool) f32 {
    const q = Leap.share(gain, ticks);
    if (q <= 0 or q >= 1) return 0;
    const high = if (along) Leap.high_along[gain] else Leap.high[gain];
    return @max(0, high * arcs.at(q));
}
const arcs = Curve(struct {
    fn of(q: f64) f64 {
        return @sin(@min(1, 1.08 * q) * std.math.pi);
    }
});

// a curve over 0 to 1 read between points of it: a power or a sine costs a call
fn Curve(comptime curve: type) type {
    return struct {
        const count = 64;
        const points: [count + 2]f32 = blk: {
            @setEvalBranchQuota(20_000);
            var out: [count + 2]f32 = undefined;
            for (&out, 0..) |*point, i|
                point.* = @floatCast(curve.of(@min(1, @as(f64, i) / count)));
            break :blk out;
        };

        fn at(q: f32) f32 {
            const place = std.math.clamp(q, 0, 1) * count;
            const below: usize = @intFromFloat(place);
            const share = place - @as(f32, @floatFromInt(below));
            return points[below] + (points[below + 1] - points[below]) * share;
        }
    };
}

/// the strip of his body a tick shows and the tick in it; `dir`: the way that body looks
pub const Pose = struct { move: pirate_pack.Move, tick: u32, dir: SheetStrip.Dir };

/// `was`: the way he looked before the leap turned him
pub const Look = struct { dir: SheetStrip.Dir, was: SheetStrip.Dir, stage: u2 };

pub fn pose(move: combat.Move, gain: usize, ticks: u32, look: Look) Pose {
    const dir = look.dir;
    switch (deeds.get(move)) {
        .shove => return then(.shove, 26, ticks, dir),
        .turn => {
            const step = Turn.steps[@min(ticks / frame_ticks, Turn.steps.len - 1)];
            if (ticks >= Turn.ticks) return shows(.settle, ticks - Turn.ticks, dir);
            return .{
                .move = .turn,
                .tick = @as(u32, step.frame) * frame_ticks,
                .dir = round(dir, step.quarter),
            };
        },
        .stamp => {
            const laid = Stamp.laid(gain);
            if (ticks < laid) return .{ .move = .stamp, .tick = ticks, .dir = dir };
            return .{ .move = .lay, .tick = ticks - laid, .dir = dir };
        },
        .digs => return .{ .move = .aim, .tick = ticks & 7, .dir = dir },
        .volley, .braced => {
            const begun = volley_ticks(gain);
            if (ticks < begun) return shows(.fire, over(ticks, shot_ticks), dir);
            if (move == .arm_light2) return then(.brace, brace_ticks, ticks - begun, dir);
            return kicks_back(gain, ticks - begun, dir);
        },
        .leap => return leaping(gain, ticks, look),
        .ride => {
            if (ticks < Ride.up) return .{ .move = .mount, .tick = ticks, .dir = dir };
            return .{ .move = .ride, .tick = over(ticks - Ride.up, Ride.loop), .dir = dir };
        },
        .burst => {
            if (ticks >= Burst.longest) {
                const since = ticks - Burst.longest + Burst.strip_up;
                return .{ .move = .burst, .tick = since, .dir = dir };
            }
            const stage = @max(1, look.stage);
            const since: f32 = @floatFromInt(ticks -| Burst.from(stage));
            const shown: u32 = @intFromFloat(since * Burst.strip_per_tick[stage]);
            return .{ .move = .burst, .tick = shown, .dir = dir };
        },
        .none => return .{ .move = .settle, .tick = ticks, .dir = dir },
    }
}

fn shows(move: pirate_pack.Move, tick: u32, dir: SheetStrip.Dir) Pose {
    return .{ .move = move, .tick = tick, .dir = dir };
}

fn then(move: pirate_pack.Move, whole: u32, ticks: u32, dir: SheetStrip.Dir) Pose {
    if (ticks < whole) return .{ .move = move, .tick = ticks, .dir = dir };
    return .{ .move = .settle, .tick = ticks - whole, .dir = dir };
}

// the rest of `ticks` over whole rounds, no divide: a hold may last for minutes
fn over(ticks: u32, comptime whole: u32) u32 {
    const passed: f64 = @floatFromInt(ticks);
    return @intFromFloat(passed - @floor(passed * (1.0 / @as(f64, whole)) + 1e-9) * whole);
}

// a quarter on from `dir` as the clock goes; looking left all of it is turned over
pub fn round(dir: SheetStrip.Dir, quarters: u2) SheetStrip.Dir {
    const clockwise = [4]SheetStrip.Dir{ .right, .down, .left, .up };
    const from = std.mem.indexOfScalar(SheetStrip.Dir, &clockwise, dir).?;
    const step: usize = if (dir == .left) (4 - @as(usize, quarters)) & 3 else quarters;
    return clockwise[(from + step) & 3];
}

// the strip's own ticks of each part of the kick, laid over the level's
fn kicks_back(gain: usize, ticks: u32, dir: SheetStrip.Dir) Pose {
    const kick = kicks[gain];
    const strip: Kick = kicks[1];
    if (ticks >= kick.whole())
        return .{ .move = .settle, .tick = ticks - kick.whole(), .dir = dir };
    if (ticks < kick.press) return .{ .move = .kick, .tick = ticks, .dir = dir };
    var since = ticks - kick.press;
    if (since < kick.up) {
        // the first level hardly leaves the ground
        if (kick.down == 0) return .{ .move = .low_kick, .tick = since, .dir = dir };
        return shows(.kick, strip.press + laid_over(since, kick.up, strip.up), dir);
    }
    since -= kick.up;
    var begun = strip.press + strip.up;
    if (since < kick.down)
        return shows(.kick, begun + laid_over(since, kick.down, strip.down), dir);
    since -= kick.down;
    begun += strip.down;
    return shows(.kick, begun + laid_over(since, kick.skid, strip.skid), dir);
}

fn laid_over(ticks: u32, whole: u16, strip: u16) u32 {
    const share = @as(f32, @floatFromInt(ticks)) / @as(f32, @floatFromInt(whole));
    return @intFromFloat(share * @as(f32, @floatFromInt(strip)));
}

/// facing along the field, up or down it
pub fn upright(dir: SheetStrip.Dir) bool {
    return dir == .up or dir == .down;
}

fn leaping(gain: usize, ticks: u32, look: Look) Pose {
    const dir = look.dir;
    if (ticks < Leap.swings) return .{ .move = .ready, .tick = ticks, .dir = look.was };
    if (ticks < Leap.shot) {
        const since = ticks - Leap.swings;
        const turned = dir != look.was;
        // from the side he comes round with it before him, then swings it
        if (turned and upright(dir) and since < Leap.turn_ticks) {
            const half: u32 = Leap.turn_ticks / 2;
            const body = if (since < half) look.was else dir;
            const frame: u32 = if (since < half) 3 else 1;
            return .{ .move = .turn, .tick = frame * frame_ticks, .dir = body };
        }
        // the way he came: it lies right already, he only turns on his heel under it
        const on_heel = turned and !upright(dir) and !upright(look.was);
        if (on_heel and since < Leap.turn_ticks) return .{
            .move = .heel,
            .tick = @min(since, Leap.heel_ticks - 1),
            .dir = .down,
        };
        const from: u32 = if (on_heel) Leap.swing_lies + frame_ticks else 0;
        return .{ .move = .swing, .tick = @max(since, from), .dir = dir };
    }
    const lands = Leap.lands(gain);
    if (ticks < lands) {
        const flown = Leap.share(gain, ticks);
        const strip_ticks = 18;
        const tick: u32 = if (ticks < Leap.flies)
            0
        else
            frame_ticks + @as(u32, @intFromFloat(flown * strip_ticks));
        return .{ .move = .leap, .tick = tick, .dir = dir };
    }
    if (ticks < lands + Leap.skid) return .{ .move = .skid, .tick = ticks - lands, .dir = dir };
    return .{ .move = .bring, .tick = ticks - lands - Leap.skid, .dir = dir };
}

test "gun: every blow lands on the tick its strip marks, every volley ends in the ball" {
    const t = std.testing;
    const look: Look = .{ .dir = .right, .was = .right, .stage = 1 };
    try t.expectEqual(shows(.shove, shoves_at, .right), pose(.light1, 0, shoves_at, look));
    for (0..levels) |gain| {
        try t.expectEqual(Stamp.lands, pose(.light3, gain, Stamp.lands, look).tick);
        const kick = pose(.light4, gain, volley_ticks(gain), look);
        try t.expectEqual(shows(.kick, 0, .right), kick);
        var out: usize = 0;
        for (0..200) |tick| {
            const load = shot_at(gain, @intCast(tick)) orelse continue;
            out += 1;
            const shown = pose(.light4, gain, @intCast(tick), look);
            try t.expectEqual(0, shown.tick);
            try t.expectEqual(load == .ball, shown.move == .kick);
        }
        try t.expectEqual(gain + 1, out);
        for (1..gain + 2) |loads| {
            const first = shot_at(gain, volley_from(gain, @intCast(loads))).?;
            try t.expectEqual(loads - 1, @backingInt(first));
        }
        try t.expectEqual(Load.ball, load_at(gain, Stamp.first).?);
        const past: u32 = @intCast(Stamp.first + Stamp.apart * (gain + 1));
        try t.expectEqual(null, load_at(gain, past));
    }
}

test "gun: his way and height never jump, he is down again where a move ends" {
    const t = std.testing;
    const all = [_]combat.Move{ .light1, .light2, .light3, .light4, braced, .heavy, bursts };
    for (all) |move| for (0..levels) |gain| for (1..gain + 2) |loads| {
        const total = @import("../../class.zig").spec_at(.gun, move, @intCast(gain)).total();
        const stage: u2 = @intCast(loads);
        const from = if (move == .arm_heavy2) Burst.from(stage) else 0;
        for (from + 1..total + 1) |tick| {
            const now: u32 = @intCast(tick);
            const gone = way(move, gain, now) - way(move, gain, now - 1);
            try t.expect(@abs(gone) <= 9);
            const rose = height(move, gain, stage, now, false) -
                height(move, gain, stage, now - 1, false);
            try t.expect(@abs(rose) <= 14);
        }
        try t.expectEqual(0, height(move, gain, stage, total, false));
        try t.expectEqual(0, Burst.way(stage, Burst.from(stage)));
        try t.expectApproxEqAbs(-6, Burst.way(stage, Burst.longest), 0.01);
        if (move == .heavy) try t.expectEqual(Leap.far[gain], Leap.way(gain, total));
    };
}

test "gun: held on he stands a stage higher in loads, let go he starts from where he stood" {
    const t = std.testing;
    for (0..levels) |gain| {
        try t.expectEqual(0, Ride.stage_at(Ride.least - 1, gain));
        try t.expectEqual(1, Ride.stage_at(Ride.least, gain));
        try t.expectEqual(gain + 1, Ride.stage_at(400, gain));
        for (1..gain + 2) |loads| {
            const stage: u2 = @intCast(loads);
            const stood = height(mounts, gain, stage, 200, false);
            const goes = height(bursts, gain, stage, Burst.from(stage), false);
            try t.expectApproxEqAbs(stood, goes, 0.01);
        }
    }
}

test "gun: a pose is always a frame its strip has, the turn goes through all four sides" {
    const t = std.testing;
    var seen: std.EnumSet(SheetStrip.Dir) = .empty;
    for (std.enums.values(SheetStrip.Dir)) |dir| for (std.enums.values(SheetStrip.Dir)) |was| {
        const look: Look = .{ .dir = dir, .was = was, .stage = 3 };
        const lights = [_]combat.Move{ .light1, .light2, .light3, .light4, digs, braced };
        for (lights ++ [_]combat.Move{ .heavy, mounts, bursts }) |move| {
            for (0..levels) |gain| for (0..160) |tick| {
                const shown = pose(move, gain, @intCast(tick), look);
                const facing: pirate_pack.Facing = switch (shown.dir) {
                    .down => .down,
                    .up => .up,
                    .left, .right => .right,
                };
                const level: u2 = @intCast(gain + 1);
                const strip = pirate_pack.table.strip(.bicorn, level, shown.move, facing);
                try t.expect(strip.count > 0);
                if (move == .light2) seen.insert(shown.dir);
            };
        }
    };
    try t.expectEqual(4, seen.count());
    // looking left all of it is turned over: the first quarter still comes towards us
    try t.expectEqual(SheetStrip.Dir.down, round(.left, 1));
    try t.expectEqual(SheetStrip.Dir.left, round(.down, 1));
}
