//! where the zombie's old screen is on every frame of its sheets: its glass, its cable, its foot

// written beside its sheets, assets/zombie/tube_<level>.num.txt, lines a frame, each opens with
// `<move> <facing> <frame>`:
//   over <1: before him>
//   glass <x y> <x y> <x y>: its middle, a px up it, a px across it; none: it looks away
//   mid <x y> <low>: the middle of its glass, seen or not, px it is over the ground
//   plug <x y> <high>: where the cable goes in
//   shade <x y> ..: the ground it is over
//   looks <x y>: the way on the ground its glass looks
// tool/tube_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
const per_one = 100;

/// hundredths of a px round his feet, y down
pub const Set = extern struct {
    over_him: bool = false,
    seen: bool = false,
    glass: [6]i16 = @splat(0),
    middle: [2]i16 = @splat(0),
    low: i16 = 0,
    plug: [2]i16 = @splat(0),
    plug_high: i16 = 0,
    looks: [2]i16 = @splat(0),
    foot: [2]i16 = @splat(0),
};

pub const Blob = struct {
    /// the frames of a level begin at `from[level - 1]`
    from: [levels + 1]u16,
    sets: []const Set,
};

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_tube_places"), null) catch |err|
        @compileError("tube places: " ++ @errorName(err) ++ ", rebuild tool/tube_places.zig");
};

/// frames it has at that level
pub fn count(level: u2) usize {
    return places.from[level] - places.from[level - 1];
}

/// the `nth` frame of a level, in the order of its file
pub fn set(level: u2, nth: usize) *const Set {
    return &places.sets[places.from[level - 1] + nth];
}

pub fn in_px(comptime n: usize, own: [n]i16) [n]f64 {
    var out: [n]f64 = undefined;
    for (&out, own) |*px, number| px.* = @as(f64, @floatFromInt(number)) / per_one;
    return out;
}

/// a number of the file as the blob keeps it
pub fn kept(number: f64) i16 {
    return @intFromFloat(@round(number * per_one));
}
