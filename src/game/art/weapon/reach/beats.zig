//! Shepherd's Reach's moves as beats: three thrusts, the crook's fall, four rounds and the blow

// as the picked clips play them (agent/workfiles/art/picks/weapon-reach-*), their wind ups and
// ends shorter; the degrees are the screen's as he faces right, down or up
const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const BladeBeat = @import("../BladeBeat.zig");
const hands = @import("../hands.zig");

pub const Id = enum { low, rising, long, run_out, heavy, spring };

pub const View = enum {
    side,
    down,
    up,

    pub fn of(dir: SheetStrip.Dir) View {
        return switch (dir) {
            .right, .left => .side,
            .down => .down,
            .up => .up,
        };
    }

    pub fn faces(view: View) SheetStrip.Dir {
        return switch (view) {
            .side => .right,
            .down => .down,
            .up => .up,
        };
    }

    pub fn base(view: View) f64 {
        return switch (view) {
            .side => 0,
            .down => 90,
            .up => -90,
        };
    }
};

pub fn of(id: Id, view: View) BladeBeat.Move {
    return moves.getPtrConst(id).get(view);
}

/// px the pole is drawn back through the fist before a thrust
pub fn drawn_back(one: *const BladeBeat) f64 {
    return if (one.frame == 0 and one.arc != .cleave) 6 else 0;
}

const Moves = std.enums.EnumArray(View, BladeBeat.Move);
const moves: std.enums.EnumArray(Id, Moves) = blk: {
    @setEvalBranchQuota(40_000);
    var out: std.enums.EnumArray(Id, Moves) = undefined;
    for (std.enums.values(Id)) |id| for (std.enums.values(View)) |view| {
        const beats = made(id, view);
        out.getPtr(id).set(view, .{ .from = comes_from(id, view), .beats = &beats });
    };
    break :blk out;
};

fn comes_from(id: Id, view: View) f64 {
    return switch (id) {
        .low, .rising, .long, .run_out => tilted(view, 0),
        .heavy, .spring => if (view == .up) 60 else -90,
    };
}

// a thrust's angle: from the front and the back hardly seen
fn tilted(view: View, degrees: f64) f64 {
    return view.base() + if (view == .side) degrees else degrees * 0.25;
}

const Thrust = struct {
    arc: SheetStrip.Arc,
    degrees: f64,
    back: [2]f64,
    out: [2]f64,
    draws: u8,
    strikes: u8,
    stands: u8,
    eases: u8,
};

fn thrust(view: View, how: Thrust) [5]BladeBeat {
    const arc = how.arc;
    return .{
        beat(view, arc, 0, how.draws, tilted(view, how.degrees * 0.55), how.back),
        striking(beat(view, arc, 1, 2, tilted(view, how.degrees), how.out)),
        striking(beat(view, arc, 2, how.strikes, tilted(view, how.degrees), how.out)),
        beat(view, arc, 2, how.stands, tilted(view, how.degrees), how.out),
        beat(view, arc, 3, how.eases, tilted(view, how.degrees * 0.4), .{ 8, -9 }),
    };
}

fn beat(
    view: View,
    arc: SheetStrip.Arc,
    frame: u8,
    ticks: u8,
    degrees: f64,
    side_hand: [2]f64,
) BladeBeat {
    var out: BladeBeat = .{ .arc = arc, .frame = frame, .ticks = ticks, .degrees = degrees };
    // from the side the fist is where the clip has it, else his body's own
    if (view == .side) {
        const own = hands.at(arc, .right, frame).?;
        for (&out.hand, side_hand, own) |*off, want, has| {
            off.* = want - @as(f64, @floatFromInt(has));
        }
    }
    return out;
}

fn striking(one: BladeBeat) BladeBeat {
    var out = one;
    out.out = true;
    return out;
}

fn made(comptime id: Id, comptime view: View) [5 + @as(usize, @intFromBool(falls(id)))]BladeBeat {
    return switch (id) {
        .low => thrust(view, .{
            .arc = .long_lunge,
            .degrees = 9,
            .back = .{ -2, -7 },
            .out = .{ 10, -8 },
            .draws = 6,
            .strikes = 3,
            .stands = 5,
            .eases = 8,
        }),
        .rising => thrust(view, .{
            .arc = .reach_jab,
            .degrees = -17,
            .back = .{ 0, -5 },
            .out = .{ 10, -7 },
            .draws = 6,
            .strikes = 3,
            .stands = 5,
            .eases = 8,
        }),
        .long => thrust(view, .{
            .arc = .reach_thrust,
            .degrees = 0,
            .back = .{ -4, -7 },
            .out = .{ 12, -8 },
            .draws = 9,
            .strikes = 4,
            .stands = 8,
            .eases = 10,
        }),
        // out of the run: it lies level already
        .run_out => thrust(view, .{
            .arc = .reach_thrust,
            .degrees = 0,
            .back = .{ -4, -7 },
            .out = .{ 12, -8 },
            .draws = 7,
            .strikes = 4,
            .stands = 8,
            .eases = 10,
        }),
        .heavy => crook(view, 8, 6),
        .spring => crook(view, 7, 5),
    };
}

fn falls(id: Id) bool {
    return id == .heavy or id == .spring;
}

// high behind him, it hangs, falls its whole length
fn crook(view: View, rises: u8, hangs: u8) [6]BladeBeat {
    const turns: [5]f64 = switch (view) {
        .side => .{ -142, -154, 20, 22, -34 },
        .down => .{ -78, -84, 90, 91, 60 },
        .up => .{ 100, 108, -90, -91, -70 },
    };
    var up = beat(view, .cleave, 0, rises, turns[0], .{ -4, -12 });
    up.how = .both;
    var hang = beat(view, .cleave, 0, hangs, turns[1], .{ -4, -13 });
    hang.lift = 4;
    return .{
        up,
        hang,
        striking(beat(view, .reach_hook, 1, 2, turns[2], .{ 8, -6 })),
        striking(beat(view, .reach_hook, 2, 4, turns[3], .{ 8, -5 })),
        beat(view, .reach_hook, 3, 14, turns[4], .{ 7, -9 }),
        beat(view, .reach_hook, 4, 10, turns[3], .{ 8, -9 }),
    };
}

/// the held heavy: from behind him four rounds, each higher and quicker, a breath, the blow
pub const Rounds = struct {
    pub const windup = 8;
    const each = [4]u32{ 22, 18, 16, 14 };
    pub const count = each.len;
    const hangs = 6;
    const falls_in = 4;
    const spins = blk: {
        var sum: u32 = 0;
        for (each) |one| sum += one;
        break :blk sum;
    };
    /// the tick, from the first round on, its last blow starts at
    pub const blow_at = spins + hangs;
    pub const active = blow_at + falls_in;
    pub const recover = 30;
    /// how flat the round lies as he is seen: up and down it has to get somewhere
    pub fn flat(view: View) f64 {
        return if (view == .side) 0.55 else 0.8;
    }
    const rises = 15;

    pub const Now = struct {
        /// of its turn on the ground, 0 the way he faces
        degrees: f64,
        /// px its end stands over the ground's round
        up: f64,
        /// the round, `count`: the hang and the blow
        round: u8,
        /// it goes round, not hangs or stands
        strikes: bool,
        /// degrees it went in the last tick
        fast: f64,
    };

    /// `ticks` from the first round on
    pub fn at(ticks: u32) Now {
        var left = ticks;
        for (each, 0..) |takes, i| {
            if (left >= takes) {
                left -= takes;
                continue;
            }
            const share = ratio(left + 1, takes);
            const gone = (@as(f64, @floatFromInt(i)) + share) / count;
            return .{
                .degrees = 180 + 360 * share,
                .up = rises * gone,
                .round = @intCast(i),
                .strikes = true,
                .fast = 360 / @as(f64, @floatFromInt(takes)),
            };
        }
        if (left < hangs) return .{
            .degrees = 180 - 8 * ratio(left + 1, hangs),
            .up = rises + 3,
            .round = count,
            .strikes = false,
            .fast = 0,
        };
        left -= hangs;
        const share = @min(1, ratio(left + 1, falls_in));
        return .{
            .degrees = 172 + 188 * share,
            .up = (rises + 3) * (1 - share),
            .round = count,
            .strikes = left < falls_in,
            .fast = if (left < falls_in) 188.0 / @as(f64, falls_in) else 0,
        };
    }

    /// the first tick of a round or of the blow: whom it struck it strikes again
    pub fn starts(ticks: u32) bool {
        var from: u32 = 0;
        for (each) |takes| {
            if (ticks == from) return true;
            from += takes;
        }
        return ticks == blow_at;
    }

    fn ratio(part: u32, whole: u32) f64 {
        return @as(f64, @floatFromInt(part)) / @as(f64, @floatFromInt(whole));
    }
};

test "reach: four rounds from behind him, each quicker, a breath, then the blow before him" {
    const t = std.testing;
    try t.expectEqual(540, Rounds.at(21).degrees);
    try t.expect(Rounds.at(0).fast < Rounds.at(60).fast);
    try t.expect(!Rounds.at(Rounds.blow_at - 1).strikes and Rounds.at(Rounds.blow_at).strikes);
    try t.expectEqual(360, Rounds.at(Rounds.active - 1).degrees);
    try t.expectEqual(Rounds.count, Rounds.at(Rounds.blow_at).round);
    var starts: u8 = 0;
    for (0..Rounds.active) |tick| starts += @intFromBool(Rounds.starts(@intCast(tick)));
    try t.expectEqual(Rounds.count + 1, starts);
}

test "reach: a light thrust is out 8 ticks after the press, from every side" {
    for (std.enums.values(View)) |view| {
        try std.testing.expect(of(.low, view).strikes().from <= 8);
        try std.testing.expect(of(.rising, view).strikes().from <= 8);
    }
}
