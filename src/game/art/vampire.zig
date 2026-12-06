//! the vampire's cells on the sheet (agent/art/vampire/sheet.txt) and its change's timing

const std = @import("std");

const strip_file = @import("strip.zig");

const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Look = strip_file.Look;
const Beat = strip_file.Beat;
const ticks_of = strip_file.ticks_of;
const beat_at = strip_file.beat_at;
const start_of = strip_file.start_of;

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

fn body(part: Part) Strips {
    const at = part_at(part);
    var out: Strips = undefined;
    for (std.enums.values(Dir)) |d| {
        const block: u8 = switch (d) {
            .down => 0,
            .up => 1,
            .right, .left => 2,
        };
        out.set(d, .{
            .tx = block * facing_tiles + at.tx,
            .ty = band_row,
            .frames = at.frames,
            .flip = d == .left,
            .w = cell_w,
            .h = cell_h,
        });
    }
    return out;
}

pub const look: Look = .{
    .idle = body(.idle),
    .move = body(.move),
    .run = body(.move),
    .roll = body(.move),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 1, 4 },
};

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

pub const morph: Strip = .{
    .tx = 0,
    .ty = change_row,
    .frames = std.enums.values(Frame).len,
    .w = change_w,
    .h = cell_h,
};

pub fn frame_of(b: Beat) Frame {
    return @fromBackingInt(@intCast(b.frame));
}

fn beat(f: Frame, ticks: u8) Beat {
    return .{ .frame = @backingInt(f), .ticks = ticks };
}

// the user's pick C flash flare, slowed to be felt (2026-12-06): curled under the coat, a
// stutter of white, the white body rising into the flare, the coat held wide at its billow,
// folding back through the rise to stand
pub const change_in = [_]Beat{
    beat(.curl, 12),       beat(.deep, 12),      beat(.deep_flash, 3),
    beat(.deep, 2),        beat(.deep_flash, 3), beat(.risen_flash, 4),
    beat(.flare_flash, 4), beat(.flare, 8),      beat(.billow, 10),
    beat(.flare, 4),       beat(.settle, 4),     beat(.risen, 2),
    beat(.stand, 2),
};

// pick A sink: standing, it curls down into the coat through one flash, then the human
pub const change_out = [_]Beat{
    beat(.stand, 8), beat(.curl, 6), beat(.deep_flash, 4), beat(.deep, 12), beat(.curl, 6),
};

test "the change in lasts about 70 ticks and the sink back stays shorter" {
    try std.testing.expectEqual(@as(u32, 70), ticks_of(&change_in));
    try std.testing.expect(ticks_of(&change_out) < ticks_of(&change_in));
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
    for (0..ticks_of(&change_in)) |t| {
        const at = beat_at(&change_in, @intCast(t));
        try std.testing.expect(at == i or at == i + 1);
        const starts: u32 = @intCast(t);
        if (at == i + 1) try std.testing.expectEqual(starts, start_of(&change_in, at));
        i = at;
    }
    try std.testing.expectEqual(change_in.len - 1, beat_at(&change_in, 500));
}

test "the vampire's band stays in rows 136-141, no strip overlaps another, left mirrors right" {
    const strips = [_]Strips{ look.idle, look.move, look.hurt, look.hurt_flash };
    var rects: [strips.len * 3][4]usize = undefined;
    var n: usize = 0;
    for (strips) |group| {
        for ([_]Dir{ .down, .up, .right }) |d| {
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
