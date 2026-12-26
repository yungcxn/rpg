//! the cyborg arms' own bands on the sheet, right of the drawn columns and under the drawn rows

// a leaf: the arms' art (Body.zig), the build that lays assets/cyborg/<arm>.png into its band
// (tool/derive/arm_bodies.zig) and the tool that writes the png (zig build px -- bodies) read it;
// a png is its band px for px: facings from the top down right, down, up, `lines` rows of `wide`
// cells each; an arm's poses run along them in the order its art file lists them, a pose never
// broken at a line's end
const std = @import("std");

/// tiles a side: the man in 48 px, his feet at 24, 46
pub const cell = 3;
pub const columns = 16;
/// the whole sheet in tiles; tx and ty are u8
pub const sheet_w = 256;
/// the rows of bands right under the drawn ones, the blade pack after them
pub const rows_under = 18;

const drawn_w = 208;
const drawn_h = 160;

pub const Facing = enum { right, down, up };
pub const facings: u8 = std.enums.values(Facing).len;

/// the swap key cycles them in this order (kb/design/forms.txt cyborg)
pub const Arm = enum {
    saber,
    buster,
    punch,
    staff,
    fangs,
    iron,
    wheel,
    umbrella,
    thrower,
    pipe,
    drill,
    fork,
};

/// tiles; `lines` rows of `wide` cells a facing
pub const Band = struct {
    tx: u8,
    ty: u8,
    lines: u8 = 2,
    wide: u8 = columns,
    // rows from one facing to the next: more than its lines where another band lies between them
    apart: u8 = 2,

    pub fn w(band: Band) usize {
        return @as(usize, band.wide) * cell;
    }

    pub fn h(band: Band) u8 {
        return ((facings - 1) * band.apart + band.lines) * cell;
    }

    /// cells a facing
    pub fn room(band: Band) usize {
        return @as(usize, band.lines) * band.wide;
    }

    /// a spot's cell in the band, in cells
    pub fn at(band: Band, facing: Facing, spot: usize) [2]usize {
        const line = @as(usize, @backingInt(facing)) * band.apart + spot / band.wide;
        return .{ spot % band.wide, line };
    }

    /// the tile a spot's cell starts at on the sheet
    pub fn tile_of(band: Band, facing: Facing, spot: usize) [2]u8 {
        const across, const line = band.at(facing, spot);
        return .{
            band.tx + @as(u8, @intCast(across)) * cell,
            band.ty + @as(u8, @intCast(line)) * cell,
        };
    }

    /// the spot in its facing of the body whose cell starts at these tiles, null: another's cell
    pub fn spot_at(band: Band, tx: u8, ty: u8) ?usize {
        if (tx < band.tx or ty < band.ty) return null;
        const column = (tx - band.tx) / cell;
        const row = (ty - band.ty) / cell;
        if (column >= band.wide or row >= band.apart * facings) return null;
        // a facing's few lines taken off by turns: an arm not known before would be a divide
        var line = row;
        while (line >= band.apart) line -= band.apart;
        return if (line < band.lines) @as(usize, line) * band.wide + column else null;
    }

    /// the spot in a facing where pose `index` starts; past `room`: no room
    pub fn spot_of(band: Band, poses: []const Pose, index: usize) usize {
        var spot: usize = 0;
        for (poses[0 .. index + 1], 0..) |pose, i| {
            const across = spot % band.wide;
            if (across + pose.frames.len > band.wide) spot += band.wide - across;
            if (i < index) spot += pose.frames.len;
        }
        return spot;
    }

    /// every pose has its place in the band
    pub fn fits(band: Band, poses: []const Pose) bool {
        for (poses, 0..) |pose, i| {
            if (pose.frames.len > band.wide) return false;
            if (band.spot_of(poses, i) + pose.frames.len > band.room()) return false;
        }
        return true;
    }
};

pub const bands: std.EnumArray(Arm, Band) = .init(.{
    .buster = beside(0, 3),
    .iron = beside(27, 3),
    .thrower = beside(54, 3),
    .punch = beside(81, 2),
    .fangs = beside(99, 2),
    .pipe = beside(117, 2),
    .fork = beside(135, 2),
    .staff = under(1),
    .wheel = under(2),
    .umbrella = under(3),
    // the change lies between its facings
    .drill = .{ .tx = 0, .ty = drawn_h, .lines = 1 },
    // to the sheet's end: the light, four heavies and their holds
    .saber = .{ .tx = 4 * columns * cell, .ty = drawn_h, .wide = 21 },
});

/// the change into him and back: no arm's (change.zig)
pub const change: Band = .{ .tx = 0, .ty = drawn_h + cell, .lines = 1 };

/// the band of assets/cyborg/<name>.png: an arm's, the change's
pub fn named(name: []const u8) ?Band {
    if (std.mem.eql(u8, name, "change")) return change;
    return bands.get(std.meta.stringToEnum(Arm, name) orelse return null);
}

fn beside(ty: u8, lines: u8) Band {
    return .{ .tx = drawn_w, .ty = ty, .lines = lines, .apart = lines };
}

fn under(place: u8) Band {
    return .{ .tx = place * columns * cell, .ty = drawn_h };
}

/// a pose of the arm's blender group (agent/workfiles/blender/cyborg/arsenal/<group>.py) and which
/// of its frames the game shows
pub const Pose = struct { name: []const u8, frames: []const u8 };

test "bands: on the sheet, no cell in two of them, none over the drawn art or the blade pack" {
    const t = std.testing;
    const all = bands.values ++ [_]Band{change};
    var taken: std.StaticBitSet(@as(usize, sheet_w) * (@as(usize, drawn_h) + rows_under)) = .empty;
    for (all) |band| {
        try t.expect(@as(usize, band.tx) + band.w() <= sheet_w);
        try t.expect(band.apart >= band.lines);
        if (band.tx < drawn_w) try t.expect(band.ty >= drawn_h);
        const end: usize = if (band.ty < drawn_h) drawn_h else drawn_h + rows_under;
        try t.expect(@as(usize, band.ty) + band.h() <= end);
        for (std.enums.values(Facing)) |facing| for (0..band.room()) |spot| {
            const at = band.at(facing, spot);
            const tx = band.tx + at[0] * cell;
            const ty = band.ty + at[1] * cell;
            try t.expectEqual(spot, band.spot_at(@intCast(tx), @intCast(ty)));
            for (ty..ty + cell) |row| for (tx..tx + cell) |column| {
                try t.expect(!taken.isSet(row * sheet_w + column));
                taken.set(row * sheet_w + column);
            };
        };
    }
    try t.expectEqual(null, change.spot_at(bands.get(.drill).tx, bands.get(.drill).ty));
    try t.expectEqual(null, bands.get(.drill).spot_at(change.tx, change.ty));
}

test "spots: poses run on, one that would break starts the next line, too many do not fit" {
    const t = std.testing;
    const ten: Pose = .{ .name = "ten", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 } };
    const six: Pose = .{ .name = "six", .frames = &.{ 0, 1, 2, 3, 4, 5 } };
    const poses = [_]Pose{ ten, six, six, ten };
    const staff = bands.get(.staff);
    for ([_]usize{ 0, 10, 16, 22 }, 0..) |spot, i| {
        try t.expectEqual(spot, staff.spot_of(&poses, i));
    }
    try t.expect(staff.fits(&poses));
    try t.expect(!staff.fits(&(poses ++ .{six})));
    try t.expectEqual([2]usize{ 6, 3 }, staff.at(.down, 22));
    try t.expectEqual(22, staff.spot_at(staff.tx + 6 * cell, staff.ty + 3 * cell));
    try t.expectEqual(null, staff.spot_at(staff.tx - 1, staff.ty));
    const saber = bands.get(.saber);
    try t.expectEqual(20, saber.spot_of(&.{ ten, ten, .{ .name = "one", .frames = &.{0} } }, 2));
    try t.expectEqual(23, saber.spot_at(saber.tx + 2 * cell, saber.ty + cell));
}
