//! a move of the beam frame by frame: his body, where the beam turns, how it lies and bends

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const hands = @import("../hands.zig");
const art_weapon_bridgebreaker = @import("../bridgebreaker.zig");

const Film = @This();

frames: []const Frame,
moments: []const Moment,
/// the ticks before it strikes, and those it strikes for
from: u16,
strikes: u16,
/// the tick it strikes once more on
again: ?u16,
/// the ticks the next blow, a roll may follow from
chain: u16,
cancel: u16,

/// ticks a frame is seen
pub const frame_ticks = 2;

pub const Body = union(enum) {
    blow: struct { arc: SheetStrip.Arc, frame: u8 },
    /// both arms before him under a load, a frame of that walk
    carries: u8,
};

/// how he looks up and down: the beam goes over along the view, or round him flat
pub const Way = enum { over, round, back };

pub const Smear = struct {
    kind: enum { band, wall },
    /// where the blow came from, degrees
    from: f32,
    /// how thick its band is
    thick: f32 = 1,
    /// frames since the blow ended, 0: it goes on
    age: u8 = 0,
};

pub const Pose = struct {
    /// 0 ahead of him, -90 on its end, as he faces right
    degrees: f32,
    /// what it turns about: px ahead of his feet, px over the ground
    at: [2]f32,
    /// px of the beam behind that
    slide: f32,
    bow: f32 = 0,
    whip: f32 = 0,
    turned: bool = false,
    upside: bool = false,
    way: Way = .over,
    /// going round him it stands up: 0 flat, 90 on its end
    rise: f32 = 0,
};

pub const Frame = struct {
    body: Body,
    pose: Pose,
    /// px he goes ahead over it, px he is off the ground
    ahead: f32 = 0,
    lift: f32 = 0,
    behind: bool = true,
    shakes: bool = false,
    smear: ?Smear = null,
};

/// what falls due in it: heard, seen on the ground, felt
pub const What = enum {
    /// its end is dragged through the turf
    drags,
    /// it leaves his shoulder, goes back: the air
    swings,
    swings_back,
    /// the truss springs back by itself
    springs,
    /// its nose tears the road up
    slab,
    stands,
    falls,
    lands,
    /// the held one's end jumps and comes down once more
    slaps,
    /// his hands under it, the heave that fails, the one that holds
    under,
    fails,
    heaves,
    /// its long end tips over behind him
    knocks,
    /// under the near end and up: who lies there is thrown
    hoists,
    rams,
};
pub const Moment = struct { tick: u16, what: What };

pub fn ticks(film: Film) u16 {
    return @intCast(film.frames.len * frame_ticks);
}

pub fn at(film: Film, tick: u32) *const Frame {
    return &film.frames[@min(tick / frame_ticks, film.frames.len - 1)];
}

/// px he goes ahead in one of its ticks
pub fn step(film: Film, tick: u32) f64 {
    if (tick >= film.ticks()) return 0;
    return film.at(tick).ahead / @as(f64, frame_ticks);
}

pub fn tick_of(film: Film, what: What) ?u16 {
    for (film.moments) |moment| if (moment.what == what) return moment.tick;
    return null;
}

pub const Ease = enum {
    line,
    out,
    into,
    both,
    /// a heavy thing: it hangs, then it is down
    hang,
    drop,

    fn share(how: Ease, t: f32) f32 {
        const rest = 1 - t;
        return switch (how) {
            .line => t,
            .out => 1 - rest * rest * rest,
            .into => t * t * t,
            .both => t * t * (3 - 2 * t),
            .hang => std.math.pow(f32, t, 2.2),
            .drop => std.math.pow(f32, t, 3.6),
        };
    }
};

/// writes a film at compile time, as the clip's rig plays it
pub const Maker = struct {
    level: u2,
    pose: Pose,
    frames: [most]Frame = undefined,
    n: usize = 0,
    moments: [16]Moment = undefined,
    said: usize = 0,
    strikes: ?[2]u16 = null,
    struck_again: ?u16 = null,
    chain: ?u16 = null,
    cancel: ?u16 = null,

    const most = 64;

    pub const Beat = struct {
        how: Ease = .both,
        degrees: ?f32 = null,
        at: ?[2]f32 = null,
        slide: ?f32 = null,
        bow: ?f32 = null,
        whip: ?f32 = null,
        rise: ?f32 = null,
        ahead: f32 = 0,
        lift: f32 = 0,
        behind: bool = true,
        shakes: bool = false,
    };

    pub fn start(level: u2, pose: Pose) Maker {
        return .{ .level = level, .pose = pose };
    }

    pub fn tick(self: *const Maker) u16 {
        return @intCast(self.n * frame_ticks);
    }

    pub fn say(self: *Maker, what: What) void {
        self.moments[self.said] = .{ .tick = self.tick(), .what = what };
        self.said += 1;
    }

    /// `count` frames of one body frame, the beam on its way to where the beat has it
    pub fn beat(self: *Maker, body: Body, count: usize, to: Beat) void {
        const was = self.pose;
        var gone: f32 = 0;
        for (0..count) |k| {
            const share = to.how.share(num(k + 1) / num(count));
            const pose = &self.pose;
            pose.degrees = toward(was.degrees, to.degrees, share);
            pose.slide = toward(was.slide, to.slide, share);
            pose.bow = toward(was.bow, to.bow, share);
            pose.whip = toward(was.whip, to.whip, share);
            pose.rise = toward(was.rise, to.rise, share);
            if (to.at) |end| for (&pose.at, was.at, end) |*place, begun, ends| {
                place.* = begun + (ends - begun) * share;
            };
            self.add(.{
                .body = body,
                .pose = pose.*,
                .ahead = to.ahead * (share - gone),
                .lift = to.lift,
                .behind = to.behind,
                .shakes = to.shakes,
            });
            gone = share;
        }
    }

    pub fn add(self: *Maker, frame: Frame) void {
        self.frames[self.n] = frame;
        self.n += 1;
    }

    /// what comes next strikes, until `struck`
    pub fn strike(self: *Maker) void {
        self.strikes = .{ self.tick(), self.tick() };
    }

    pub fn struck(self: *Maker) void {
        self.strikes.?[1] = self.tick();
    }

    /// in both his hands, a little of it behind them
    pub fn grab(self: *Maker, body: Body) void {
        const own = hands.at(body.blow.arc, .right, body.blow.frame).?;
        self.pose.at = .{ num(own[0]), -num(own[1]) };
    }

    pub fn long(self: *const Maker) f32 {
        return @floatCast(art_weapon_bridgebreaker.long[self.level]);
    }

    /// its middle line over the ground as it lies
    pub fn lying(self: *const Maker) f32 {
        return @floatCast(art_weapon_bridgebreaker.half[self.level] - 1);
    }

    pub fn film(comptime self: Maker) Film {
        const frames = self.frames[0..self.n].*;
        const moments = self.moments[0..self.said].*;
        const strikes: [2]u16 = self.strikes orelse .{ self.tick(), self.tick() };
        return .{
            .frames = &frames,
            .moments = &moments,
            .from = strikes[0],
            .strikes = strikes[1] - strikes[0],
            .again = self.struck_again,
            .chain = self.chain orelse self.tick(),
            .cancel = self.cancel orelse self.tick(),
        };
    }

    fn toward(from: f32, to: ?f32, share: f32) f32 {
        return from + ((to orelse from) - from) * share;
    }
};

pub fn num(whole: anytype) f32 {
    return @floatFromInt(whole);
}

/// a frame of a blow's body
pub fn blow(arc: SheetStrip.Arc, frame: u8) Body {
    return .{ .blow = .{ .arc = arc, .frame = frame } };
}

test "a film says when it strikes and carries him the whole way" {
    const t = std.testing;
    const film = comptime made: {
        var maker: Maker = .start(0, .{ .degrees = -90, .at = .{ 8, 0 }, .slide = 0 });
        maker.beat(blow(.thrust, 0), 3, .{ .degrees = -100 });
        maker.strike();
        maker.beat(blow(.thrust, 1), 2, .{ .degrees = 0, .how = .line, .ahead = 7 });
        maker.struck();
        maker.say(.lands);
        maker.beat(blow(.thrust, 2), 4, .{});
        break :made maker.film();
    };
    try t.expectEqual(18, film.ticks());
    try t.expectEqual([2]u16{ 6, 4 }, .{ film.from, film.strikes });
    try t.expectEqual(10, film.tick_of(.lands).?);
    try t.expectEqual(-50, film.at(6).pose.degrees);
    try t.expectEqual(0, film.at(99).pose.degrees);
    var gone: f64 = 0;
    for (0..40) |tick| gone += film.step(@intCast(tick));
    try t.expectApproxEqAbs(7, gone, 1e-5);
}
