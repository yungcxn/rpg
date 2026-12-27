//! the Moon Sword's moves as beats: drawn to him, sent out, the wave; the cleave that starts it

// as the picked clips play them (agent/workfiles/art/picks/weapon-moon-*), their wind ups and
// ends shorter; its degrees are the screen's: from the side, looking down, looking up
const std = @import("std");
const trig = @import("engine:trig.zig");
const BladeBeat = @import("../BladeBeat.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const moon_smear = @import("smear.zig");
const Tide = @import("Tide.zig");

pub const Id = enum {
    ebb,
    flood,
    breaker,
    // let go after a held light
    held_breaker,
    cleave,
    // out of the cleave, flat from behind him
    sweep,
    charged,
    // up again at once from the third light that landed
    tops,
    rise,
    run,
    lunge,
    riposte,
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
};

/// how he carries it over his shoulder
pub const carried = std.enums.EnumArray(View, f64).init(.{
    .side = -128,
    .down = -118,
    .up = -62,
});

pub fn of(id: Id, view: View) BladeBeat.Move {
    return moves.getPtrConst(id).get(view);
}

const Moves = std.enums.EnumArray(View, BladeBeat.Move);
const moves: std.enums.EnumArray(Id, Moves) = blk: {
    @setEvalBranchQuota(20_000);
    var out: std.enums.EnumArray(Id, Moves) = undefined;
    for (std.enums.values(Id)) |id| for (std.enums.values(View)) |view| {
        out.getPtr(id).set(view, made(id, view));
    };
    break :blk out;
};

fn made(comptime id: Id, comptime view: View) BladeBeat.Move {
    const beats = switch (id) {
        .parry => parries(view),
        .lunge => thrusts(view),
        .cleave, .charged, .tops, .run, .riposte => cleaves(id, view),
        .ebb, .flood, .breaker, .held_breaker, .sweep, .rise => swung(id, view),
    };
    const first = beats[0].degrees.?;
    const before = comes_from(id, view);
    return .{
        // the short way round to where it begins
        .from = before + 360 * @round((first - before) / 360),
        .beats = &beats,
    };
}

// where the move before it leaves the stone
fn comes_from(comptime id: Id, comptime view: View) f64 {
    const last: Id = switch (id) {
        .flood => .ebb,
        .breaker, .held_breaker => .flood,
        .sweep => .cleave,
        .tops => .breaker,
        .ebb, .cleave, .charged, .rise, .run, .lunge, .riposte, .parry => {
            return carried.get(view);
        },
    };
    return way(last, view).ends();
}

// one stroke: its body, its way from the side in screen degrees, its times in film frames
const Swing = struct {
    arc: SheetStrip.Arc,
    from: f64,
    to: f64,
    plane: enum { flat, tall },
    winds: u8,
    strikes: u8,
    holds: u8,
    recovers: u8,
    ahead: f64 = 0,
    // px he shifts back as he winds up, ahead when it is less than none
    creeps: f64 = -3,
    // the side: where it comes to rest, null: a little back of its end
    rests: ?f64 = null,
    hand: [2]f64 = .{ 0, 0 },
    // film frames it hangs over him, px he rises with it
    hangs: u8 = 0,
    lift: f64 = 0,
    // the smear: px to its rim and its belly's width by level, how flat, its end
    reach: [3]f64,
    wide: [3]f64,
    flat: f64 = 1,
    fades: f64 = 2,
};

const lights_reach = [3]f64{ 21, 30, 40 };
const lights_wide = [3]f64{ 6, 9, 13 };
const cleave_reach = [3]f64{ 24, 33, 42 };
const cleave_wide = [3]f64{ 8, 12, 17 };

const cleave: Swing = .{
    .arc = .cleave,
    .from = -170,
    .to = 62,
    .plane = .tall,
    .winds = 4,
    .hangs = 4,
    .lift = 11,
    .strikes = 2,
    .holds = 5,
    .recovers = 9,
    .ahead = 4,
    .reach = cleave_reach,
    .wide = cleave_wide,
    .fades = 5,
};

const swings: std.enums.EnumArray(Id, ?Swing) = .init(.{
    .ebb = .{
        .arc = .reap,
        .from = -24,
        .to = 168,
        .plane = .flat,
        .winds = 4,
        .strikes = 3,
        .holds = 3,
        .recovers = 8,
        .ahead = -2,
        .creeps = 4,
        .rests = 150,
        .reach = lights_reach,
        .wide = lights_wide,
        .flat = 0.5,
    },
    .flood = .{
        .arc = .back,
        .from = 172,
        .to = -40,
        .plane = .flat,
        .winds = 4,
        .strikes = 2,
        .holds = 3,
        .recovers = 7,
        .ahead = 5,
        .reach = lights_reach,
        .wide = lights_wide,
        .flat = 0.55,
    },
    .breaker = wave(5),
    .held_breaker = wave(2),
    .cleave = cleave,
    .sweep = .{
        .arc = .broad_sweep,
        .from = 172,
        .to = -40,
        .plane = .flat,
        .winds = 7,
        .strikes = 2,
        .holds = 5,
        .recovers = 9,
        .ahead = 6,
        .reach = cleave_reach,
        .wide = .{ 7, 11, 15 },
        .flat = 0.6,
        .fades = 3,
    },
    .charged = blk: {
        var out = cleave;
        out.lift = 14;
        out.recovers = 11;
        break :blk out;
    },
    .tops = blk: {
        var out = cleave;
        out.winds = 3;
        out.hangs = 2;
        break :blk out;
    },
    .rise = .{
        .arc = .back,
        .from = 172,
        .to = -40,
        .plane = .flat,
        .winds = 3,
        .strikes = 2,
        .holds = 2,
        .recovers = 7,
        .creeps = 0,
        .reach = lights_reach,
        .wide = lights_wide,
        .flat = 0.55,
    },
    .run = blk: {
        var out = cleave;
        out.arc = .chop;
        out.winds = 3;
        out.hangs = 0;
        out.lift = 0;
        out.ahead = 0;
        out.creeps = 0;
        out.recovers = 7;
        break :blk out;
    },
    .riposte = blk: {
        var out = cleave;
        out.winds = 3;
        out.hangs = 1;
        break :blk out;
    },
    .lunge = null,
    .parry = null,
});

fn wave(winds: u8) Swing {
    return .{
        .arc = .back_cut,
        .from = 150,
        .to = -30,
        .plane = .flat,
        .winds = winds,
        .strikes = 3,
        .holds = 6,
        .recovers = 7,
        .ahead = 5,
        .hand = .{ 8, 2 },
        .reach = .{ 21, 28, 34 },
        .wide = .{ 5, 7, 9 },
        .flat = 0.6,
        .fades = 1,
    };
}

// the stroke as the eye sees it from there: flat, round his feet; tall, over his head
const Way = struct {
    from: f64,
    to: f64,
    view: View,
    rests: ?f64,
    tall: bool,

    fn turn(own: Way) f64 {
        return if (own.to > own.from) 1 else -1;
    }

    fn ends(own: Way) f64 {
        if (own.tall) return own.to + 12 * own.turn();
        return own.rests orelse own.to - 22 * own.turn();
    }
};

fn way(id: Id, view: View) Way {
    const own = swings.get(id).?;
    const onward = own.to > own.from;
    const tall = own.plane == .tall;
    const flat: [2]f64 = if (view == .down) .{ -25, 205 } else .{ 155, 385 };
    const from: f64, const to: f64 = switch (view) {
        .side => .{ own.from, own.to },
        .down, .up => ends: {
            if (tall) break :ends if (view == .down) .{ -136, -264 } else .{ 70, -92 };
            break :ends if (onward) .{ flat[1], flat[0] } else flat;
        },
    };
    return .{
        .from = from,
        .to = to,
        .view = view,
        .rests = if (view == .side) own.rests else null,
        .tall = tall,
    };
}

/// its smear at a level, null: it draws none
pub fn stroke(id: Id, level: u2, view: View) ?moon_smear.Stroke {
    const own = swings.get(id) orelse return null;
    const seen = way(id, view);
    const upright = seen.tall and view != .side;
    const flat: f64 = switch (view) {
        .side => own.flat,
        .down => if (seen.tall) 0.92 else 0.56,
        .up => if (seen.tall) 0.95 else 0.56,
    };
    return .{
        .from = seen.from,
        .to = seen.to,
        .reach = own.reach[level],
        .wide = own.wide[level],
        .flat = flat,
        .narrow = if (upright) 0.5 else 1,
        .grows = @floatFromInt(own.strikes),
        .ends = own.fades,
    };
}

/// the ticks into its strike the tide starts at: the stone is there then
pub fn starts(id: Id) u16 {
    return BladeBeat.film_ticks * @as(u16, switch (id) {
        .ebb, .breaker, .held_breaker => 2,
        .flood, .cleave, .sweep, .charged, .tops, .rise, .run, .lunge, .riposte, .parry => 1,
    });
}

/// what runs over the ground by it, null: nothing does
pub fn tide(id: Id) ?Tide.Kind {
    return switch (id) {
        .ebb => .ebb,
        .flood => .flood,
        .breaker, .sweep => .breaker,
        .held_breaker => .held_breaker,
        .cleave, .tops => .heavy,
        .charged => .charged,
        .rise, .run, .riposte => .ripple,
        .lunge => .channel,
        .parry => null,
    };
}

/// level 3: the wave of the third light comes home and brings them along
pub fn comes_home(id: Id, level: u2) bool {
    return level == 2 and (id == .breaker or id == .held_breaker);
}

const film = BladeBeat.film_ticks;

fn swung(comptime id: Id, comptime view: View) [5]BladeBeat {
    const own = swings.get(id).?;
    const seen = way(id, view);
    const w = seen.turn();
    const turned = own.to < own.from;
    return .{
        .{
            .arc = own.arc,
            .frame = 0,
            .ticks = film * (own.winds - 1),
            .degrees = seen.from + 14 * w,
            .how = .both,
            .ahead = own.creeps * 0.6,
            .turned = turned,
        },
        .{
            .arc = own.arc,
            .frame = 0,
            .ticks = film,
            .degrees = seen.from,
            .ahead = own.creeps * 0.4,
            .turned = turned,
        },
        .{
            .arc = own.arc,
            .frame = 1,
            .ticks = film * own.strikes,
            .degrees = seen.to,
            .how = .line,
            .ahead = own.ahead,
            .hand = own.hand,
            .turned = turned,
            .out = true,
        },
        .{
            .arc = own.arc,
            .frame = 2,
            .ticks = film * own.holds,
            .degrees = seen.to + 6 * w,
            .ahead = if (own.creeps == 0) 0 else 1,
            .hand = own.hand,
            .turned = turned,
        },
        .{
            .arc = own.arc,
            .frame = 3,
            .ticks = film * own.recovers,
            .degrees = seen.ends(),
            .how = .both,
            .ahead = -own.creeps * 0.5,
            .turned = turned,
        },
    };
}

// he rises with it, it hangs, it falls: slow to fast
fn cleaves(comptime id: Id, comptime view: View) [6]BladeBeat {
    const own = swings.get(id).?;
    const seen = way(id, view);
    const w = seen.turn();
    return .{
        .{
            .arc = own.arc,
            .frame = 0,
            .ticks = film * own.winds,
            .degrees = seen.from + 38 * w,
            .how = .both,
            .ahead = if (own.creeps == 0) 0 else -2,
        },
        .{
            .arc = own.arc,
            .frame = 0,
            .ticks = film * (2 + own.hangs),
            .degrees = seen.from,
            .lift = own.lift,
            .ahead = if (own.creeps == 0) 0 else 2,
        },
        .{
            .arc = own.arc,
            .frame = 1,
            .ticks = film * own.strikes,
            .degrees = seen.to,
            .how = .line,
            .ahead = own.ahead,
            .out = true,
        },
        .{
            .arc = own.arc,
            .frame = 1,
            .ticks = film * own.holds,
            .degrees = seen.to + 4 * w,
        },
        .{
            .arc = own.arc,
            .frame = 2,
            .ticks = film * (own.recovers - 4),
            .degrees = seen.to + 2 * w,
        },
        .{
            .arc = own.arc,
            .frame = 3,
            .ticks = film * 4,
            .degrees = seen.ends(),
            .how = .both,
            .ahead = if (own.creeps == 0) 0 else 1,
        },
    };
}

fn ahead_of(comptime view: View) f64 {
    return switch (view) {
        .side => 0,
        .down => 90,
        .up => -90,
    };
}

fn thrusts(comptime view: View) [5]BladeBeat {
    const straight = ahead_of(view);
    return .{
        .{
            .arc = .thrust,
            .frame = 0,
            .ticks = 8,
            .degrees = straight - 8,
            .how = .both,
            .hand = .{ -2, 0 },
            .ahead = -2,
        },
        .{ .arc = .thrust, .frame = 0, .ticks = 4, .degrees = straight, .hand = .{ -3, 0 } },
        .{
            .arc = .thrust,
            .frame = 1,
            .ticks = 4,
            .degrees = straight,
            .how = .line,
            .hand = .{ 2, 0 },
            .ahead = 14,
            .out = true,
        },
        .{ .arc = .thrust, .frame = 1, .ticks = 8, .degrees = straight, .ahead = 2 },
        .{ .arc = .thrust, .frame = 3, .ticks = 16, .degrees = straight + 24, .how = .both },
    };
}

fn parries(comptime view: View) [3]BladeBeat {
    const straight = ahead_of(view);
    return .{
        .{
            .arc = .swing,
            .frame = 0,
            .ticks = 4,
            .degrees = straight - 72,
            .hand = .{ 5, 0 },
        },
        .{
            .arc = .swing,
            .frame = 0,
            .ticks = 9,
            .degrees = straight - 76,
            .hand = .{ 5, 0 },
        },
        .{ .arc = .swing, .frame = 3, .ticks = 18, .degrees = straight + 40, .how = .both },
    };
}

/// held up over him while the heavy is held, `frame` film frames: it creeps back and shivers
pub fn held_up(view: View, frame: f64, share: f64) f64 {
    const seen = way(.cleave, view);
    return seen.from + (38 - 18 * @min(1, share)) * seen.turn() + shivers(frame);
}

/// held low behind him while the light is held
pub fn held_low(view: View, frame: f64, share: f64) f64 {
    const seen = way(.held_breaker, view);
    return seen.from - 14 * @min(1, share) * seen.turn() + shivers(frame);
}

fn shivers(frame: f64) f64 {
    return trig.sin(frame * 0.9);
}

test "every move strikes once, turns less than round from the one before, stands at its end" {
    const t = std.testing;
    for (std.enums.values(Id)) |id| for (std.enums.values(View)) |view| {
        errdefer std.debug.print("{t} {t}\n", .{ id, view });
        const move = of(id, view);
        try t.expect(@abs(move.beats[0].degrees.? - move.from) <= 180);
        try t.expectEqual(0, move.at(1000).lift);
        const strikes = move.strikes();
        if (id == .parry) continue;
        try t.expect(strikes.from >= 4 and strikes.ticks >= 4);
        try t.expect(starts(id) < strikes.ticks);
        try t.expect((tide(id) != null) == (id != .parry));
        for (0..3) |level| {
            const own = stroke(id, @intCast(level), view) orelse continue;
            try t.expect(@abs(own.to - own.from) > 100);
            try t.expect(own.grows * film == @as(f64, @floatFromInt(strikes.ticks)));
        }
    };
}
