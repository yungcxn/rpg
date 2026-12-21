//! the vampire's cells on the sheet (agent/workfiles/art/vampire/sheet.txt) and its change's timing

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");

const base_sheet = @import("../base/sheet.zig");

const band_row = 136;
const change_row = band_row + cell_h;
const facing_tiles = 32;
const cell_w = 2;
const cell_h = 3;
const change_w = 3;

const Part = enum { idle, move, hurt, hurt_flash };

fn part_at(part: Part) struct { tx: u8, frames: u8 } {
    return switch (part) {
        .idle => .{ .tx = 0, .frames = 2 },
        .move => .{ .tx = 4, .frames = 6 },
        .hurt => .{ .tx = 16, .frames = 1 },
        .hurt_flash => .{ .tx = 18, .frames = 1 },
    };
}

fn body(part: Part) SheetStrip.Strips {
    const strip = part_at(part);
    return SheetStrip.facings(
        .{ .tx = 0, .ty = 0, .frames = strip.frames, .w = cell_w, .h = cell_h },
        .{
            .{ strip.tx, band_row },
            .{ facing_tiles + strip.tx, band_row },
            .{ 2 * facing_tiles + strip.tx, band_row },
        },
    );
}

pub const look: SheetStrip.Look = .{
    .idle = body(.idle),
    .move = body(.move),
    .run = body(.move),
    .roll = body(.move),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 1, 4 },
};

// the rake chain's strips (Slash&Drink's light taps: right hand, left hand, both down), 4 frames
// each (wind, cut, follow, ready), on the change rows past the change's flashes
const rake_frames = 4;
const rake_tx = 30;
const rake_facing_tiles = rake_frames * cell_w * 3;

fn rake_strip(k: u8) SheetStrip.Strips {
    const tx = rake_tx + k * rake_frames * cell_w;
    return SheetStrip.facings(
        .{ .tx = 0, .ty = 0, .frames = rake_frames, .w = cell_w, .h = cell_h },
        .{
            .{ tx, change_row },
            .{ rake_facing_tiles + tx, change_row },
            .{ 2 * rake_facing_tiles + tx, change_row },
        },
    );
}

pub const rakes = [3]SheetStrip.Strips{ rake_strip(0), rake_strip(1), rake_strip(2) };

// the bite (Slash&Drink's heavy) on its own band, 48 px cells for the leap's reach: coil, leap,
// the two bites, the kick off, the crouch; the mouth while it clings, px in its cell (down, up,
// right), the export's face mark lowered to the lips
const bite_frames = 6;
pub const bite_cell_px = 3 * layout.tile_px;
pub const bite = SheetStrip.facings(
    .{ .tx = 0, .ty = 0, .frames = bite_frames, .w = 3, .h = cell_h },
    .{ .{ 150, 61 }, .{ 168, 61 }, .{ 186, 61 } },
);
pub const bite_mouth = [3][2]u8{ .{ 24, 44 }, .{ 24, 38 }, .{ 37, 42 } };

// the drain (Slash&Drink's heavy hold) on its own band, 48 px cells: the rise, the palm out and
// its pulse, the settle; level 2 lifted, both arms thrown wide (agent/workfiles/art/vampire/
// sheet.txt)
const drain_frames = 4;
const drain_row = 78;
fn drain_strip(level: u8) SheetStrip.Strips {
    const tx = 119 + level * 3 * drain_frames * 3;
    const facing = drain_frames * 3;
    return SheetStrip.facings(
        .{ .tx = 0, .ty = 0, .frames = drain_frames, .w = 3, .h = cell_h },
        .{ .{ tx, drain_row }, .{ tx + facing, drain_row }, .{ tx + 2 * facing, drain_row } },
    );
}
pub const drains = [2]SheetStrip.Strips{ drain_strip(0), drain_strip(1) };
pub const drain_cell_px = 3 * layout.tile_px;

// the drain's level 3 grip in the same cells: the arms thrown wide (held while the threads are
// taut), the fists shut, wrung, the settle
const grip_row = 6;
pub const grip = SheetStrip.facings(
    .{ .tx = 0, .ty = 0, .frames = drain_frames, .w = 3, .h = cell_h },
    .{ .{ 100, grip_row }, .{ 112, grip_row }, .{ 124, grip_row } },
);

// the palms of each drain frame, px in its cell: right hand then left, per level and facing
// (down, up, right; left mirrors right): the export's hand marks less 24, 8 (px raster
// vamp_drain<n>_<facing> cell 48 48)
pub const drain_hands = [2][3][drain_frames][2][2]u8{
    .{
        // down
        .{
            .{ .{ 21, 41 }, .{ 29, 44 } },
            .{ .{ 22, 40 }, .{ 31, 42 } },
            .{ .{ 22, 39 }, .{ 31, 42 } },
            .{ .{ 14, 34 }, .{ 35, 34 } },
        },
        // up
        .{
            .{ .{ 27, 37 }, .{ 19, 42 } },
            .{ .{ 26, 35 }, .{ 17, 43 } },
            .{ .{ 26, 35 }, .{ 17, 43 } },
            .{ .{ 35, 34 }, .{ 14, 34 } },
        },
        // right
        .{
            .{ .{ 31, 40 }, .{ 27, 42 } },
            .{ .{ 33, 38 }, .{ 24, 41 } },
            .{ .{ 33, 38 }, .{ 24, 41 } },
            .{ .{ 25, 37 }, .{ 25, 32 } },
        },
    },
    .{
        // down
        .{
            .{ .{ 22, 37 }, .{ 27, 38 } },
            .{ .{ 22, 33 }, .{ 27, 36 } },
            .{ .{ 22, 31 }, .{ 27, 36 } },
            .{ .{ 14, 34 }, .{ 35, 34 } },
        },
        // up
        .{
            .{ .{ 27, 33 }, .{ 21, 34 } },
            .{ .{ 26, 29 }, .{ 21, 33 } },
            .{ .{ 26, 28 }, .{ 21, 33 } },
            .{ .{ 35, 34 }, .{ 14, 34 } },
        },
        // right
        .{
            .{ .{ 31, 36 }, .{ 31, 35 } },
            .{ .{ 31, 31 }, .{ 32, 34 } },
            .{ .{ 31, 30 }, .{ 31, 34 } },
            .{ .{ 25, 37 }, .{ 25, 32 } },
        },
    },
};

// the hands of each grip frame as the palms above (px raster vamp_grip_<facing> cell 48 48)
pub const grip_hands = [3][drain_frames][2][2]u8{
    // down
    .{
        .{ .{ 23, 31 }, .{ 27, 32 } },
        .{ .{ 21, 39 }, .{ 27, 39 } },
        .{ .{ 21, 39 }, .{ 27, 39 } },
        .{ .{ 14, 34 }, .{ 35, 34 } },
    },
    // up
    .{
        .{ .{ 25, 28 }, .{ 21, 29 } },
        .{ .{ 27, 35 }, .{ 21, 35 } },
        .{ .{ 27, 35 }, .{ 21, 36 } },
        .{ .{ 35, 34 }, .{ 14, 34 } },
    },
    // right
    .{
        .{ .{ 30, 30 }, .{ 30, 30 } },
        .{ .{ 32, 38 }, .{ 32, 37 } },
        .{ .{ 32, 38 }, .{ 31, 37 } },
        .{ .{ 25, 37 }, .{ 25, 32 } },
    },
};

// the hands of each rake frame, px in its cell: right then left, per rake and facing (down, up,
// right; left mirrors right), the marks of agent/workfiles/blender/vampire/game.py's export (px
// raster vamp_rake<n>_<facing> cell 32 48: the # mark hand lines less 32, 8)
pub const rake_hands = [3][3][rake_frames][2][2]u8{
    .{
        // down
        .{
            .{ .{ 15, 29 }, .{ 21, 42 } },
            .{ .{ 13, 43 }, .{ 22, 42 } },
            .{ .{ 12, 43 }, .{ 22, 41 } },
            .{ .{ 13, 41 }, .{ 20, 43 } },
        },
        // up
        .{
            .{ .{ 17, 29 }, .{ 11, 42 } },
            .{ .{ 19, 39 }, .{ 11, 43 } },
            .{ .{ 20, 44 }, .{ 11, 43 } },
            .{ .{ 20, 39 }, .{ 12, 40 } },
        },
        // right
        .{
            .{ .{ 17, 29 }, .{ 17, 41 } },
            .{ .{ 24, 42 }, .{ 14, 41 } },
            .{ .{ 16, 44 }, .{ 14, 41 } },
            .{ .{ 22, 41 }, .{ 21, 40 } },
        },
    },
    .{
        // down
        .{
            .{ .{ 11, 43 }, .{ 17, 31 } },
            .{ .{ 11, 42 }, .{ 19, 44 } },
            .{ .{ 11, 41 }, .{ 20, 43 } },
            .{ .{ 13, 41 }, .{ 20, 43 } },
        },
        // up
        .{
            .{ .{ 21, 43 }, .{ 15, 29 } },
            .{ .{ 22, 43 }, .{ 13, 40 } },
            .{ .{ 22, 43 }, .{ 12, 44 } },
            .{ .{ 20, 39 }, .{ 12, 40 } },
        },
        // right
        .{
            .{ .{ 16, 44 }, .{ 20, 30 } },
            .{ .{ 14, 44 }, .{ 24, 41 } },
            .{ .{ 14, 43 }, .{ 15, 42 } },
            .{ .{ 22, 41 }, .{ 21, 40 } },
        },
    },
    .{
        // down
        .{
            .{ .{ 15, 28 }, .{ 17, 28 } },
            .{ .{ 12, 46 }, .{ 20, 46 } },
            .{ .{ 12, 46 }, .{ 20, 46 } },
            .{ .{ 13, 41 }, .{ 20, 43 } },
        },
        // up
        .{
            .{ .{ 17, 28 }, .{ 15, 28 } },
            .{ .{ 20, 44 }, .{ 12, 44 } },
            .{ .{ 20, 45 }, .{ 12, 45 } },
            .{ .{ 20, 39 }, .{ 12, 40 } },
        },
        // right
        .{
            .{ .{ 16, 28 }, .{ 16, 28 } },
            .{ .{ 21, 46 }, .{ 21, 44 } },
            .{ .{ 18, 46 }, .{ 18, 44 } },
            .{ .{ 22, 41 }, .{ 21, 40 } },
        },
    },
};

// a look frame's eye pixels (px in its cell, as the sheet has them: take c's pink eye, its red
// px beside it) and the point its glows center on (the eyes' middle, facing up the down
// frame's, in a white flash the hurt's)
pub const Face = struct {
    eyes: [2][2]u8 = undefined,
    eye_count: u2 = 0,
    mid: [2]f32,
    back: bool = false,
};

pub const cell_px =
    [2]u8{ cell_w * layout.tile_px, cell_h * layout.tile_px };
const face_rows = [2]u8{ 24, 34 };
// no other vampire pixel is pink
const eye_color = @backingInt(palette.Color.pink);

// read off the sheet where it is drawn (a comptime table cost 1.1 s of every compile)
fn scan(tx: u8) Face {
    var face: Face = .{ .mid = undefined };
    var sum = [2]f32{ 0, 0 };
    rows: for (face_rows[0]..face_rows[1]) |y| for (0..cell_px[0]) |x| {
        const pixel = [2]usize{
            @as(usize, tx) * layout.tile_px + x,
            band_row * layout.tile_px + y,
        };
        if (base_sheet.pixel(pixel[0], pixel[1]) != eye_color) continue;
        face.eyes[face.eye_count] = .{ @intCast(x), @intCast(y) };
        face.eye_count += 1;
        sum = .{ sum[0] + @as(f32, @floatFromInt(x)), sum[1] + @as(f32, @floatFromInt(y)) };
        if (face.eye_count == face.eyes.len) break :rows;
    };

    const count: f32 = @floatFromInt(face.eye_count);
    if (face.eye_count > 0) face.mid = .{ sum[0] / count, sum[1] / count };
    return face;
}

fn part_of(local_tx: u8) ?Part {
    for (std.enums.values(Part)) |part| {
        const part_strip = part_at(part);
        const strip_end = part_strip.tx + part_strip.frames * cell_w;
        if (local_tx < part_strip.tx or local_tx >= strip_end) continue;
        return if ((local_tx - part_strip.tx) % cell_w == 0) part else null;
    }
    return null;
}

// the face of a drawn look cell; null for any other cell (the change, other forms)
pub fn face_of(cell_bits: u32) ?Face {
    const cell: layout.Cell = @bitCast(cell_bits);
    if (cell.ty != band_row or cell.tx >= 3 * facing_tiles) return null;
    const local = cell.tx % facing_tiles;
    const part = part_of(local) orelse return null;
    const up = cell.tx / facing_tiles == 1;
    const flash = part == .hurt_flash;
    const lit = if (flash) part_at(.hurt).tx else local;
    const twin = (if (up) 0 else cell.tx - local) + lit;
    const seen = scan(twin);
    if (seen.eye_count == 0) return null;
    var face: Face = if (up or flash) .{ .mid = undefined } else seen;
    face.mid = seen.mid;
    face.back = up;
    return face;
}

// the change facing down, 48x48: curl, deep curl, risen, flare, billow, settle, stand, then the
// white flashes of the deep curl, the rise and the flare
pub const Frame = enum(u8) {
    curl,
    deep,
    risen,
    flare,
    billow,
    settle,
    stand,
    deep_flash,
    risen_flash,
    flare_flash,
};

pub const morph: SheetStrip = .{
    .tx = 0,
    .ty = change_row,
    .frames = std.enums.values(Frame).len,
    .w = change_w,
    .h = cell_h,
};

pub fn frame_of(b: SheetStrip.Beat) Frame {
    return @fromBackingInt(@intCast(b.frame));
}

fn beat(f: Frame, ticks: u8) SheetStrip.Beat {
    return .{ .frame = @backingInt(f), .ticks = ticks };
}

// the user's pick C flash flare, slowed to be felt (2026-12-06): curled under the coat, a
// stutter of white, the white body rising into the flare, the coat held wide at its billow,
// folding back through the rise to stand
pub const change_in = [_]SheetStrip.Beat{
    beat(.curl, 12),       beat(.deep, 12),      beat(.deep_flash, 3),
    beat(.deep, 2),        beat(.deep_flash, 3), beat(.risen_flash, 4),
    beat(.flare_flash, 4), beat(.flare, 8),      beat(.billow, 10),
    beat(.flare, 4),       beat(.settle, 4),     beat(.risen, 2),
    beat(.stand, 2),
};

// pick A sink: standing, it curls down into the coat through one flash, then the human
pub const change_out = [_]SheetStrip.Beat{
    beat(.stand, 8), beat(.curl, 6), beat(.deep_flash, 4), beat(.deep, 12), beat(.curl, 6),
};

test "the change in lasts about 70 ticks and the sink back stays shorter" {
    try std.testing.expectEqual(@as(u32, 70), SheetStrip.ticks_of(&change_in));
    try std.testing.expect(SheetStrip.ticks_of(&change_out) <
        SheetStrip.ticks_of(&change_in));
    for (change_in ++ change_out) |b| {
        try std.testing.expect(b.frame < morph.frames and b.ticks > 0);
    }
}

test "the sink never flares: back is curl and flash only, ending curled" {
    for (change_out) |b| {
        const f: Frame = @fromBackingInt(@intCast(b.frame));
        try std.testing.expect(f != .flare and f != .billow and f != .flare_flash and f != .risen);
    }
    try std.testing.expectEqual(Frame.curl, frame_of(change_out[change_out.len - 1]));
    try std.testing.expectEqual(Frame.stand, frame_of(change_in[change_in.len - 1]));
}

test "beat_at walks the beats tick by tick and holds the last past the end" {
    var i: usize = 0;
    for (0..SheetStrip.ticks_of(&change_in)) |t| {
        const at = SheetStrip.beat_at(&change_in, @intCast(t));
        try std.testing.expect(at == i or at == i + 1);
        const starts: u32 = @intCast(t);
        if (at == i + 1) try std.testing.expectEqual(
            starts,
            SheetStrip.beat_start(&change_in, at),
        );
        i = at;
    }
    try std.testing.expectEqual(change_in.len - 1, SheetStrip.beat_at(&change_in, 500));
}

test "the vampire's band stays in rows 136-141, no strip overlaps another, left mirrors right" {
    const strips = [_]SheetStrip.Strips{ look.idle, look.move, look.hurt, look.hurt_flash };
    var rects: [strips.len * 3][4]usize = undefined;
    var n: usize = 0;
    for (strips) |group| {
        for ([_]SheetStrip.Dir{ .down, .up, .right }) |d| {
            const s = group.get(d);
            rects[n] = .{ s.tx, s.ty, s.frames * s.w, s.h };
            n += 1;
        }
        const left = group.get(.left);
        try std.testing.expect(left.flip and left.tx == group.get(.right).tx);
    }
    for (rects[0..n], 0..) |a, i| {
        try std.testing.expect(a[0] + a[2] <= 104 and a[1] == band_row);
        for (rects[i + 1 .. n]) |b| {
            try std.testing.expect(a[0] + a[2] <= b[0] or b[0] + b[2] <= a[0]);
        }
    }
    try std.testing.expect(morph.ty + morph.h <= 142 and morph.tx + morph.frames * morph.w <= 104);
    const flashes_end = @backingInt(Frame.deep_flash) * change_w + 3 * change_w;
    var rake_end: usize = flashes_end;
    for (rakes) |group| for ([_]SheetStrip.Dir{ .down, .up, .right }) |d| {
        const s = group.get(d);
        try std.testing.expect(s.ty == change_row and s.tx >= flashes_end);
        rake_end = @max(rake_end, s.tx + s.frames * s.w);
        const left = group.get(.left);
        try std.testing.expect(left.flip and left.tx == group.get(.right).tx);
    };
    try std.testing.expect(rake_end <= 104);
}

test "every look frame facing down or sideways has its pink eyes, the flash none" {
    const t = std.testing;
    const cell = SheetStrip.cell;
    const groups = [_]SheetStrip.Strips{ look.idle, look.move, look.hurt };
    for (groups) |group| for ([_]SheetStrip.Dir{ .down, .right }) |d| {
        const s = group.get(d);
        for (0..s.frames) |f| {
            const face = face_of(cell(s, @intCast(f))).?;
            try t.expectEqual(@as(u2, if (d == .down) 2 else 1), face.eye_count);
        }
    };
    const hurt = face_of(cell(look.hurt.get(.down), 0)).?;
    const flash = face_of(cell(look.hurt_flash.get(.down), 0)).?;
    try t.expectEqual(@as(u2, 0), flash.eye_count);
    try t.expectEqual(hurt.mid, flash.mid);
    const up = face_of(cell(look.idle.get(.up), 1)).?;
    try t.expectEqual(face_of(cell(look.idle.get(.down), 1)).?.mid, up.mid);
    try t.expectEqual(@as(u2, 0), up.eye_count);
    try t.expectEqual(@as(?Face, null), face_of(morph.cell(0)));
    const Cell = layout.Cell;
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 0, .ty = band_row + 1 })));
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 22, .ty = band_row })));
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 1, .ty = band_row })));
}

test "every rake hand lies in its cell, and a rake's hand comes down from its wind to its cut" {
    for (rake_hands, 0..) |facings, rake| for (facings) |frames| {
        for (frames) |hands| for (hands) |hand| {
            try std.testing.expect(hand[0] < cell_px[0] and hand[1] < cell_px[1]);
        };
        const raking: []const usize = switch (rake) {
            0 => &.{0},
            1 => &.{1},
            else => &.{ 0, 1 },
        };
        for (raking) |h| try std.testing.expect(frames[1][h][1] > frames[0][h][1]);
    };
}
