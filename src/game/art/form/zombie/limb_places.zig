//! where the joints of the zombie's own arm are on every frame he holds it in

// written beside its sheets, assets/zombie/limb_<level>.num.txt, a line a frame:
// `<move> <facing> <frame> limb <over 0|1> <degrees> <side> <open> <x,y,up> ..`, the joints from
// where his hand is; tool/limb_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
const joints_most = 5;
const per_one = 100;
const per_degree = 10;

pub const Held = struct {
    /// before him, not behind
    over_him: bool,
    /// its thumb is to the right
    to_right: bool,
    /// the first `joints` of `places` are its own
    joints: u8,
    /// hundredths, how far its fingers are open
    open: u8,
    /// tenths of a degree, where its hand points
    degrees: i16,
    /// hundredths of a px: x, y toward us, px up
    places: [joints_most][3]i16,
};

pub const Blob = struct {
    /// the frames of a level begin at `from[level - 1]`
    from: [levels + 1]u16,
    held: []const Held,
};

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_limb_places"), null) catch |err|
        @compileError("limb places: " ++ @errorName(err) ++ ", rebuild tool/limb_places.zig");
};

/// frames it has at that level
pub fn count(level: u2) usize {
    return places.from[level] - places.from[level - 1];
}

/// the `nth` frame of a level, in the order of its file
pub fn held(level: u2, nth: usize) *const Held {
    return &places.held[places.from[level - 1] + nth];
}

pub fn place(own: *const Held, nth: usize) [3]f64 {
    var out: [3]f64 = undefined;
    for (&out, own.places[nth]) |*px, number| px.* = @as(f64, @floatFromInt(number)) / per_one;
    return out;
}

pub fn degrees(own: *const Held) f64 {
    return @as(f64, @floatFromInt(own.degrees)) / per_degree;
}

pub fn open(own: *const Held) f64 {
    return @as(f64, @floatFromInt(own.open)) / per_one;
}

/// numbers of the file as the blob keeps them
pub fn kept(number: f64) i16 {
    return @intFromFloat(@round(number * per_one));
}

pub fn kept_degrees(number: f64) i16 {
    return @intFromFloat(@round(number * per_degree));
}
