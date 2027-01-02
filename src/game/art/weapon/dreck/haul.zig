//! over the shoulder: he hooks what is in a foe, turns his back on it and hauls it out, by frames

// ported from agent/workfiles/art/weapons/dreck.py hooked, shoulder, shoulder_v, shorter than the
// clip where it only waits; a film frame is 2 ticks
const std = @import("std");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const BladeBeat = @import("../BladeBeat.zig");
const View = @import("beats.zig").View;

/// one film frame of him, as he looks right; up and down as he is seen
pub const Frame = struct {
    body: Body,
    /// the knife's on the screen
    degrees: f64,
    /// px from between his feet
    hand: [2]f64,
    /// px his head is ahead of his feet: he throws his weight into it
    tilt: f64 = 0,
    /// px he goes the way he looks, and those the foe comes after
    ahead: f64 = 0,
    drags: f64 = 0,
    trembles: bool = false,
    /// the knife is in to the grip, its grip turned by so many degrees
    sunk: bool = false,
    roll: f64 = 0,
    rope: Rope = .none,
    /// degrees the rope stands at, thrown over his head
    whips: f64 = 0,

    pub const Body = union(enum) { blow: struct { arc: SheetStrip.Arc, frame: u8 }, runs: u8 };
};

/// how the rope is led
pub const Rope = enum {
    none,
    /// it runs out of the wound as he steps back
    pays,
    /// both pull on it
    taut,
    /// it is out, he runs on with its end
    trails,
    whips,
    /// he let go of it
    lies,
};

pub const Film = struct {
    frames: []const Frame,
    /// the frames he turns his back in, it gives in, he lets go of it in, it comes down in
    turns: u16,
    gives: u16,
    lets_go: u16,
    lashes: ?u16,
    /// what is heard of it, in the order it comes
    cues: []const Cue,

    pub fn at(film: Film, tick: u32) *const Frame {
        return &film.frames[@min(film.frames.len - 1, tick / BladeBeat.film_ticks)];
    }

    pub fn ticks(film: Film) u16 {
        return @intCast(film.frames.len * BladeBeat.film_ticks);
    }
};

/// a film frame something is heard in (system/weapon/Dreck/din.zig)
pub const Cue = struct { at: u16, word: Word };
pub const Word = enum {
    /// the hook turns in the wound, the first of it comes out
    hooks,
    slips_out,
    /// it comes down on his shoulder, his boots dig in
    turns,
    boots,
    heaves,
    heaves_again,
    /// the pull it gives in
    heaves_out,
    pulled_back,
    pulled_again,
    swings,
};

/// what is hauled at: one that is dragged along, a big one that pulls him back; `deep`: out of the
/// plunge, more of it
pub const Kind = struct { big: bool, deep: bool };

/// `view`: how he looked at the foe as he hooked it
pub fn of(level: u2, kind: Kind, view: View) Film {
    return films[level][@intFromBool(kind.big)][@intFromBool(kind.deep)].get(view);
}

const Views = std.enums.EnumArray(View, Film);
const films: [3][2][2]Views = blk: {
    @setEvalBranchQuota(400_000);
    var out: [3][2][2]Views = undefined;
    for (&out, 0..) |*by_level, level| for (by_level, 0..) |*by_size, big| {
        for (by_size, 0..) |*by_depth, deep| for (std.enums.values(View)) |view| {
            const kind: Kind = .{ .big = big == 1, .deep = deep == 1 };
            by_depth.set(view, cut(level, kind, view));
        };
    };
    break :blk out;
};

fn cut(comptime level: u2, comptime kind: Kind, comptime view: View) Film {
    var reel: Reel = .{ .view = view };
    reel.hooks();
    const farther: f64 = if (kind.deep) 1.2 else 1;
    if (kind.big) {
        reel.strains(4, 6);
        // the third knife's hook is through him after one
        const again = level < 2;
        const pulls: u16 = if (again) 5 else 6;
        reel.heaves(.{ .frames = pulls, .goes = 14 });
        reel.pulled_back(pulls, 14);
        if (again) {
            reel.strains(2, 6);
            reel.heaves(.{ .frames = 4, .goes = 11 });
            reel.pulled_back(5, 11);
        }
        reel.strains(if (again) 3 else 4, 7);
        const gives: u16 = if (level == 0) 3 else 2;
        reel.heaves(.{ .frames = 7, .goes = 26 * farther, .gives = gives });
    } else switch (level) {
        0 => {
            reel.strains(5, 6);
            reel.heaves(.{ .frames = 9, .goes = 38 * farther, .drags = 3, .gives = 3 });
        },
        1 => {
            reel.strains(4, 6);
            const first: Heave = .{ .goes = 24, .drags = 18 };
            reel.heaves(.{
                .frames = 9,
                .goes = first.goes * farther,
                .drags = first.drags * farther,
                .how = .both,
            });
            reel.strains(3, 7);
            reel.heaves(.{ .frames = 7, .goes = 22 * farther, .drags = 4, .gives = 2 });
        },
        2 => {
            reel.strains(4, 6);
            reel.heaves(.{ .frames = 6, .goes = 15 * farther, .drags = 7 });
            reel.strains(3, 7);
            reel.heaves(.{ .frames = 5, .goes = 10, .drags = 3, .gives = 2 });
        },
        3 => unreachable,
    }
    if (level == 2) reel.lashes_out() else reel.walks_off();
    const frames = reel.frames[0..reel.n].*;
    const cues = reel.cues[0..reel.heard].*;
    return .{
        .frames = &frames,
        .turns = bites + loops,
        .gives = reel.gives.?,
        .lets_go = reel.lets_go.?,
        .lashes = reel.lashes,
        .cues = &cues,
    };
}

// film frames the hook takes to bite, and the first loop to come
const bites = 4;
const loops = 4;
// he leans no farther than his frame bears
const leans = 5;

const Heave = struct {
    frames: u16 = 0,
    goes: f64,
    drags: f64 = 0,
    /// the frame it gives in
    gives: ?u16 = null,
    how: enum { out, both } = .out,

    fn share(heave: Heave, k: u16) f64 {
        const gone = @as(f64, @floatFromInt(k)) / @as(f64, @floatFromInt(heave.frames));
        const rest = 1 - gone;
        return switch (heave.how) {
            .out => 1 - rest * rest * rest,
            .both => gone * gone * (3 - 2 * gone),
        };
    }
};

// how the knife is held once the rope is over his shoulder
const Grip = struct { hand: [2]f64, degrees: f64 };
const grips = std.enums.EnumArray(View, Grip).init(.{
    .side = .{ .hand = .{ 8, -8 }, .degrees = 62 },
    // it was below him: he goes up, the rope over the shoulder on its side
    .down = .{ .hand = .{ 10, -13 }, .degrees = 60 },
    .up = .{ .hand = .{ -9, -11 }, .degrees = -97 },
});
// up and down the ground is seen shorter
const seen_short = 0.62;

const Reel = struct {
    view: View,
    frames: [80]Frame = undefined,
    n: u16 = 0,
    tilt: f64 = 0,
    gives: ?u16 = null,
    lets_go: ?u16 = null,
    lashes: ?u16 = null,
    cues: [12]Cue = undefined,
    heard: u16 = 0,

    fn says(reel: *Reel, word: Word, late: u16) void {
        reel.cues[reel.heard] = .{ .at = reel.n + late, .word = word };
        reel.heard += 1;
    }

    fn said(reel: *const Reel, word: Word) bool {
        for (reel.cues[0..reel.heard]) |cue| if (cue.word == word) return true;
        return false;
    }

    fn add(reel: *Reel, frame: Frame) void {
        var own = frame;
        if (reel.view != .side) {
            own.tilt = 0;
            own.ahead *= seen_short;
            own.drags *= seen_short;
        }
        reel.frames[reel.n] = own;
        reel.n += 1;
    }

    fn leaned(reel: *Reel, to: f64, by: f64) f64 {
        reel.tilt = std.math.lerp(reel.tilt, to, by);
        return @min(leans, reel.tilt);
    }

    // in to the grip, half a turn, then a first small loop comes out on its point
    fn hooks(reel: *Reel) void {
        const grip: Grip = switch (reel.view) {
            .side => .{ .hand = .{ 10, -10 }, .degrees = 4 },
            .down => .{ .hand = .{ 7, -9 }, .degrees = 64 },
            .up => .{ .hand = .{ 4, -14 }, .degrees = -90 },
        };
        reel.says(.hooks, 0);
        reel.says(.slips_out, bites);
        for (0..bites) |k| {
            const nth: f64 = @floatFromInt(k + 1);
            reel.add(.{
                .body = .{ .blow = .{ .arc = .twist, .frame = if (k < 3) 1 else 2 } },
                .degrees = grip.degrees + 22 * @sin(nth * 1.2),
                .hand = grip.hand,
                .sunk = true,
                .roll = nth * 46,
            });
        }
        for ([loops]f64{ 3.4, 3.2, 2.4, 1.6 }) |back| reel.add(.{
            .body = .{ .blow = .{ .arc = .back, .frame = 1 } },
            .degrees = if (reel.view == .side) -4 else grip.degrees,
            .hand = if (reel.view == .side) .{ 8, -11 } else grip.hand,
            .ahead = -back,
            .rope = .pays,
        });
    }

    fn strains(reel: *Reel, n: u16, to: f64) void {
        const grip = grips.get(reel.view);
        const first = !reel.said(.turns);
        if (first) reel.says(.turns, 0);
        reel.says(.boots, if (first) 2 else 0);
        for (0..n) |k| reel.add(.{
            .body = .{ .blow = .{ .arc = .drag, .frame = 1 } },
            .degrees = grip.degrees,
            .hand = grip.hand,
            .tilt = reel.leaned(to, 0.5),
            .ahead = 0.5,
            .trembles = k > 0,
            .rope = .taut,
        });
    }

    fn heaves(reel: *Reel, heave: Heave) void {
        const grip = grips.get(reel.view);
        if (heave.gives) |k| {
            reel.gives = reel.n + k;
            reel.says(.heaves_out, 0);
        } else reel.says(if (reel.said(.heaves)) .heaves_again else .heaves, 0);
        for (0..heave.frames) |k| {
            const went = heave.share(k + 1) - heave.share(k);
            const torn = if (heave.gives) |gives| k >= gives else false;
            reel.add(.{
                .body = .{ .runs = (k / 2) % 6 },
                .degrees = grip.degrees,
                .hand = grip.hand,
                .tilt = reel.leaned(if (torn) 1.5 else 5, 0.4),
                .ahead = heave.goes * went,
                .drags = if (torn) 0 else heave.drags * went,
                .rope = if (torn) .trails else .taut,
            });
        }
    }

    // a big one heaves back and he slides with his heels in
    fn pulled_back(reel: *Reel, n: u16, px: f64) void {
        const grip = grips.get(reel.view);
        reel.says(if (reel.said(.pulled_back)) .pulled_again else .pulled_back, 0);
        const slide: Heave = .{ .frames = n, .goes = px, .how = .both };
        for (0..n) |k| reel.add(.{
            .body = .{ .blow = .{ .arc = .drag, .frame = 0 } },
            .degrees = grip.degrees,
            .hand = grip.hand,
            .tilt = reel.leaned(2, 0.3),
            .ahead = -px * (slide.share(k + 1) - slide.share(k)),
            .trembles = true,
            .rope = .taut,
        });
    }

    // he lets go and steps clear of it
    fn walks_off(reel: *Reel) void {
        const grip = grips.get(reel.view);
        reel.lets_go = reel.n;
        const steps: Heave = .{ .frames = 5, .goes = 12 };
        for (0..steps.frames) |k| {
            const stands = k >= 3;
            reel.add(.{
                .body = if (stands)
                    .{ .blow = .{ .arc = .swing, .frame = 3 } }
                else
                    .{ .runs = (k / 2) % 6 },
                .degrees = if (reel.view == .side) 46 else grip.degrees,
                .hand = if (reel.view == .side) .{ 7, -9 } else grip.hand,
                .tilt = reel.leaned(0, 0.35),
                .ahead = steps.goes * (steps.share(k + 1) - steps.share(k)),
                .rope = .lies,
            });
        }
    }

    // he does not let go: on over his head, down on the next one
    fn lashes_out(reel: *Reel) void {
        const n = 7;
        reel.says(.swings, 0);
        // down on the ground a frame before it strikes
        for (0..n + 1) |k| {
            const share = @min(1, @as(f64, @floatFromInt(k + 1)) / n);
            const into = share * share * share;
            const low = k >= 5;
            const turn = @min(1, @as(f64, @floatFromInt(k)) / (n - 1));
            const high: [2]f64 = .{ std.math.lerp(2, 9, turn), if (low) -14 else -23 };
            const over = std.math.lerp(-140, 10, turn);
            reel.add(.{
                .body = .{ .blow = .{
                    .arc = if (low) .swing else .chop,
                    .frame = if (low) 2 else 0,
                } },
                .degrees = switch (reel.view) {
                    .side => over,
                    // he goes the way he did not look as he hooked it
                    .down => -90 + (over - 10) * 0.3,
                    .up => 90 - (over - 10) * 0.3,
                },
                .hand = if (reel.view == .side) high else .{ 0, high[1] },
                .tilt = reel.leaned(if (k < 4) -2 else 5, 0.5),
                .rope = .whips,
                .whips = std.math.lerp(172, -14, into),
            });
        }
        reel.lashes = reel.n - 1;
        reel.lets_go = reel.n;
        for (0..5) |_| reel.add(.{
            .body = .{ .blow = .{ .arc = .swing, .frame = 3 } },
            .degrees = switch (reel.view) {
                .side => 34,
                .down => -66,
                .up => 66,
            },
            .hand = if (reel.view == .side) .{ 9, -9 } else .{ 3, -8 },
            .tilt = reel.leaned(0, 0.3),
            .ahead = -0.3,
            .rope = .lies,
        });
    }
};

/// the rope over his near shoulder and down his back, from his fists to where it leaves him: px
/// ahead of his feet and up; up and down it leaves the knife's point
pub fn over_shoulder(tilt: f64) [5][2]f64 {
    var out = [5][2]f64{ .{ 8, 8 }, .{ 5, 9 }, .{ 1, 10.5 }, .{ -4, 10.5 }, .{ -8, 9 } };
    for (&out) |*at| at[0] += tilt * at[1] / 20;
    return out;
}

/// px ahead of his feet and up where the rope leaves him in `frame`
pub fn leaves(frame: *const Frame, view: View, reach: f64) [2]f64 {
    const shouldered = frame.rope == .taut or frame.rope == .trails;
    if (shouldered and view == .side) return over_shoulder(frame.tilt)[4];
    const angle = std.math.degreesToRadians(frame.degrees);
    const far = 0.82 * reach;
    return .{
        frame.hand[0] + trig.cos(angle) * far,
        @max(0, -frame.hand[1] - trig.sin(angle) * far),
    };
}

test "haul: he turns, it gives, he lets go, in that order and as long from every side" {
    const t = std.testing;
    for (0..3) |level| for ([_]bool{ false, true }) |big| for ([_]bool{ false, true }) |deep| {
        const kind: Kind = .{ .big = big, .deep = deep };
        const side = of(@intCast(level), kind, .side);
        errdefer std.debug.print("haul {d} {any}\n", .{ level, kind });
        for (std.enums.values(View)) |view| {
            const film = of(@intCast(level), kind, view);
            try t.expectEqual(side.frames.len, film.frames.len);
            try t.expect(film.turns < film.gives and film.gives < film.lets_go);
            try t.expectEqual(level == 2, film.lashes != null);
            try t.expectEqual(Rope.lies, film.frames[film.lets_go].rope);
            try t.expectEqual(Rope.taut, film.frames[film.gives - 1].rope);
        }
        // a big one at level 3, lashed on, is the longest
        try t.expect(side.ticks() <= 96);
    };
}
