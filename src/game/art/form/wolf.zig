//! the werewolf's cells on the sheet, one set per scariness level

const std = @import("std");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

pub const Cells = struct {
    look: EngineSheetStrip.Look,
    pounce: EngineSheetStrip.Strips,
    howl: EngineSheetStrip.Strips,
    morph: EngineSheetStrip,
};

pub const level_count = 3;
pub const dash_frames = 2;

const Rows = struct { body: u8, pounce: u8, morph: u8 };
const rows = [level_count]Rows{
    .{ .body = 96, .pounce = 99, .morph = 102 },
    .{ .body = 105, .pounce = 108, .morph = 111 },
    .{ .body = 114, .pounce = 117, .morph = 120 },
};

const Part = enum { idle, move, swing, howl, roll, hurt, hurt_flash };

const Facing = struct { base: u8, howl: u8, roll: u8, hurt: u8, howl_w: u8, roll_w: u8 };
const facings = [3]Facing{
    .{ .base = 0, .howl = 20, .roll = 26, .hurt = 30, .howl_w = 3, .roll_w = 2 },
    .{ .base = 34, .howl = 20, .roll = 24, .hurt = 28, .howl_w = 2, .roll_w = 2 },
    .{ .base = 66, .howl = 20, .roll = 24, .hurt = 30, .howl_w = 2, .roll_w = 3 },
};

fn strip_at(facing: Facing, row: u8, part: Part, frames: u8, flip: bool) EngineSheetStrip {
    const tx: u8, const w: u8 = switch (part) {
        .idle => .{ 0, 2 },
        .move => .{ 4, 2 },
        .swing => .{ 12, 2 },
        .howl => .{ facing.howl, facing.howl_w },
        .roll => .{ facing.roll, facing.roll_w },
        .hurt => .{ facing.hurt, 2 },
        .hurt_flash => .{ facing.hurt + 2, 2 },
    };
    return .{
        .tx = facing.base + tx,
        .ty = row,
        .frames = frames,
        .flip = flip,
        .w = w,
        .h = 3,
        .glow = true,
    };
}

fn body(row: u8, part: Part, frames: u8) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const facing = switch (d) {
            .down => facings[0],
            .up => facings[1],
            .right, .left => facings[2],
        };
        out.set(d, strip_at(facing, row, part, frames, d == .left));
    }
    return out;
}

fn pounce_strips(row: u8) EngineSheetStrip.Strips {
    var out: EngineSheetStrip.Strips = undefined;
    for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        const tx: u8 = switch (d) {
            .down => 0,
            .up => 12,
            .right, .left => 24,
        };
        out.set(d, .{
            .tx = tx,
            .ty = row,
            .frames = 3,
            .w = 4,
            .h = 3,
            .glow = true,
            .flip = d == .left,
        });
    }
    return out;
}

fn level_cells(comptime level: usize) Cells {
    const level_rows = rows[level];
    return .{
        .look = .{
            .idle = body(level_rows.body, .idle, 2),
            .move = body(level_rows.body, .move, 4),
            .run = body(level_rows.body, .move, 4),
            .swing = body(level_rows.body, .swing, 4),
            .roll = body(level_rows.body, .roll, dash_frames),
            .hurt = body(level_rows.body, .hurt, 1),
            .hurt_flash = body(level_rows.body, .hurt_flash, 1),
            .steps = .{ 0, 2 },
        },
        .pounce = pounce_strips(level_rows.pounce),
        .howl = body(level_rows.body, .howl, 2),
        .morph = .{ .tx = 0, .ty = level_rows.morph, .frames = 5, .w = 2, .h = 3, .glow = true },
    };
}

fn Level(comptime level: usize) type {
    const cells = level_cells(level);
    return struct {
        pub const look = cells.look;
        pub const pounce = cells.pounce;
        pub const howl = cells.howl;
        pub const morph = cells.morph;
    };
}

pub const level_1 = Level(0);
pub const level_2 = Level(1);
pub const level_3 = Level(2);

pub const levels = [level_count]Cells{ level_cells(0), level_cells(1), level_cells(2) };

pub fn at(scariness: u3) *const Cells {
    return &levels[index(scariness)];
}

pub fn index(scariness: u3) usize {
    return @min(scariness -| 1, level_count - 1);
}

const Rect = struct { tx: usize, ty: usize, w: usize, h: usize };

fn rect_of(strip: EngineSheetStrip) Rect {
    return .{ .tx = strip.tx, .ty = strip.ty, .w = strip.frames * strip.w, .h = strip.h };
}

fn overlaps(a: Rect, b: Rect) bool {
    const across = a.tx < b.tx + b.w and b.tx < a.tx + a.w;
    const along = a.ty < b.ty + b.h and b.ty < a.ty + a.h;
    return across and along;
}

fn all_strips(
    cells: *const Cells,
    out: *std.ArrayList(EngineSheetStrip),
    gpa: std.mem.Allocator,
) !void {
    const looks = [_]EngineSheetStrip.Strips{
        cells.look.idle, cells.look.move,       cells.look.swing, cells.look.roll,
        cells.look.hurt, cells.look.hurt_flash, cells.pounce,     cells.howl,
    };
    const sides = [_]EngineSheetStrip.Dir{ .down, .up, .right };
    for (looks) |group| for (sides) |d| try out.append(gpa, group.get(d));
    try out.append(gpa, cells.morph);
}

test "the pick: scariness 0 and 1 are level 1, 2 and 3 their own, nothing above 3 exists" {
    inline for (0..8) |scariness| {
        const expected: usize = switch (scariness) {
            0, 1 => 0,
            2 => 1,
            else => 2,
        };
        try std.testing.expectEqual(&levels[expected], at(scariness));
    }
}

test "every level has every action with the same frame counts" {
    const first = levels[0];
    for (levels) |cells| for (std.enums.values(EngineSheetStrip.Dir)) |d| {
        inline for (.{ "idle", "move", "run", "swing", "roll", "hurt", "hurt_flash" }) |action| {
            const mine = @field(cells.look, action).get(d);
            const base = @field(first.look, action).get(d);
            try std.testing.expectEqual(base.frames, mine.frames);
            try std.testing.expectEqual(base.w, mine.w);
            try std.testing.expectEqual(base.flip, mine.flip);
        }
        try std.testing.expectEqual(first.pounce.get(d).frames, cells.pounce.get(d).frames);
        try std.testing.expectEqual(first.howl.get(d).frames, cells.howl.get(d).frames);
    };
    for (levels) |cells| try std.testing.expectEqual(first.morph.frames, cells.morph.frames);
}

test "no two levels, actions or facings share a cell" {
    const gpa = std.testing.allocator;
    var found: std.ArrayList(EngineSheetStrip) = .empty;
    defer found.deinit(gpa);
    var owner: std.ArrayList(usize) = .empty;
    defer owner.deinit(gpa);
    for (&levels, 0..) |*cells, level| {
        const before = found.items.len;
        try all_strips(cells, &found, gpa);
        for (before..found.items.len) |_| try owner.append(gpa, level);
    }
    for (found.items, 0..) |a, i| for (found.items[i + 1 ..], i + 1..) |b, j| {
        const same_row = a.tx == b.tx and a.ty == b.ty and a.frames == b.frames;
        if (same_row and owner.items[i] == owner.items[j]) continue;
        try std.testing.expect(!overlaps(rect_of(a), rect_of(b)));
    };
}
