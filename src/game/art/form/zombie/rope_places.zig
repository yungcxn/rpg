//! where the plough's rope leaves the zombie's shoulder on every frame he pulls it in

// assets/zombie/rope.num.txt, a line a frame of plough_1:
// `<move> <facing> <frame> rope <x> <y> <held> <ax> <ay> <bx> <by>`, tick for tick the same on all
// three of his bodies; tool/rope_places.zig bakes them
const blob = @import("blob");

const per_one = 100;

/// hundredths of a px round his feet as seen
pub const Place = extern struct {
    /// where it goes back to the plough from
    at: [2]i16,
    /// it lies over him from there into his fist
    over: [2]i16,
    fist: [2]i16,
    held: bool,
};

pub const Blob = struct { frames: []const Place };

const places: Blob = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_rope_places"), null) catch |err|
        @compileError("rope places: " ++ @errorName(err) ++ ", rebuild tool/rope_places.zig");
};

pub fn count() usize {
    return places.frames.len;
}

pub const Told = struct {
    at: [2]f64,
    over: [2]f64,
    fist: [2]f64,
    /// his fist has it, else it only lies on his back
    held: bool,
};

/// the `nth` frame of his first body, in the order of its file
pub fn told(nth: usize) Told {
    const own = &places.frames[nth];
    return .{
        .at = in_ones(own.at),
        .over = in_ones(own.over),
        .fist = in_ones(own.fist),
        .held = own.held,
    };
}

fn in_ones(kept_at: [2]i16) [2]f64 {
    return .{
        @as(f64, @floatFromInt(kept_at[0])) / per_one,
        @as(f64, @floatFromInt(kept_at[1])) / per_one,
    };
}

/// a number of the file as the blob keeps it
pub fn kept(value: f64) i16 {
    return @intFromFloat(@round(value * per_one));
}
