//! how the zombie's candelabra stands on every frame he has it in

// assets/zombie/lamp.num.txt, a line a frame of candle_1 and level of the candelabra:
// `<move> <facing> <frame> lamp <level> <x> <y> <grab> <tilt> <az> <yaw> <free>`, tick for tick the
// same on all three of his bodies; tool/lamp_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
const per_one = 100;

pub const Place = extern struct {
    /// hundredths of a px round his feet as seen: the middle of its claws
    at: [2]i16 = @splat(0),
    /// hundredths of a degree: how far it leans, while it swings by itself the push it gets
    tilt: i16 = 0,
    /// the way it leans, 0 right, 90 toward us
    way: u16 = 0,
    /// how far it is turned on its foot
    yaw: i16 = 0,
    held: bool = false,
    free: bool = false,
};

pub const Blob = struct { frames: []const [levels]Place };

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_lamp_places"), null) catch |err|
        @compileError("lamp places: " ++ @errorName(err) ++ ", rebuild tool/lamp_places.zig");
};

pub fn count() usize {
    return places.frames.len;
}

pub const Told = struct {
    at: [2]f64,
    /// degrees, of a free one the push
    tilt: f64,
    way: f64,
    yaw: f64,
    /// it is drawn to that place, else it is there
    held: bool,
    /// it swings by itself
    free: bool,
};

/// the `nth` frame of his first body, in the order of its file
pub fn told(level: u2, nth: usize) Told {
    const own = &places.frames[nth][level - 1];
    return .{
        .at = .{ in_ones(own.at[0]), in_ones(own.at[1]) },
        .tilt = in_ones(own.tilt),
        .way = @as(f64, @floatFromInt(own.way)) / per_one,
        .yaw = in_ones(own.yaw),
        .held = own.held,
        .free = own.free,
    };
}

fn in_ones(kept_number: i16) f64 {
    return @as(f64, @floatFromInt(kept_number)) / per_one;
}

/// numbers of the file as the blob keeps them
pub fn kept(value: f64) i16 {
    return @intFromFloat(@round(value * per_one));
}

pub fn kept_way(value: f64) u16 {
    return @intFromFloat(@round(value * per_one));
}
