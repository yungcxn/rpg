//! the vampire's moves as strips of his own pngs, their place on the sheet, his change's timing

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");

const base_sheet = @import("../base/sheet.zig");
const vampire_pack = @import("vampire/pack.zig");

pub const Move = vampire_pack.Move;
pub const Marks = vampire_pack.Marks;
pub const levels = vampire_pack.levels;
/// a cell his marks count their px in, its middle the body's, its bottom the body's
pub const cell_px = vampire_pack.cell * layout.tile_px;

/// a move's strip in the tiles of his pngs, the same at every level: never drawn as it is,
/// `on_sheet` finds each of its cells
pub fn body(move: Move) SheetStrip.Strips {
    return part(move, 0, vampire_pack.drawn(move));
}

fn part(move: Move, first: u8, frames: u8) SheetStrip.Strips {
    const cell = vampire_pack.cell;
    var places: [vampire_pack.facings][2]u8 = undefined;
    for (&places, std.enums.values(vampire_pack.Facing)) |*place, facing| {
        const seen = if (vampire_pack.faces(move, facing)) facing else .down;
        place.* = .{ first * cell, @intCast(vampire_pack.row(move, seen) * cell) };
    }
    return SheetStrip.facings(
        .{ .tx = 0, .ty = 0, .frames = frames, .w = cell, .h = cell },
        places,
    );
}

/// a drawn frame on the sheet: `w` x `h` tiles, its bottom middle the cell's
pub const Placed = struct {
    cell: u32,
    w: u8,
    pub const h = vampire_pack.box_h;
};

/// where the build laid the frame `source` names (a cell of a `body` strip) at a level (0 the
/// first), in his coat as it is by day
pub fn on_sheet(level: usize, source: u32) Placed {
    var cell: layout.Cell = @bitCast(source);
    const row = cell.ty / vampire_pack.cell;
    const spot = vampire_pack.table.spots[level][row][cell.tx / vampire_pack.cell];
    std.debug.assert(spot.w > 0);
    cell.tx = spot.tx;
    cell.ty = spot.ty;
    cell.ticks = layout.mix_whole;
    return .{ .cell = @bitCast(cell), .w = spot.w };
}

/// the marks of a `body` strip's frame, the same at every level
pub fn marks(strip: SheetStrip, frame: u32) *const Marks {
    const row = strip.ty / vampire_pack.cell;
    return &vampire_pack.table.marks[row][strip.tx / vampire_pack.cell + frame];
}

pub const look: SheetStrip.Look = .{
    .idle = body(.idle),
    .move = body(.walk),
    .run = body(.walk),
    .roll = body(.walk),
    .swing = body(.idle),
    .hurt = body(.hurt),
    .hurt_flash = part(.hurt, 1, 1),
    .steps = .{ 1, 4 },
};

// the change facing down: curl, deep curl, risen, flare, billow, settle, stand, then the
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

/// the change's strip, a frame a `Frame`
pub fn morph() SheetStrip {
    return part(.change, 0, vampire_pack.frames(.change)).get(.down);
}

comptime {
    std.debug.assert(std.enums.values(Frame).len == vampire_pack.frames(.change));
}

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
        try std.testing.expect(b.frame < morph().frames and b.ticks > 0);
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

test "every frame of every level has art on the sheet, his eyes where they show" {
    const t = std.testing;
    const pink = @backingInt(palette.Color.pink);
    for (0..levels) |level| for (std.enums.values(Move)) |move| {
        for ([_]SheetStrip.Dir{ .down, .up, .right }, [_]usize{ 2, 0, 1 }) |dir, eyes| {
            const strip = body(move).get(dir);
            for (0..strip.frames) |frame| {
                const placed = on_sheet(level, strip.cell(@intCast(frame)));
                const cell: layout.Cell = @bitCast(placed.cell);
                try t.expect(base_sheet.block_drawn(cell.tx, cell.ty, placed.w, Placed.h));
                var seen: usize = 0;
                for (0..@as(usize, placed.w) * layout.tile_px) |x| {
                    for (0..Placed.h * layout.tile_px) |y| {
                        const left = @as(usize, cell.tx) * layout.tile_px;
                        const top = @as(usize, cell.ty) * layout.tile_px;
                        seen += @intFromBool(base_sheet.pixel(left + x, top + y) == pink);
                    }
                }
                errdefer std.debug.print("{t} {t} {d} level {d}\n", .{ move, dir, frame, level });
                if (move != .change) try t.expectEqual(eyes, seen);
            }
        }
    };
}

test "left mirrors right, and the levels are bodies of their own" {
    const t = std.testing;
    for (std.enums.values(Move)) |move| {
        const strips = body(move);
        try t.expect(strips.get(.left).flip);
        try t.expectEqual(strips.get(.right).ty, strips.get(.left).ty);
    }
    const stand = look.idle.get(.down).cell(0);
    try t.expect(on_sheet(0, stand).cell != on_sheet(1, stand).cell);
    try t.expect(on_sheet(1, stand).cell != on_sheet(2, stand).cell);
}
