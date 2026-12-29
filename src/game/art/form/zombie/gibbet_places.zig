//! where the post of the zombie's gallows is on every frame he has it in, and which picture it is

// assets/zombie/gibbet.num.txt, a line a frame of gallows_1 and level of the gallows:
// `<move> <facing> <frame> post <level> <ang> <yaw> <hold> <x> <y> <z> <reel> <sag> <way>`, the
// moves a level has for itself hold only that one; post_<level>.num.txt says from which step of
// its lean the pictures of a way begin; tool/gibbet_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
/// the ways its arm points, of 10 degrees: 0 right, 9 toward us
pub const ways = 36;
const per_one = 100;
const per_reel = 1000;

pub const Post = extern struct {
    /// hundredths of a degree: how upright it is, where its arm points
    upright: i16 = 0,
    points: u16 = 0,
    /// hundredths of a px: how far up it the place he holds is, and that place round his feet,
    /// y on the ground as it is, z up
    hold: i16 = 0,
    at: [3]i16 = @splat(0),
    /// thousandths: how much of the rope is out
    reel: i16 = 0,
    /// hundredths: how much it gives under who hangs there
    sag: i16 = 0,
    /// 1 before him, -1 behind, 0 as it lies
    side: i16 = 0,
};

pub const Blob = struct {
    frames: []const [levels]Post,
    /// the first step a way has a picture of
    from: [levels][ways]i8,
};

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_gibbet_places"), null) catch |err|
        @compileError("gibbet places: " ++ @errorName(err) ++ ", rebuild tool/gibbet_places.zig");
};

pub fn count() usize {
    return places.frames.len;
}

/// the post in numbers
pub const Stands = struct {
    /// degrees
    upright: f64,
    points: f64,
    hold: f64,
    at: [3]f64,
    reel: f64,
    sag: f64,
    side: i2,
};

/// the `nth` frame of his first body, in the order of its file
pub fn stands(level: u2, nth: usize) Stands {
    const own = &places.frames[nth][level - 1];
    var at: [3]f64 = undefined;
    for (&at, own.at) |*px, kept_px| px.* = in_ones(kept_px, per_one);
    return .{
        .upright = in_ones(own.upright, per_one),
        .points = @as(f64, @floatFromInt(own.points)) / per_one,
        .hold = in_ones(own.hold, per_one),
        .at = at,
        .reel = in_ones(own.reel, per_reel),
        .sag = in_ones(own.sag, per_one),
        .side = @intCast(own.side),
    };
}

fn in_ones(kept_number: i16, comptime per: comptime_int) f64 {
    return @as(f64, @floatFromInt(kept_number)) / per;
}

/// the first step of its lean a way has a picture of
pub fn first_step(level: u2, way: usize) i8 {
    return places.from[level - 1][way];
}

/// numbers of the file as the blob keeps them
pub fn kept(value: f64) i16 {
    return @intFromFloat(@round(value * per_one));
}

pub fn kept_reel(value: f64) i16 {
    return @intFromFloat(@round(value * per_reel));
}

pub fn kept_points(value: f64) u16 {
    return @intFromFloat(@round(value * per_one));
}
