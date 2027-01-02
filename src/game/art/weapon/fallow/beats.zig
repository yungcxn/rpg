//! Fallow's moves as beats: two rakes and the hook walking backward, three reaps in one, the spin

// as the picked clips play them (agent/workfiles/art/picks/weapon-fallow-*), their wind ups and
// ends shorter; degrees are his: 0 ahead, 90 to his right, but where it is held up on the screen

const std = @import("std");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const BladeBeat = @import("../BladeBeat.zig");
const hands = @import("../hands.zig");
const fallowscythe = @import("../fallowscythe.zig");
const Place = fallowscythe.Place;
const Head = fallowscythe.Head;
const film_ticks = BladeBeat.film_ticks;

pub const Id = enum {
    /// the light: set beyond the foe, drawn in low along its shins, a step back with it
    rake,
    rake_back,
    /// the light held: the same quicker, one side and the other
    mow,
    mow_back,
    hook,
    /// the heavy: low, straight back, long, then the row falls
    swathe,
    /// the heavy held, let go
    spin,
    roll_reap,
    run_reap,
    /// into an opened foe
    open_hook,
    guard,
};

/// what the blade does to the field while it goes through a beat
pub const Deed = enum {
    none,
    /// stalks are raked in and left lying across the way
    rakes,
    /// the same, the foe comes along
    hooks,
    /// stalks stand on the near side, the far side, beyond the foe
    stands_near,
    stands_far,
    stands_beyond,
    /// what stands falls
    fells,
    /// the last turn of the spin: a round of stalks comes up about him
    rounds,
    /// it falls outward
    fells_round,
};

const To = union(enum) { stays, carried, place: Place };

const Ease = enum {
    line,
    out,
    into,
    both,
    /// drawn in: slow off the far end
    drawn,
    /// swung flat
    swung,
    /// it comes down late
    dropped,

    fn at(how: Ease, share: f64) f64 {
        const rest = 1 - share;
        return switch (how) {
            .line => share,
            .out => 1 - rest * rest * rest,
            .into => share * share * share,
            .both => share * share * (3 - 2 * share),
            .drawn => quick.pow_wide(share, 1.4),
            .swung => quick.pow_wide(share, 0.8),
            .dropped => quick.pow_wide(share, 1.25),
        };
    }
};

pub const Beat = struct {
    arc: SheetStrip.Arc,
    frame: u8,
    ticks: u8,
    to: To = .stays,
    /// it starts here, not where the beat before left it
    from: ?Place = null,
    how: Ease = .out,
    /// px he goes ahead over it
    ahead: f64 = 0,
    /// he covers it, null: as it lies behind him or not
    behind: ?bool = null,
    shakes: bool = false,
    /// its blade strikes; anew: whom it struck before in the move it strikes again
    out: bool = false,
    anew: bool = true,
    deed: Deed = .none,
};

pub const Now = struct {
    beat: *const Beat,
    /// ticks of its beat gone by
    gone: u32,
    share: f64,
    from: Place,
    to: Place,
    hand: [2]f64,

    pub fn head(now: Now) Head {
        return now.from.between(now.to, now.share, now.hand);
    }

    /// he lies over it
    pub fn behind(now: Now, dir: SheetStrip.Dir) bool {
        if (now.beat.behind) |said| return said;
        const seen = now.head();
        if (now.to.up == null) return dir != .down and seen.at[1] < -26;
        return seen.at[1] < -4;
    }
};

pub const Move = struct {
    beats: []const Beat,

    pub fn ticks(move: Move) u16 {
        var sum: u16 = 0;
        for (move.beats) |beat| sum += beat.ticks;
        return sum;
    }

    /// the ticks before its blade strikes first, and those to the end of its last stroke
    pub fn strikes(move: Move) struct { from: u16, ticks: u16 } {
        var from: ?u16 = null;
        var end: u16 = 0;
        var gone: u16 = 0;
        for (move.beats) |beat| {
            if (beat.out and from == null) from = gone;
            gone += beat.ticks;
            if (beat.out) end = gone;
        }
        return .{ .from = from orelse 0, .ticks = end - (from orelse 0) };
    }

    /// the move at one of its ticks, past its end as its last beat leaves it
    pub fn at(move: Move, tick: u32, level: u2, dir: SheetStrip.Dir) Now {
        const carry = carried(level, dir);
        var before = carry.place;
        var left = tick;
        const last = move.beats.len - 1;
        for (move.beats, 0..) |*beat, i| {
            const from = if (beat.from) |own| faced(own, dir) else before;
            const to = switch (beat.to) {
                .stays => from,
                .carried => carry.place,
                .place => |own| faced(own, dir),
            };
            if (left >= beat.ticks and i < last) {
                left -= beat.ticks;
                before = to;
                continue;
            }
            const film = left / film_ticks * film_ticks + film_ticks;
            return .{
                .beat = beat,
                .gone = left,
                .share = beat.how.at(share_of(film, beat.ticks)),
                .from = from,
                .to = to,
                .hand = hand_of(beat, dir, from, to, share_of(film, beat.ticks)),
            };
        }
        unreachable;
    }

    /// px he goes ahead in one of its ticks
    pub fn step(move: Move, tick: u32) f64 {
        var left = tick;
        for (move.beats) |*beat| {
            if (left >= beat.ticks) {
                left -= beat.ticks;
                continue;
            }
            if (beat.ahead == 0) return 0;
            const here = beat.how.at(share_of(left, beat.ticks));
            return beat.ahead * (beat.how.at(share_of(left + 1, beat.ticks)) - here);
        }
        return 0;
    }
};

fn share_of(tick: u32, ticks: u32) f64 {
    return @min(1, @as(f64, @floatFromInt(tick)) / @as(f64, @floatFromInt(ticks)));
}

// his degrees to the screen's: held up it is the same from every side
fn faced(place: Place, dir: SheetStrip.Dir) Place {
    if (place.up == null) return place;
    var out = place;
    out.degrees = BladeBeat.faced(dir, place.degrees);
    return out;
}

fn hand_of(beat: *const Beat, dir: SheetStrip.Dir, from: Place, to: Place, share: f64) [2]f64 {
    if (hands.at(beat.arc, dir, beat.frame)) |own| return .{
        @floatFromInt(own[0]), @floatFromInt(own[1]),
    };
    // whirling his hands go round before him with the blade
    const degrees = from.degrees + (to.degrees - from.degrees) * share;
    const angle = std.math.degreesToRadians(degrees);
    return .{ trig.cos(angle) * 6, -7 + trig.sin(angle) * 3 };
}

/// how he carries it between two blows, on the screen as he looks right, down or up
pub const Carried = struct { place: Place, hand: [2]f64, behind: bool };

pub fn carried(level: u2, dir: SheetStrip.Dir) Carried {
    const upright = dir == .up or dir == .down;
    return switch (level) {
        // over his shoulder
        0 => .{
            .place = .aloft(-146, if (upright) 20 else 21, -1),
            .hand = if (upright) .{ 4, -9 } else .{ 3, -10 },
            .behind = dir != .up,
        },
        // stood up before him
        1 => .{ .place = .aloft(-84, 25, 1), .hand = .{ 7, -9 }, .behind = false },
        // dragged through the grass behind him
        2 => .{
            .place = switch (dir) {
                .right, .left => .flat(158, 31, 1, 3),
                .down => .flat(200, 27, 1, 3),
                .up => .flat(160, 27, 1, 3),
            },
            .hand = if (upright) .{ -6, -7 } else .{ -3, -7 },
            .behind = dir != .up,
        },
        else => unreachable,
    };
}

pub fn of(id: Id, level: u2) Move {
    return .{ .beats = films[level].getPtrConst(id).* };
}

/// turns of the spin
pub fn turns(level: u2) u32 {
    return @as(u32, level) + 2;
}
pub const turn_ticks = 12;
/// px the spin carries him
pub const spin_px = [3]f64{ 80, 100, 120 };

/// the heavy held: he turns away under it, lower at each of its three stages
pub fn wound(level: u2, ticks: u32, full: u32, dir: SheetStrip.Dir) Now {
    const low: Beat = .{ .arc = .dash, .frame = 0, .ticks = 1, .behind = null };
    const still = struct {
        const beat = low;
    };
    const stage_ticks = @max(1, full / 3);
    const stage: u32 = @min(2, quick.split(ticks, stage_ticks).times);
    const nth: f64 = @floatFromInt(stage);
    const far = fallowscythe.pole[level];
    const to: Place = .flat(126 + 16 * nth, far - 3 * nth, -1, 2);
    const from: Place = if (stage == 0)
        .flat(112, far, -1, 2)
    else
        .flat(126 + 16 * (nth - 1), far - 3 * (nth - 1), -1, 2);
    const gone = ticks - stage * stage_ticks;
    const share = Ease.both.at(share_of(gone / film_ticks * film_ticks + film_ticks, 10));
    return .{
        .beat = &still.beat,
        .gone = gone,
        .share = share,
        .from = faced(from, dir),
        .to = faced(to, dir),
        .hand = hand_of(&still.beat, dir, from, to, 1),
    };
}

const Films = std.EnumArray(Id, []const Beat);
const films: [3]Films = blk: {
    @setEvalBranchQuota(20000);
    var out: [3]Films = undefined;
    for (&out, 0..) |*film, i| {
        const level: u2 = i;
        film.* = .init(.{
            .rake = &raked(level, 1, false),
            .rake_back = &raked(level, -1, false),
            .mow = &raked(level, 1, true),
            .mow_back = &raked(level, -1, true),
            .hook = &hooked(level, 8),
            .swathe = &swathed(level),
            .spin = &spun(level),
            .roll_reap = &reaped(level, 4, 4),
            .run_reap = &reaped(level, 6, 8),
            .open_hook = &hooked(level, 4),
            .guard = &.{.{
                .arc = .back,
                .frame = 0,
                .ticks = 1,
                .to = .{ .place = .aloft(-62, 20, 1) },
                .behind = false,
            }},
        });
    }
    break :blk out;
};

/// px ahead of him the blade is set to rake
pub const set_far = [3]f64{ 30, 34, 40 };
// px he steps back raking, hooking
const back_px = [3]f64{ 15, 15, 21 };

fn raked(comptime level: u2, comptime side: f64, comptime quickly: bool) [5]Beat {
    const far = set_far[level];
    const end: f64 = 34 * side;
    const winds = if (quickly) 2 else 4;
    return .{
        .{
            .arc = .back,
            .frame = 0,
            .ticks = winds,
            .to = .{ .place = .aloft(-128, 23, 1) },
            .how = .both,
            .ahead = 2,
        },
        .{
            .arc = .drag,
            .frame = 1,
            .ticks = 4,
            .to = .{ .place = .flat(-64 * side, far, side, 2) },
            .how = .into,
            .ahead = 5,
        },
        .{
            .arc = .drag,
            .frame = 2,
            .ticks = 8,
            .to = .{ .place = .flat(end, 13, side, 2) },
            .how = .drawn,
            .ahead = if (quickly) -back_px[level] - 1 else -back_px[level],
            .out = true,
            .deed = .rakes,
        },
        .{
            .arc = .rip_back,
            .frame = 3,
            .ticks = 6,
            .to = .{ .place = .flat(end + 22 * side, 16, side, 2) },
            .ahead = -2,
        },
        .{ .arc = .rip_back, .frame = 3, .ticks = 12, .to = .carried, .how = .both },
    };
}

fn hooked(comptime level: u2, comptime winds: u8) [5]Beat {
    return .{
        .{
            .arc = .chop,
            .frame = 0,
            .ticks = winds,
            .to = .{ .place = .aloft(-128, 23, 1) },
            .how = .both,
            .ahead = 2,
        },
        .{
            .arc = .drag,
            .frame = 1,
            .ticks = 4,
            .to = .{ .place = .flat(-12, set_far[level] + 4, 1, 2) },
            .how = .into,
            .ahead = 5,
        },
        .{
            .arc = .drag,
            .frame = 2,
            .ticks = 12,
            .to = .{ .place = .flat(26, 13, 1, 2) },
            .how = .drawn,
            .ahead = -back_px[level] * 1.7,
            .out = true,
            .deed = .hooks,
        },
        .{
            .arc = .hook,
            .frame = 2,
            .ticks = 10,
            .to = .{ .place = .aloft(-104, 24, 1) },
            .ahead = -2,
        },
        .{ .arc = .hook, .frame = 3, .ticks = 12, .to = .carried, .how = .both },
    };
}

/// ticks between the long reap's end and the row's fall
pub const row_waits = 10;

// one press, three blows: low along the shins, the blade turned over, straight back and climbing,
// then it hangs over his shoulder and comes down long and late
fn swathed(comptime level: u2) [15]Beat {
    const far = fallowscythe.pole[level];
    return .{
        reap(.reap, 0, 8, .flat(-150, far - 7, 1, 2), .both, -2),
        reap(.reap, 0, 2, .flat(-160, far - 9, 1, 2), .out, -1),
        .{
            .arc = .reap,
            .frame = 1,
            .ticks = 6,
            .from = .flat(-158, far, 1, 1),
            .to = .{ .place = .flat(62, far, 1, 1) },
            .how = .swung,
            .ahead = 5,
            .out = true,
            .deed = .stands_near,
        },
        reap(.reap, 2, 2, .flat(72, far - 2, 1, 2), .out, 0),
        reap(.back_reap, 0, 4, .flat(90, far - 4, -1, 4), .line, 0),
        .{
            .arc = .back_reap,
            .frame = 1,
            .ticks = 6,
            .from = .flat(88, far, -1, 5),
            .to = .{ .place = .flat(-84, far, -1, 13) },
            .how = .swung,
            .ahead = 4,
            .out = true,
            .deed = .stands_far,
        },
        reap(.back_reap, 2, 4, .flat(-112, far - 3, -1, 16), .out, 0),
        reap(.broad_sweep, 0, 8, .aloft(-142, far - 4, -1), .both, -3),
        .{
            .arc = .broad_sweep,
            .frame = 0,
            .ticks = 8 + 2 * @as(u8, level),
            .to = .{ .place = .aloft(-158, far - 7, -1) },
            .ahead = -2,
            .shakes = true,
        },
        .{
            .arc = .broad_sweep,
            .frame = 1,
            .ticks = 8,
            .from = .flat(-112, far + 4, 1, 20),
            .to = .{ .place = .flat(58, far + 4, 1, 1) },
            .how = .dropped,
            .ahead = 13,
            .out = true,
            .deed = .stands_beyond,
        },
        reap(.broad_sweep, 1, 4, .flat(66, far + 6, 1, 2), .out, 2),
        reap(.broad_sweep, 2, 6, .flat(112, far - 8, 1, 2), .both, -2),
        .{
            .arc = .broad_sweep,
            .frame = 3,
            .ticks = 14,
            .to = .{ .place = .flat(124, far - 9, 1, 2) },
            .deed = .fells,
        },
        reap(.broad_sweep, 3, 4, .flat(126, far - 9, 1, 2), .line, 0),
        .{ .arc = .broad_sweep, .frame = 3, .ticks = 8, .to = .carried, .how = .both },
    };
}

fn reap(
    comptime arc: SheetStrip.Arc,
    comptime frame: u8,
    comptime ticks: u8,
    comptime to: Place,
    comptime how: Ease,
    comptime ahead: f64,
) Beat {
    return .{
        .arc = arc,
        .frame = frame,
        .ticks = ticks,
        .to = .{ .place = to },
        .how = how,
        .ahead = ahead,
    };
}

// out of a roll, a run: the low reap alone
fn reaped(comptime level: u2, comptime winds: u8, comptime ticks: u8) [4]Beat {
    const far = fallowscythe.pole[level] + 4;
    return .{
        reap(.reap, 0, winds, .flat(-150, far - 9, 1, 2), .both, 0),
        .{
            .arc = .reap,
            .frame = 1,
            .ticks = ticks,
            .from = .flat(-140, far, 1, 2),
            .to = .{ .place = .flat(62, far, 1, 2) },
            .how = .swung,
            .out = true,
        },
        reap(.reap, 2, 6, .flat(78, far - 5, 1, 2), .out, 0),
        .{ .arc = .reap, .frame = 3, .ticks = 12, .to = .carried, .how = .both },
    };
}

// where a quarter of the whirl starts, and the body of it: as he looks right, down, left and up
const quarters = [4]struct { from: f64, body: u8 }{
    .{ .from = 225, .body = 2 },
    .{ .from = 135, .body = 1 },
    .{ .from = 45, .body = 0 },
    .{ .from = -45, .body = 3 },
};

fn spun(comptime level: u2) [1 + 4 * turns(level) + 3]Beat {
    const far = fallowscythe.pole[level];
    const count = 4 * turns(level);
    var out: [1 + count + 3]Beat = undefined;
    out[0] = reap(.broad_sweep, 0, 4, .flat(158, far - 6, -1, 2), .both, 0);
    // he stands in the last half turn: what comes up about him has its middle
    const going = count - 2;
    for (0..count) |i| {
        const quarter = quarters[i % 4];
        out[1 + i] = .{
            .arc = .spin,
            .frame = quarter.body,
            .ticks = turn_ticks / 4,
            .from = .flat(quarter.from, far + 1, -1, 2),
            .to = .{ .place = .flat(quarter.from - 90, far + 1, -1, 2) },
            .how = .line,
            .ahead = if (i < going) spin_px[level] / @as(f64, going) else 0,
            .out = true,
            .anew = i % 4 == 0,
            .deed = if (i == count - 2) .rounds else .none,
        };
    }
    out[1 + count] = .{
        .arc = .broad_sweep,
        .frame = 3,
        .ticks = 8,
        .to = .{ .place = .flat(140, far - 7, 1, 2) },
    };
    out[2 + count] = .{
        .arc = .broad_sweep,
        .frame = 3,
        .ticks = 16,
        .to = .{ .place = .flat(146, far - 7, 1, 2) },
        .deed = .fells_round,
    };
    out[3 + count] = .{
        .arc = .broad_sweep,
        .frame = 3,
        .ticks = 8,
        .to = .carried,
        .how = .both,
    };
    return out;
}

test "fallow: a light is out 8 ticks after the press and goes backward, no blow runs short" {
    const t = std.testing;
    for (0..3) |i| {
        const level: u2 = @intCast(i);
        for ([_]Id{ .rake, .rake_back }) |id| {
            const light = of(id, level);
            try t.expectEqual(8, light.strikes().from);
            var gone: f64 = 0;
            for (0..light.ticks()) |tick| gone += light.step(@intCast(tick));
            try t.expect(gone <= -10);
        }
        try t.expect(of(.mow, level).strikes().from < 8);
        // three blows in one, told apart by what they leave standing
        var blows: u32 = 0;
        for (of(.swathe, level).beats) |beat| blows += @intFromBool(beat.out);
        try t.expectEqual(3, blows);
        var until: u16 = 0;
        for (of(.swathe, level).beats) |beat| {
            if (beat.deed == .fells) break;
            until += beat.ticks;
        }
        const strikes = of(.swathe, level).strikes();
        try t.expectEqual(row_waits, until - strikes.from - strikes.ticks);
        var spins: f64 = 0;
        const whirl = of(.spin, level);
        for (0..whirl.ticks()) |tick| spins += whirl.step(@intCast(tick));
        try t.expectApproxEqAbs(spin_px[level], spins, 1e-6);
    }
}

test "fallow: a move ends as he carries it, from every side" {
    const t = std.testing;
    for (0..3) |i| for (std.enums.values(Id)) |id| for ([_]SheetStrip.Dir{
        .right, .down, .up,
    }) |dir| {
        if (id == .guard) continue;
        const level: u2 = @intCast(i);
        const move = of(id, level);
        const end = move.at(move.ticks(), level, dir).head();
        const rest = carried(level, dir).place.seen(move.at(move.ticks(), level, dir).hand);
        try t.expectApproxEqAbs(rest.at[0], end.at[0], 1e-6);
        try t.expectApproxEqAbs(rest.at[1], end.at[1], 1e-6);
    };
}
