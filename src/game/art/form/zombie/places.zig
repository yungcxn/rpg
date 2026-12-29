//! where the sword goes through the zombie on every frame: the numbers sunk_sword.zig draws by

// written beside his sheets as assets/zombie/<sheet>_<level>.num.txt, a line a frame:
// `<move> <facing> <frame> x y lean turn high dug notch stood sheer`;
// tool/sword_places.zig bakes them
const std = @import("std");
const blob = @import("blob");

pub const levels = 3;
/// the sheets that have them
pub const Sheet = enum {
    him,
    sword,
    door,
    shovel,
    telly,
    arm,
    irons,
    gallows,
    candle,
    plough,
    box,
};
pub const sheets = std.enums.values(Sheet).len;
pub const numbers = 9;
const per_one = 100;

/// hundredths, the frames of every sheet and level in one list
pub const Blob = struct {
    /// the frames of a sheet's level begin at `from[sheet * levels + level - 1]`
    from: [sheets * levels + 1]u16,
    rows: []const [numbers]i16,
};

const places: Blob = blk: {
    @setEvalBranchQuota(1_000_000);
    break :blk blob.read(Blob, @embedFile("zombie_sword_places"), null) catch |err|
        @compileError("sword places: " ++ @errorName(err) ++ ", rebuild tool/sword_places.zig");
};

pub const Row = struct {
    /// px round his feet, y down
    at: [2]f64,
    /// degrees
    lean: f64,
    turn: f64,
    /// px down to the grass
    high: f64,
    dug: bool,
    notch: f64,
    stood: f64,
    sheer: f64,
};

/// frames the sheet has at that level
pub fn count(sheet: Sheet, level: u2) usize {
    const at = place(sheet, level);
    return places.from[at + 1] - places.from[at];
}

/// the `nth` frame of a sheet's level, in the order of its file
pub fn row(sheet: Sheet, level: u2, nth: usize) Row {
    const own = places.rows[places.from[place(sheet, level)] + nth];
    return .{
        .at = .{ in_ones(own[0]), in_ones(own[1]) },
        .lean = in_ones(own[2]),
        .turn = in_ones(own[3]),
        .high = in_ones(own[4]),
        .dug = own[5] != 0,
        .notch = in_ones(own[6]),
        .stood = in_ones(own[7]),
        .sheer = in_ones(own[8]),
    };
}

fn place(sheet: Sheet, level: u2) usize {
    return @as(usize, @backingInt(sheet)) * levels + level - 1;
}

fn in_ones(hundredths: i16) f64 {
    return @as(f64, @floatFromInt(hundredths)) / per_one;
}

/// a number of the file as the blob keeps it
pub fn kept(number: f64) i16 {
    return @intFromFloat(@round(number * per_one));
}
