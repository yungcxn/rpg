//! the vampire's cells on the sheet (agent/workfiles/art/vampire/sheet.txt) and its change's timing

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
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

fn body(part: Part) EngineSheetStrip.Strips {
    const part_strip = part_at(part);
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const block: u8 = switch (d) {
            .down => 0,
            .up => 1,
            .right, .left => 2,
        };
        out.set(d, .{
            .tx = block * facing_tiles + part_strip.tx,
            .ty = band_row,
            .frames = part_strip.frames,
            .flip = d == .left,
            .w = cell_w,
            .h = cell_h,
        });
    }
    return out;
}

pub const look: EngineSheetStrip.Look = .{
    .idle = body(.idle),
    .move = body(.move),
    .run = body(.move),
    .roll = body(.move),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 1, 4 },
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
    [2]u8{ cell_w * engine_shaders_layout.tile_px, cell_h * engine_shaders_layout.tile_px };
// the face's rows in the cell
const face_rows = [2]u8{ 24, 34 };
// no other vampire pixel is pink
const eye_color = @backingInt(palette.Color.pink);

// read off the sheet where it is drawn (a comptime table cost 1.1 s of every compile)
fn scan(tx: u8) Face {
    var face: Face = .{ .mid = undefined };
    var sum = [2]f32{ 0, 0 };
    rows: for (face_rows[0]..face_rows[1]) |y| for (0..cell_px[0]) |x| {
        const pixel = [2]usize{
            @as(usize, tx) * engine_shaders_layout.tile_px + x,
            band_row * engine_shaders_layout.tile_px + y,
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
    const cell: engine_shaders_layout.Cell = @bitCast(cell_bits);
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

pub const morph: EngineSheetStrip = .{
    .tx = 0,
    .ty = change_row,
    .frames = std.enums.values(Frame).len,
    .w = change_w,
    .h = cell_h,
};

pub fn frame_of(b: EngineSheetStrip.Beat) Frame {
    return @fromBackingInt(@intCast(b.frame));
}

fn beat(f: Frame, ticks: u8) EngineSheetStrip.Beat {
    return .{ .frame = @backingInt(f), .ticks = ticks };
}

// the user's pick C flash flare, slowed to be felt (2026-12-06): curled under the coat, a
// stutter of white, the white body rising into the flare, the coat held wide at its billow,
// folding back through the rise to stand
pub const change_in = [_]EngineSheetStrip.Beat{
    beat(.curl, 12),       beat(.deep, 12),      beat(.deep_flash, 3),
    beat(.deep, 2),        beat(.deep_flash, 3), beat(.risen_flash, 4),
    beat(.flare_flash, 4), beat(.flare, 8),      beat(.billow, 10),
    beat(.flare, 4),       beat(.settle, 4),     beat(.risen, 2),
    beat(.stand, 2),
};

// pick A sink: standing, it curls down into the coat through one flash, then the human
pub const change_out = [_]EngineSheetStrip.Beat{
    beat(.stand, 8), beat(.curl, 6), beat(.deep_flash, 4), beat(.deep, 12), beat(.curl, 6),
};

test "the change in lasts about 70 ticks and the sink back stays shorter" {
    try std.testing.expectEqual(@as(u32, 70), EngineSheetStrip.ticks_of(&change_in));
    try std.testing.expect(EngineSheetStrip.ticks_of(&change_out) <
        EngineSheetStrip.ticks_of(&change_in));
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
    for (0..EngineSheetStrip.ticks_of(&change_in)) |t| {
        const at = EngineSheetStrip.beat_at(&change_in, @intCast(t));
        try std.testing.expect(at == i or at == i + 1);
        const starts: u32 = @intCast(t);
        if (at == i + 1) try std.testing.expectEqual(
            starts,
            EngineSheetStrip.start_of(&change_in, at),
        );
        i = at;
    }
    try std.testing.expectEqual(change_in.len - 1, EngineSheetStrip.beat_at(&change_in, 500));
}

test "the vampire's band stays in rows 136-141, no strip overlaps another, left mirrors right" {
    const strips = [_]EngineSheetStrip.Strips{ look.idle, look.move, look.hurt, look.hurt_flash };
    var rects: [strips.len * 3][4]usize = undefined;
    var n: usize = 0;
    for (strips) |group| {
        for ([_]EngineSheetStrip.Dir{ .down, .up, .right }) |d| {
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
}

test "every look frame facing down or sideways has its pink eyes, the flash none" {
    const t = std.testing;
    const cell = EngineSheetStrip.cell;
    const groups = [_]EngineSheetStrip.Strips{ look.idle, look.move, look.hurt };
    for (groups) |group| for ([_]EngineSheetStrip.Dir{ .down, .right }) |d| {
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
    const Cell = engine_shaders_layout.Cell;
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 0, .ty = band_row + 1 })));
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 22, .ty = band_row })));
    try t.expectEqual(@as(?Face, null), face_of(@bitCast(Cell{ .tx = 1, .ty = band_row })));
}
