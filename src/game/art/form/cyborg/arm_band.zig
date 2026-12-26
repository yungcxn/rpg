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

    pub fn w(band: Band) usize {
        return @as(usize, band.wide) * cell;
    }

    pub fn h(band: Band) u8 {
        return band.lines * facings * cell;
    }

    /// cells a facing
    pub fn room(band: Band) usize {
        return @as(usize, band.lines) * band.wide;
    }

    /// a spot's cell in the band, in cells
    pub fn at(band: Band, facing: Facing, spot: usize) [2]usize {
        const line = @as(usize, @backingInt(facing)) * band.lines + spot / band.wide;
        return .{ spot % band.wide, line };
    }

    /// the spot in its facing of the body whose cell starts at these tiles, null: another's cell
    pub fn spot_at(band: Band, tx: u8, ty: u8) ?usize {
        if (tx < band.tx or ty < band.ty) return null;
        const column = (tx - band.tx) / cell;
        const row = (ty - band.ty) / cell;
        if (column >= band.wide or row >= band.lines * facings) return null;
        // a facing's few lines taken off by turns: an arm not known before would be a divide
        var line = row;
        while (line >= band.lines) line -= band.lines;
        return @as(usize, line) * band.wide + column;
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
    .drill = under(0),
    // to the sheet's end: the light, four heavies and their holds
    .saber = .{ .tx = 4 * columns * cell, .ty = drawn_h, .wide = 21 },
});

fn beside(ty: u8, lines: u8) Band {
    return .{ .tx = drawn_w, .ty = ty, .lines = lines };
}

fn under(place: u8) Band {
    return .{ .tx = place * columns * cell, .ty = drawn_h };
}

/// a pose of the arm's blender group (agent/workfiles/blender/cyborg/arsenal/<group>.py) and which
/// of its frames the game shows
pub const Pose = struct { name: []const u8, frames: []const u8 };

/// the spot in a facing where pose `index` starts; past `room`: no room
pub fn spot_of(arm: Arm, poses: []const Pose, index: usize) usize {
    const wide = bands.get(arm).wide;
    var spot: usize = 0;
    for (poses[0 .. index + 1], 0..) |pose, i| {
        if (spot % wide + pose.frames.len > wide) spot += wide - spot % wide;
        if (i < index) spot += pose.frames.len;
    }
    return spot;
}

/// every pose has its place in the arm's band
pub fn fits(arm: Arm, poses: []const Pose) bool {
    for (poses, 0..) |pose, i| {
        if (pose.frames.len > bands.get(arm).wide) return false;
        if (spot_of(arm, poses, i) + pose.frames.len > bands.get(arm).room()) return false;
    }
    return true;
}

test "bands: on the sheet, none over another, none over the drawn art or the blade pack" {
    const t = std.testing;
    for (std.enums.values(Arm)) |arm| {
        const band = bands.get(arm);
        try t.expect(@as(usize, band.tx) + band.w() <= sheet_w);
        if (band.tx < drawn_w) {
            try t.expect(band.ty >= drawn_h);
            try t.expect(band.ty + band.h() <= drawn_h + rows_under);
        } else try t.expect(band.ty + band.h() <= drawn_h);
        for (std.enums.values(Arm)) |other| {
            if (other == arm) continue;
            const o = bands.get(other);
            const across = band.tx < o.tx + o.w() and o.tx < band.tx + band.w();
            const down = band.ty < o.ty + o.h() and o.ty < band.ty + band.h();
            try t.expect(!(across and down));
        }
    }
}

test "spots: poses run on, one that would break starts the next line, too many do not fit" {
    const t = std.testing;
    const ten: Pose = .{ .name = "ten", .frames = &.{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 } };
    const six: Pose = .{ .name = "six", .frames = &.{ 0, 1, 2, 3, 4, 5 } };
    const poses = [_]Pose{ ten, six, six, ten };
    try t.expectEqual(@as(usize, 0), spot_of(.staff, &poses, 0));
    try t.expectEqual(@as(usize, 10), spot_of(.staff, &poses, 1));
    try t.expectEqual(@as(usize, 16), spot_of(.staff, &poses, 2));
    try t.expectEqual(@as(usize, 22), spot_of(.staff, &poses, 3));
    try t.expect(fits(.staff, &poses));
    try t.expect(!fits(.staff, &(poses ++ .{six})));
    const staff = bands.get(.staff);
    try t.expectEqual([2]usize{ 6, 3 }, staff.at(.down, 22));
    try t.expectEqual(22, staff.spot_at(staff.tx + 6 * cell, staff.ty + 3 * cell));
    try t.expectEqual(null, staff.spot_at(staff.tx - 1, staff.ty));
    const saber = bands.get(.saber);
    try t.expectEqual(20, spot_of(.saber, &.{ ten, ten, .{ .name = "one", .frames = &.{0} } }, 2));
    try t.expectEqual(23, saber.spot_at(saber.tx + 2 * cell, saber.ty + cell));
}
