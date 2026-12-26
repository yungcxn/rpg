//! where the zombie's shovel is on every frame of its sheets: its blade, what lies on it, its hairs

// written beside its sheets, assets/zombie/spade_<level>.num.txt, lines a frame, each opens with
// `<move> <facing> <frame>`:
//   blade <over him> <x y> <x y> <high>: its socket, its point, px the point is off the ground
//   heap <over him> <x y> <n>: picture n of what lies on it; none: the blade is in the ground
//   hair <x y> <long>: one hangs from there (the first level)
//   shade ..: its shadow, the renderer casts its own
// tool/spade_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
const tenth = 10;

/// px round his feet, y down
pub const Hair = struct {
    /// tenths
    at: [2]i16,
    long: u8,
};

pub const Heap = struct {
    /// which of a heap's pictures: how the blade lies
    nth: u8,
    over_him: bool,
    /// whole px
    at: [2]i8,

    pub const none = 255;
};

pub const Blade = struct {
    /// tenths
    socket: [2]i16,
    point: [2]i16,
    high: i16,
    over_him: bool,
    heap: Heap,
};

pub const Blob = struct {
    /// the frames of a level begin at `from[level - 1]`
    from: [levels + 1]u16,
    blades: []const Blade,
    /// the hairs of frame n are `hairs[hair_from[n] .. hair_from[n + 1]]`
    hair_from: []const u16,
    hairs: []const Hair,
};

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_spade_places"), null) catch |err|
        @compileError("spade places: " ++ @errorName(err) ++ ", rebuild tool/spade_places.zig");
};

/// frames the shovel has at that level
pub fn count(level: u2) usize {
    return places.from[level] - places.from[level - 1];
}

/// the `nth` frame of a level, in the order of its file
pub fn blade(level: u2, nth: usize) *const Blade {
    return &places.blades[places.from[level - 1] + nth];
}

pub fn hairs(level: u2, nth: usize) []const Hair {
    const frame = places.from[level - 1] + nth;
    return places.hairs[places.hair_from[frame]..places.hair_from[frame + 1]];
}

pub fn of_tenths(tenths: [2]i16) [2]f64 {
    return .{ float(tenths[0]) / tenth, float(tenths[1]) / tenth };
}

fn float(value: i16) f64 {
    return @floatFromInt(value);
}

/// a number of the file as the blob keeps it
pub fn kept(number: f64) i16 {
    return @intFromFloat(@round(number * tenth));
}
