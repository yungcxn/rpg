//! the cyborg's cells on the sheet: one band, three facings, left mirrors right

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const cyborg_band = @import("cyborg_band.zig");

pub const dash_frames = 4;
const cell_w = 2;

const Part = enum { idle, move, dash, hurt, hurt_flash };

fn part_at(part: Part) struct { tx: u8, frames: u8, w: u8 } {
    return switch (part) {
        .idle => .{ .tx = 0, .frames = 2, .w = cell_w },
        .move => .{ .tx = 4, .frames = 6, .w = cell_w },
        .dash => .{ .tx = cyborg_band.dash_tx, .frames = dash_frames, .w = cyborg_band.dash_w },
        .hurt => .{ .tx = 28, .frames = 1, .w = cell_w },
        .hurt_flash => .{ .tx = 30, .frames = 1, .w = cell_w },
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
            .tx = block * cyborg_band.facing_tiles + part_strip.tx,
            .ty = cyborg_band.band_row,
            .frames = part_strip.frames,
            .flip = d == .left,
            .w = part_strip.w,
            .h = cyborg_band.cell_h,
        });
    }
    return out;
}

pub const look: EngineSheetStrip.Look = .{
    .idle = body(.idle),
    .move = body(.move),
    .run = body(.move),
    .roll = body(.dash),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = body(.hurt_flash),
    .steps = .{ 1, 4 },
};

pub const morph: EngineSheetStrip = .{
    .tx = 96,
    .ty = cyborg_band.band_row,
    .frames = 4,
    .w = cell_w,
    .h = cyborg_band.cell_h,
};

// the dash's afterimages: the lean as a sky to blue to purple dither ramp along the trail, ink
// kept, thinner with age; baked below the band by tools/derive/afterimages.zig
pub const afterimage_w = cyborg_band.dash_w;

pub fn afterimage(dir: EngineSheetStrip.Dir, age: usize) u32 {
    const block: u8 = switch (dir) {
        .down => 0,
        .up => 1,
        .right, .left => 2,
    };
    const tint: u8 = @intCast(@min(age, cyborg_band.afterimage_ages - 1));
    const tx = (tint * 3 + block) * afterimage_w;
    const cell: engine_shaders_layout.Cell = .{
        .tx = tx,
        .ty = cyborg_band.afterimage_row,
        .flip = dir == .left,
    };
    return @bitCast(cell);
}

test "afterimages: each age and facing has its own cell under the band, left mirrors right" {
    var seen: [cyborg_band.afterimage_ages * 3]bool = @splat(false);
    for (0..cyborg_band.afterimage_ages) |age| for ([_]EngineSheetStrip.Dir{
        .down,
        .up,
        .right,
    }) |d| {
        const cell: engine_shaders_layout.Cell = @bitCast(afterimage(d, age));
        const end = cyborg_band.afterimage_ages * 3 * afterimage_w;
        try std.testing.expect(cell.ty == cyborg_band.afterimage_row);
        try std.testing.expect(cell.tx + afterimage_w <= end);
        try std.testing.expect(cell.tx % afterimage_w == 0 and !cell.flip);
        seen[cell.tx / afterimage_w] = true;
        const left: engine_shaders_layout.Cell = @bitCast(afterimage(.left, age));
        try std.testing.expect(
            left.flip and left.tx == @as(
                engine_shaders_layout.Cell,
                @bitCast(afterimage(.right, age)),
            ).tx,
        );
    };
    for (seen) |filled| try std.testing.expect(filled);
}

test "the cyborg's band stays inside the sheet's free rows and no strip overlaps another" {
    const strips = [_]EngineSheetStrip.Strips{
        look.idle,
        look.move,
        look.roll,
        look.hurt,
        look.hurt_flash,
    };
    var rects: [strips.len * 3 + 1][4]usize = undefined;
    var n: usize = 0;
    for (strips) |group| for ([_]EngineSheetStrip.Dir{ .down, .up, .right }) |d| {
        const s = group.get(d);
        rects[n] = .{ s.tx, s.ty, s.frames * s.w, s.h };
        n += 1;
    };
    rects[n] = .{ morph.tx, morph.ty, morph.frames * morph.w, morph.h };
    n += 1;
    for (rects[0..n], 0..) |a, i| {
        try std.testing.expect(a[0] + a[2] <= 104);
        try std.testing.expect(a[1] == cyborg_band.band_row and a[3] == cyborg_band.cell_h);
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
