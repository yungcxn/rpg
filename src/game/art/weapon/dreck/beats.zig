//! Dreck's moves as beats: two stabs, the wipe over the foe's body, the plunge from over his brow

// as the picked clips play them (agent/workfiles/art/picks/weapon-dreck-*), their wind ups and
// ends shorter; the haul after a stab that found something is dreck/haul.zig
const std = @import("std");
const BladeBeat = @import("../BladeBeat.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const hands = @import("../hands.zig");

pub const Id = enum {
    // from the hip, over the shoulder, flat over the foe
    low,
    over,
    wipe,
    // the key held: the same without a pause
    low_on,
    over_on,
    wipe_on,
    heavy,
    plunge,
    rise,
    run,
    shove,
    clinch,
    hamstring,
    parry,
};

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

    fn faces(view: View) SheetStrip.Dir {
        return switch (view) {
            .side => .right,
            .down => .down,
            .up => .up,
        };
    }
};

/// how he carries it, lowered before him
pub const carried = 46;

/// `met`: the wipe has a foe under it; else he wipes it on his own sleeve
pub fn of(id: Id, view: View, met: bool) BladeBeat.Move {
    if (!met and wipes(id)) return sleeved.get(if (id == .wipe) .calm else .quick);
    return moves.getPtrConst(id).get(view);
}

pub fn wipes(id: Id) bool {
    return id == .wipe or id == .wipe_on;
}

const Moves = std.enums.EnumArray(View, BladeBeat.Move);
const moves: std.enums.EnumArray(Id, Moves) = blk: {
    @setEvalBranchQuota(20_000);
    var out: std.enums.EnumArray(Id, Moves) = undefined;
    for (std.enums.values(Id)) |id| for (std.enums.values(View)) |view| {
        out.getPtr(id).set(view, .{ .from = comes_from(id), .beats = &made(id, view) });
    };
    break :blk out;
};
const Pace = enum { calm, quick };
const sleeved: std.enums.EnumArray(Pace, BladeBeat.Move) = .init(.{
    .calm = .{ .from = comes_from(.wipe), .beats = &on_his_sleeve(.calm) },
    .quick = .{ .from = comes_from(.wipe_on), .beats = &on_his_sleeve(.quick) },
});

// where the move before it leaves the knife
fn comes_from(comptime id: Id) f64 {
    return switch (id) {
        .over, .over_on => low_stab.to + settles,
        .wipe, .wipe_on => over_stab.to + settles,
        .low_on => wiped_to,
        .plunge => loaded,
        .low, .heavy, .rise, .run, .shove, .clinch, .hamstring, .parry => carried,
    };
}

fn made(comptime id: Id, comptime view: View) [count(id)]BladeBeat {
    return switch (id) {
        .low => stabs(low_stab),
        .low_on => stabs(quickly(low_stab)),
        .over => stabs(over_stab),
        .over_on => stabs(quickly(over_stab)),
        .heavy => stabs(heavy_stab),
        .rise => stabs(rise_stab),
        .run => stabs(run_stab),
        .shove => stabs(shove_stab),
        .clinch => stabs(clinch_stab),
        .hamstring => stabs(hamstring_cut),
        .wipe => over_him(view, .calm),
        .wipe_on => over_him(view, .quick),
        .plunge => plunges(view),
        .parry => parries(),
    };
}

fn count(id: Id) usize {
    return switch (id) {
        .wipe, .wipe_on => 6,
        .parry => 2,
        .low, .over, .low_on, .over_on, .heavy, .plunge, .rise, .run, .shove => 5,
        .clinch, .hamstring => 5,
    };
}

const film = BladeBeat.film_ticks;
// degrees the point sinks as he draws it back
const settles = 14;

// one stab: its body, the degrees it is drawn back to and goes in at, its times in film frames
const Stab = struct {
    arc: SheetStrip.Arc,
    from: f64,
    to: f64,
    winds: u8 = 2,
    strikes: u8 = 2,
    holds: u8 = 2,
    backs: u8 = 3,
    // px he goes ahead with it
    ahead: f64 = 7,
};

const low_stab: Stab = .{ .arc = .shiv_low, .from = 40, .to = -2 };
const over_stab: Stab = .{ .arc = .hook, .from = -112, .to = 38, .winds = 3 };
const heavy_stab: Stab = .{ .arc = .stab, .from = 30, .to = 4, .winds = 4, .holds = 1, .backs = 8 };
const rise_stab: Stab = .{ .arc = .shiv_rise, .from = 70, .to = -18, .ahead = 0 };
const run_stab: Stab = .{ .arc = .shiv_run, .from = 24, .to = 0, .holds = 3, .ahead = 0 };
const shove_stab: Stab = .{ .arc = .shove_stab, .from = 30, .to = -6, .holds = 8, .backs = 5 };
const clinch_stab: Stab = .{
    .arc = .clinch,
    .from = 34,
    .to = 6,
    .winds = 3,
    .holds = 4,
    .backs = 5,
    .ahead = 10,
};
const hamstring_cut: Stab = .{ .arc = .hamstring, .from = -20, .to = 74, .ahead = -6 };

fn quickly(comptime stab: Stab) Stab {
    var out = stab;
    out.holds = 1;
    out.backs = 2;
    return out;
}

fn stabs(comptime stab: Stab) [5]BladeBeat {
    const near = stab.from + (stab.to - stab.from) * 0.8;
    const drawn_back: f64 = if (stab.ahead > 0) -2 else 0;
    return .{
        .{
            .arc = stab.arc,
            .frame = 0,
            .ticks = film * stab.winds,
            .degrees = stab.from,
            .how = .both,
            .ahead = drawn_back,
        },
        .{
            .arc = stab.arc,
            .frame = 1,
            .ticks = film,
            .degrees = near,
            .ahead = stab.ahead / 2,
            .out = true,
        },
        .{
            .arc = stab.arc,
            .frame = 1,
            .ticks = film * (stab.strikes - 1),
            .degrees = stab.to,
            .ahead = stab.ahead / 2,
            .out = true,
        },
        .{ .arc = stab.arc, .frame = 1, .ticks = film * stab.holds, .degrees = stab.to },
        .{
            .arc = stab.arc,
            .frame = 3,
            .ticks = film * stab.backs,
            .degrees = stab.to + settles,
            .ahead = drawn_back * 1.5,
        },
    };
}

/// the knife's flat goes from his near foot to his far shoulder: the angle and the hand at a share
const Pass = struct { degrees: f64, at: [2]f64 };
const passes = std.enums.EnumArray(View, [2]Pass).init(.{
    .side = .{
        .{ .degrees = 52, .at = .{ 11, -10 } },
        .{ .degrees = -34, .at = .{ 11, -11 } },
    },
    // sideways across him, over his back or his face
    .down = .{ .{ .degrees = 30, .at = .{ -5, -2 } }, .{ .degrees = -30, .at = .{ 5, -2 } } },
    .up = .{ .{ .degrees = -30, .at = .{ -5, -18 } }, .{ .degrees = 30, .at = .{ 5, -18 } } },
});
const wiped_to = -58;

// slow while it is on him, quick off his edge
fn over_him(comptime view: View, comptime pace: Pace) [6]BladeBeat {
    const pass = passes.get(view);
    const share = 0.58;
    const calm = pace == .calm;
    const middle: Pass = .{
        .degrees = std.math.lerp(pass[0].degrees, pass[1].degrees, share),
        .at = .{
            std.math.lerp(pass[0].at[0], pass[1].at[0], share),
            std.math.lerp(pass[0].at[1], pass[1].at[1], share),
        },
    };
    const off: f64 = if (view == .side) wiped_to else pass[1].degrees * 1.4;
    const goes: f64 = if (view == .side) 6 else 0;
    return .{
        .{
            .arc = .drag,
            .frame = 0,
            .ticks = film * @as(u16, if (calm) 3 else 2),
            .degrees = pass[0].degrees,
            .how = .both,
            .hand = moved(view, 0, pass[0].at),
            .ahead = 2,
        },
        .{
            .arc = .drag,
            .frame = 1,
            .ticks = film * @as(u16, if (calm) 4 else 3),
            .degrees = middle.degrees,
            .how = .line,
            .hand = moved(view, 1, middle.at),
            .ahead = goes * share,
            .out = true,
        },
        .{
            .arc = .drag,
            .frame = 2,
            .ticks = film * 2,
            .degrees = pass[1].degrees,
            .how = .line,
            .hand = moved(view, 2, pass[1].at),
            .ahead = goes * (1 - share),
            .out = true,
        },
        .{ .arc = .drag, .frame = 2, .ticks = film, .degrees = off },
        .{ .arc = .drag, .frame = 2, .ticks = film * @as(u16, if (calm) 3 else 1), .degrees = off },
        .{
            .arc = .swing,
            .frame = 3,
            .ticks = film * @as(u16, if (calm) 4 else 2),
            .degrees = 12,
            .how = .both,
        },
    };
}

// missed: the same time long, the knife is drawn down his own sleeve
fn on_his_sleeve(comptime pace: Pace) [4]BladeBeat {
    const whole = over_him(.side, pace);
    var after: u16 = 0;
    for (whole[3..]) |beat| after += beat.ticks;
    return .{
        whole[0],
        .{
            .arc = .swing,
            .frame = 2,
            .ticks = whole[1].ticks,
            .degrees = 120,
            .hand = .{ 2, -3 },
            .out = true,
        },
        .{
            .arc = .swing,
            .frame = 3,
            .ticks = whole[2].ticks,
            .degrees = 100,
            .hand = .{ 2, -4 },
            .out = true,
        },
        .{
            .arc = .swing,
            .frame = 3,
            .ticks = after,
            .degrees = 60,
            .hand = .{ 2, -4 },
            .how = .line,
        },
    };
}

// a hand at `at` from between his feet, as px off the body's own
fn moved(comptime view: View, comptime frame: u8, at: [2]f64) [2]f64 {
    const own = hands.at(.drag, view.faces(), frame).?;
    return .{ at[0] - @as(f64, own[0]), at[1] - @as(f64, own[1]) };
}

/// over his brow in both hands, point down and forward
pub const loaded = 42;
pub const loaded_hand = [2]f64{ 6, -24 };

// off the ground and down into the shoulder; up and down the point goes straight ahead of him, else
// the knife lies across his face
fn plunges(comptime view: View) [5]BladeBeat {
    const side = view == .side;
    const goes_in: [3]f64 = if (side) .{ 58, 46, 42 } else .{ 14, 8, 6 };
    return .{
        .{
            .arc = .chop,
            .frame = 0,
            .ticks = film * 3,
            .degrees = 20,
            .hand = if (side) .{ 10, -12 } else .{ 0, -8 },
            .ahead = 6,
            .lift = 9,
        },
        .{
            .arc = .plunge,
            .frame = 1,
            .ticks = film,
            .degrees = goes_in[0],
            .how = .into,
            .hand = if (side) .{ 2, -9 } else .{ 0, -1 },
            .ahead = 5,
            .lift = 5,
            .out = true,
        },
        .{
            .arc = .plunge,
            .frame = 1,
            .ticks = film,
            .degrees = goes_in[1],
            .ahead = 2,
            .out = true,
        },
        .{ .arc = .plunge, .frame = 2, .ticks = film * 4, .degrees = goes_in[2] },
        .{ .arc = .plunge, .frame = 3, .ticks = film * 7, .degrees = carried, .how = .both },
    };
}

fn parries() [2]BladeBeat {
    return .{
        .{ .arc = .swing, .frame = 0, .ticks = 13, .degrees = -72, .hand = .{ 5, 0 } },
        .{ .arc = .swing, .frame = 3, .ticks = 18, .degrees = carried, .how = .both },
    };
}

test "every move strikes once, a missed wipe takes as long as one over a foe" {
    const t = std.testing;
    for (std.enums.values(Id)) |id| for (std.enums.values(View)) |view| {
        errdefer std.debug.print("{t} {t}\n", .{ id, view });
        const move = of(id, view, true);
        try t.expectEqual(0, move.at(1000).lift);
        try t.expectEqual(move.ticks(), of(id, .side, true).ticks());
        if (id == .parry) continue;
        const strikes = move.strikes();
        try t.expect(strikes.from >= 4 and strikes.ticks >= 4);
        const missed = of(id, view, false);
        try t.expectEqual(move.ticks(), missed.ticks());
        try t.expectEqual(strikes, missed.strikes());
    };
}
