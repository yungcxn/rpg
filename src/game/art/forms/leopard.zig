//! the leopard's cells on the sheet (workfiles art/leopard/*.png, 48x48 cells) and its bound roll

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

pub const band_col = 104;
pub const band_row = 144;
const cell = 3;
const change_row = band_row + 3 * cell;

// one 3 tile row per facing (left mirrors right); the jab and kick end on the idle stance
pub const Part = enum { idle, walk, jab, kick, roll, hurt, hurt_flash };

pub fn frames_of(part: Part) u8 {
    return switch (part) {
        .idle => 2,
        .walk, .jab, .kick => 4,
        .roll => @intCast(std.enums.values(Bound).len),
        .hurt, .hurt_flash => 1,
    };
}

fn first_cell(part: Part) u8 {
    var n: u8 = 0;
    for (std.enums.values(Part)) |p| {
        if (p == part) return n;
        n += frames_of(p);
    }
    unreachable;
}

pub const facing_cells = first_cell(.hurt_flash) + 1;

fn body(part: Part) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const row: u8 = switch (d) {
            .down => 0,
            .up => 1,
            .right, .left => 2,
        };
        out.set(d, .{
            .tx = band_col + first_cell(part) * cell,
            .ty = band_row + row * cell,
            .frames = frames_of(part),
            .flip = d == .left,
            .w = cell,
            .h = cell,
        });
    }
    return out;
}

// the roll on all fours, two bounds: gather, the first bound, down on the paws, the second
// bound (it turns as it pushes off), down again, up into the strike stance
pub const Bound = enum(u8) { gather, first, paws, second, paws_again, stance };

pub const look: EngineSheetStrip.Look = .{
    .idle = body(.idle),
    .move = body(.walk),
    .run = body(.walk),
    .roll = body(.roll),
    .swing = body(.jab),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 0, 2 },
};
pub const jab = body(.jab);
pub const kick = body(.kick);

// the simple change for now (morph-leopard builds the real one): gathered, a white flash, up
pub const morph: EngineSheetStrip = .{
    .tx = band_col,
    .ty = change_row,
    .frames = 3,
    .w = cell,
    .h = cell,
};

test "the leopard's band: cols 104-207, rows 144-159, no strip overlaps, left mirrors right" {
    const parts = std.enums.values(Part);
    var rects: [parts.len * 3 + 1][4]usize = undefined;
    var n: usize = 0;
    for (parts) |p| {
        const group = body(p);
        for ([_]EngineSheetStrip.Dir{ .down, .up, .right }) |d| {
            const s = group.get(d);
            rects[n] = .{ s.tx, s.ty, @as(usize, s.frames) * s.w, s.h };
            n += 1;
        }
        const left = group.get(.left);
        try std.testing.expect(left.flip and left.tx == group.get(.right).tx);
    }
    rects[n] = .{ morph.tx, morph.ty, @as(usize, morph.frames) * morph.w, morph.h };
    n += 1;
    for (rects[0..n], 0..) |a, i| {
        try std.testing.expect(a[0] >= 104 and a[0] + a[2] <= 208);
        try std.testing.expect(a[1] >= 144 and a[1] + a[3] <= 160);
        for (rects[i + 1 .. n]) |b| {
            const apart_x = a[0] + a[2] <= b[0] or b[0] + b[2] <= a[0];
            const apart_y = a[1] + a[3] <= b[1] or b[1] + b[3] <= a[1];
            try std.testing.expect(apart_x or apart_y);
        }
    }
}
