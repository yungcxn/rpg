//! how the numbers of the Shard's frames lie in the build's blob (tool/shard_numbers.zig)

/// the sheets that have numbers, by their place in `Header.sheet` order
pub const sheets = [_][]const u8{ "shard", "shardshape", "shardshape2", "shardshape3" };
pub const name_bytes = 20;

pub const Header = extern struct { stamp: u64, clips: u32, frames: u32, swims: u32, pad: u32 = 0 };

/// a move at one level and facing: `count` frames from `first` on
pub const Clip = extern struct {
    move: [name_bytes]u8,
    sheet: u8,
    level: u8,
    facing: u8,
    count: u8,
    first: u32,
    /// its frames' places among the swims, `none`: the loose scales are not there
    swims: u32,
};
pub const none = @import("std").math.maxInt(u32);

/// what his hand holds in a frame: px round his feet, y down; degrees; a blade of no length: none
pub const Frame = extern struct {
    hand: [2]i8 = .{ 0, 0 },
    angle: i16 = 0,
    /// tenths of a px
    length: u16 = 0,
    /// it strikes
    hot: u8 = 0,
    /// percent of it that is there
    seen: u8 = 0,
    /// px ahead of his feet that are struck, below 0 as he winds up, and to each side of that line
    reach: i8 = 0,
    wide: u8 = 0,
    /// percent: how far a held shape has closed, and how far one that goes still holds
    closes: u8 = whole,
    parts: u8 = whole,
    /// px: it stands on the turf there, `hangs`: in his hand
    stands: i8 = hangs,
    pad: u8 = 0,
};
pub const whole = 100;
pub const hangs = -128;

/// how the loose scales of the last level lie round him, hundredths
pub const Swim = extern struct {
    lean: i16,
    sink: i16,
    drag: i16,
    away: i16,
    hand: [2]i16,
    head: [2]i16,
};
/// in a frame between two that have them: there are none
pub const still: Swim = .{
    .lean = @import("std").math.minInt(i16),
    .sink = 0,
    .drag = 0,
    .away = 0,
    .hand = .{ 0, 0 },
    .head = .{ 0, 0 },
};
