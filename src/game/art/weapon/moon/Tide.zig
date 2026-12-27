//! a tide on its way over the ground: where its head is and how it stands, by its film frame

/// in: to him, out: away from him
way: Way,
/// the way he looked as it began
dir: SheetStrip.Dir,
level: u2,
/// px ahead of him it begins and ends
from: f64,
to: f64,
/// film frames it runs, those it takes to rise, those its crest takes to fall over; 0: a low one
frames: f64,
rises: f64,
falls: f64 = 0,
/// film frames it lies there after
life: f64 = 9,
/// px to each side of its middle, px high
half: f64,
high: f64,
/// px its streaks are long, px its sheet lies behind its lip
streaks: f64,
sheet: f64,
seed: i32 = 3,
ridden: bool = false,
/// px it takes a foe along, no further
carries: f64 = 999,

const Tide = @This();

const std = @import("std");
const quick = @import("engine:quick.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const wash = @import("wash.zig");

pub const Way = enum { in, out };

pub const Kind = enum {
    /// the lights: drawn in, sent out, the wave; the wave with the light held; what comes home
    ebb,
    flood,
    breaker,
    held_breaker,
    home,
    /// while the light is held, while the heavy is held
    draws,
    long_ebb,
    /// under the cleave, after a hold
    heavy,
    charged,
    /// out of a run or a roll; narrow and far, ahead of the stone
    ripple,
    channel,
};

const most_ahead = 116;

/// `nth`: how many washes ran before it in the same hold
pub fn of(kind: Kind, level: u2, dir: SheetStrip.Dir, nth: u8) Tide {
    const aside = dir == .right or dir == .left;
    const count: f64 = @floatFromInt(nth);
    const shown: f64 = if (aside) 1 else 0.54;
    const far = pick(level, .{ 56, 66, 74 }) * shown;
    var tide: Tide = .{
        .way = .in,
        .dir = dir,
        .level = level,
        .from = far,
        .to = nearest,
        .frames = 13,
        .rises = 4,
        .half = pick(level, .{ 13, 19, 25 }),
        .high = pick(level, .{ 3, 5, 8 }),
        .streaks = pick(level, .{ 26, 40, 52 }),
        .sheet = wash.long[level],
    };
    switch (kind) {
        .ebb => {},
        .draws => {
            tide.from -= (tide.from - nearest) * 0.25 * @as(f64, @floatFromInt(nth % 3));
            tide.carries = 9;
            tide.seed += 11 * (nth % 4);
        },
        .long_ebb => {
            tide.from = (most_ahead - 9 * @min(count, 4)) * shown;
            tide.to = nearest + 3 * @min(count, 4);
            tide.frames = 15;
            tide.half += 2;
            tide.high += 1;
            tide.streaks = pick(level, .{ 34, 50, 64 });
            tide.carries = 23;
            tide.seed += 10 * (nth % 4);
        },
        .flood => tide.runs_out(14, far - 4),
        .ripple => {
            tide.runs_out(12, far - 14 * shown);
            tide.half -= 3;
        },
        .channel => {
            tide.runs_out(18, far + 22 * shown);
            tide.frames = 14;
            tide.half = pick(level, .{ 8, 10, 12 });
        },
        .home => {
            const after: Tide = .of(.breaker, level, dir, 0);
            tide.from = after.to + 6;
            tide.to = 15;
            tide.frames = 19;
            tide.rises = 6;
            tide.life = 14;
            tide.half = after.half + 3;
            tide.high = 9;
            tide.streaks = 60;
            tide.sheet = 44;
            tide.seed = 8;
        },
        .breaker, .held_breaker => {
            tide.stands(pick(level, .{ 20, 22, 24 }), pick(level, .{ 46, 52, 54 }));
            tide.frames = pick(level, .{ 20, 22, 24 });
            tide.half = pick(level, .{ 18, 25, 29 });
            tide.high = pick(level, .{ 10, 17, 22 });
            if (kind == .held_breaker) tide.high += 3;
        },
        .heavy, .charged => {
            tide.stands(pick(level, .{ 20, 23, 26 }), pick(level, .{ 44, 54, 62 }));
            tide.frames = pick(level, .{ 22, 25, 28 });
            tide.falls = 10;
            tide.rises = 5;
            tide.half = pick(level, .{ 21, 28, 33 });
            tide.high = pick(level, .{ 12, 20, 27 });
            tide.ridden = level == 2;
            if (kind == .charged) {
                tide.to += 14;
                tide.frames += 4;
                tide.half += 2;
                tide.high += pick(level, .{ 2, 4, 5 });
            }
        },
    }
    if (!aside) tide.seen_short(dir);
    return tide;
}

fn pick(level: u2, by_level: [3]f64) f64 {
    return by_level[level];
}

// drawn in it stops a blow's length before him, never on him
const nearest = 13;

fn runs_out(tide: *Tide, from: f64, to: f64) void {
    tide.way = .out;
    tide.from = from;
    tide.to = to;
    tide.frames = 12;
    tide.rises = 2;
    tide.high += 1;
}

fn stands(tide: *Tide, from: f64, run: f64) void {
    tide.way = .out;
    tide.from = from;
    tide.to = from + run;
    tide.falls = 9;
    tide.life = 12;
    tide.streaks = pick(tide.level, .{ 24, 36, 50 });
    tide.sheet = 14;
}

// up and down it is broader, a high one goes less far and quicker
fn seen_short(tide: *Tide, dir: SheetStrip.Dir) void {
    tide.half = @round(tide.half * 1.28);
    if (tide.falls == 0) return;
    const run = (tide.to - tide.from) * 0.56;
    tide.from *= 0.9;
    tide.to = tide.from + run;
    tide.frames = @round(tide.frames * 0.7);
    tide.falls = @round(tide.falls * 0.8);
    if (dir == .up) tide.high *= 0.8;
}

pub fn side_way(tide: *const Tide) bool {
    return tide.dir == .right or tide.dir == .left;
}

/// the way it rolls
pub fn rolls(tide: *const Tide) SheetStrip.Dir {
    if (tide.way == .out) return tide.dir;
    return switch (tide.dir) {
        .right => .left,
        .left => .right,
        .down => .up,
        .up => .down,
    };
}

/// px ahead of him its middle is after `frame` film frames
pub fn reaches(tide: *const Tide, frame: f64) f64 {
    const share = std.math.clamp(frame / tide.frames, 0, 1);
    const gone = if (tide.falls > 0)
        1 - quick.pow_wide(1 - share, 1.35)
    else
        share * share * (3 - 2 * share);
    return tide.from + (tide.to - tide.from) * gone;
}

/// px it lies behind its middle `aside` of it
pub fn bows(tide: *const Tide, aside: f64) f64 {
    const out = aside / tide.half;
    return tide.half * @as(f64, if (tide.side_way()) 0.5 else 0.2) * out * out;
}

/// 0 to 1 it rises, to 2 it stands and falls, to 3 it lies down, then it is gone
pub fn phase(tide: *const Tide, frame: f64) f64 {
    if (frame < tide.rises) return frame / tide.rises;
    if (frame >= tide.frames) return 2 + (frame - tide.frames) / tide.life;
    const falls_from = tide.frames - tide.falls;
    if (tide.falls == 0 or frame < falls_from) return 1;
    return 1 + (frame - falls_from) / tide.falls;
}

/// film frames its streaks are seen, the longest of it
pub fn lasts(tide: *const Tide) f64 {
    return tide.frames + tide.life + streaks_after;
}
pub const streaks_after = 8;

/// the film frame its crest is over on, null: a low one
pub fn breaks(tide: *const Tide) ?f64 {
    if (tide.falls == 0) return null;
    return tide.frames - tide.falls + @floor(tide.falls / 2);
}

test "every tide comes from where it begins to where it ends, one way all along" {
    const t = std.testing;
    for (std.enums.values(Kind)) |kind| for (0..3) |level| for ([_]SheetStrip.Dir{
        .right, .left, .down, .up,
    }) |dir| for (0..6) |nth| {
        const tide: Tide = .of(kind, @intCast(level), dir, @intCast(nth));
        errdefer std.debug.print("{t} {d} {t} {d}\n", .{ kind, level, dir, nth });
        const way: f64 = if (tide.way == .out) 1 else -1;
        try t.expect((tide.to - tide.from) * way > 8);
        try t.expectApproxEqAbs(tide.from, tide.reaches(0), 1e-9);
        try t.expectApproxEqAbs(tide.to, tide.reaches(tide.frames), 1e-9);
        var before = tide.from;
        var last_phase: f64 = 0;
        for (1..@intFromFloat(tide.lasts())) |frame| {
            const now: f64 = @floatFromInt(frame);
            try t.expect((tide.reaches(now) - before) * way >= 0);
            try t.expect(tide.phase(now) >= last_phase);
            before = tide.reaches(now);
            last_phase = tide.phase(now);
        }
        try t.expect(last_phase > 2);
        if (tide.breaks()) |at| try t.expect(at > tide.rises and at < tide.frames);
    };
}
