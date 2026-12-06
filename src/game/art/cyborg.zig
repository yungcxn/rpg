//! the cyborg's cells on the sheet: one band, three facings, left mirrors right

const std = @import("std");

const strip_file = @import("strip.zig");

const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Look = strip_file.Look;
const Cell = @import("engine").Renderer.Cell;

pub const dash_frames = 4;
const band_row = 26;
const facing_tiles = 32;
const cell_w = 2;
const cell_h = 3;
const dash_w = 3;

const Part = enum { idle, move, dash, hurt, hurt_flash };

fn part_at(part: Part) struct { tx: u8, frames: u8, w: u8 } {
    return switch (part) {
        .idle => .{ .tx = 0, .frames = 2, .w = cell_w },
        .move => .{ .tx = 4, .frames = 6, .w = cell_w },
        .dash => .{ .tx = 16, .frames = dash_frames, .w = dash_w },
        .hurt => .{ .tx = 28, .frames = 1, .w = cell_w },
        .hurt_flash => .{ .tx = 30, .frames = 1, .w = cell_w },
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
            .w = at.w,
            .h = cell_h,
        });
    }
    return out;
}

pub const look: Look = .{
    .idle = body(.idle),
    .move = body(.move),
    .run = body(.move),
    .roll = body(.dash),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 1, 4 },
};

pub const morph: Strip = .{ .tx = 96, .ty = band_row, .frames = 4, .w = cell_w, .h = cell_h };

// the dash's afterimages as picked: the lean as one color silhouette, ink kept, dithered thinner
// with age (sky, blue, purple, navy), baked by agent/art/cyborg/afterimages.py below the band
pub const afterimage_w = dash_w;
const afterimage_row = band_row + cell_h;
const afterimage_tints = 4;
const tint_by_age = [_]u8{ 0, 0, 1, 2, 3 };

pub fn afterimage(d: Dir, age: usize) u32 {
    const block: u8 = switch (d) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const tint = tint_by_age[@min(age, tint_by_age.len - 1)];
    const tx = (tint * 3 + block) * afterimage_w;
    return @bitCast(Cell{ .tx = tx, .ty = afterimage_row, .flip = d == .left });
}

test "afterimages: each age and facing has its own cell under the band, left mirrors right" {
    var seen: [afterimage_tints * 3]bool = @splat(false);
    for (0..tint_by_age.len) |age| for ([_]Dir{ .down, .up, .right }) |d| {
        const c: Cell = @bitCast(afterimage(d, age));
        try std.testing.expect(c.ty == afterimage_row and c.tx + afterimage_w <= 36);
        try std.testing.expect(c.tx % afterimage_w == 0 and !c.flip);
        seen[c.tx / afterimage_w] = true;
        const l: Cell = @bitCast(afterimage(.left, age));
        try std.testing.expect(l.flip and l.tx == @as(Cell, @bitCast(afterimage(.right, age))).tx);
    };
    for (seen) |s| try std.testing.expect(s);
}

test "the cyborg's band stays inside the sheet's free rows and no strip overlaps another" {
    const strips = [_]Strips{ look.idle, look.move, look.roll, look.hurt, look.hurt_flash };
    var rects: [strips.len * 3 + 1][4]usize = undefined;
    var n: usize = 0;
    for (strips) |group| for ([_]Dir{ .down, .up, .right }) |d| {
        const s = group.get(d);
        rects[n] = .{ s.tx, s.ty, s.frames * s.w, s.h };
        n += 1;
    };
    rects[n] = .{ morph.tx, morph.ty, morph.frames * morph.w, morph.h };
    n += 1;
    for (rects[0..n], 0..) |a, i| {
        try std.testing.expect(a[0] + a[2] <= 104 and a[1] == band_row and a[3] == cell_h);
        for (rects[i + 1 .. n]) |b| {
            try std.testing.expect(a[0] + a[2] <= b[0] or b[0] + b[2] <= a[0]);
        }
    }
}

test "left mirrors right and every facing has the same frame counts" {
    inline for (.{ "idle", "move", "run", "roll", "hurt", "hurt_flash" }) |action| {
        const strips = @field(look, action);
        try std.testing.expectEqual(strips.get(.down).frames, strips.get(.up).frames);
        try std.testing.expectEqual(strips.get(.down).frames, strips.get(.right).frames);
        try std.testing.expect(strips.get(.left).flip and !strips.get(.right).flip);
        try std.testing.expectEqual(strips.get(.right).tx, strips.get(.left).tx);
    }
}
