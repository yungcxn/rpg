//! where the zombie's door is on every frame of its sheets: the side of it that is seen, its fires

// written beside its sheets, assets/zombie/doorslab_<level>.num.txt, lines a frame, each opens
// with `<move> <facing> <frame>`:
//   face <front> <x y> <along x y> <across x y> <over him>: the dents are laid by it
//   shade <x y> * 4: the corners of its shadow, the renderer casts its own
//   fire <x y> <high> <on the seen side> <over him>: a tongue on it (the last level)
// and doorfx_3.num.txt: fire <x y> <high> [<first and last frame>], of what it leaves burning;
// tool/door_places.zig bakes them
const blob = @import("blob");

pub const levels = 3;
/// the door's own sheets, and what the last level leaves burning
pub const sheets = levels + 1;
const tenth = 10;
const fine = 10_000;

/// px round his feet, y down
pub const Fire = extern struct {
    /// tenths
    at: [2]i16,
    high: u8,
    /// on the side of it that is seen
    seen: bool,
    over_him: bool,
    /// frames of the mark it burns on
    from: u8,
    to: u8,
    /// no gap at its end: tool/blob.zig reads the list whole
    spare: u8 = 0,
};

pub const Slab = extern struct {
    /// hundredths
    at: [2]i16,
    /// ten thousandths
    along: [2]i16,
    across: [2]i16,
    front: bool,
    over_him: bool,
};

pub const Blob = struct {
    /// the frames of a sheet begin at `from[sheet]`
    from: [sheets + 1]u16,
    slabs: []const Slab,
    /// the fires of frame n are `fires[fire_from[n] .. fire_from[n + 1]]`
    fire_from: []const u16,
    fires: []const Fire,
};

const places: Blob = blk: {
    @setEvalBranchQuota(4_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_door_places"), null) catch |err|
        @compileError("door places: " ++ @errorName(err) ++ ", rebuild tool/door_places.zig");
};

/// frames the door has at that level
pub fn count(level: u2) usize {
    return places.from[level] - places.from[level - 1];
}

/// the `nth` frame of a level, in the order of its file
pub fn slab(level: u2, nth: usize) *const Slab {
    return &places.slabs[places.from[level - 1] + nth];
}

pub fn fires(level: u2, nth: usize) []const Fire {
    return fires_of(places.from[level - 1] + nth);
}

/// on the `nth` frame of what the last level leaves
pub fn left_fires(nth: usize) []const Fire {
    return fires_of(places.from[levels] + nth);
}

fn fires_of(frame: usize) []const Fire {
    if (frame + 1 >= places.fire_from.len) return &.{};
    return places.fires[places.fire_from[frame]..places.fire_from[frame + 1]];
}

pub fn in_px(hundredths: [2]i16) [2]f64 {
    return .{ float(hundredths[0]) / 100, float(hundredths[1]) / 100 };
}
pub fn in_ones(ways: [2]i16) [2]f64 {
    return .{ float(ways[0]) / fine, float(ways[1]) / fine };
}
pub fn of_tenths(tenths: [2]i16) [2]f64 {
    return .{ float(tenths[0]) / tenth, float(tenths[1]) / tenth };
}

fn float(value: i16) f64 {
    return @floatFromInt(value);
}

/// a number of the file as the blob keeps it, so many of it to one
pub fn kept(number: f64, to_one: f64) i16 {
    return @intFromFloat(@round(number * to_one));
}
