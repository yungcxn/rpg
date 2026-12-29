//! what each floor of the land is strewn with, as the marks a reach ring is made of

const std = @import("std");
const palette = @import("palette");
const grounds = @import("land/grounds.zig");

/// every ground of the land and what is built on it; a ground missing here does not compile
pub const Floor = enum {
    grass,
    moss,
    lawn,
    shade,
    heather,
    road,
    beach,
    flat,
    pool,
    heaps,
    heaps_deep,
    planks,
    stone,

    pub fn of(ground: grounds.Ground) Floor {
        return switch (ground) {
            inline else => |own| if (@hasField(Floor, @tagName(own)))
                @field(Floor, @tagName(own))
            else
                @compileError("the ground " ++ @tagName(own) ++ " has no reach marks: name it " ++
                    "in Floor and draw its marks in reach_mark.marks"),
        };
    }
};

/// px in a row, its left end from the mark's middle
pub const Run = struct { x: i8, y: i8, len: u8 };

/// `rest`: as the ground has it lying about. a foe the weapon takes: from each of `roots` a stroke
/// `long` px towards him, whatever the angle, its last px in `tip`
pub const Mark = struct {
    rest: []const Run,
    roots: []const [2]i8,
    long: u8,
    color: palette.Color,
    // where the px under it has the mark's own color too
    tip: palette.Color,
};

/// the most sprites a mark takes, at rest or leaning
pub const most_runs = 10;

const tuft: Mark = .{
    .rest = &.{ .{ .x = -1, .y = -1, .len = 1 }, .{ .x = 1, .y = -1, .len = 1 }, dot },
    .roots = &.{ .{ -1, 0 }, .{ 1, 0 } },
    .long = 4,
    .color = .lime,
    .tip = .sand,
};
const dot: Run = .{ .x = 0, .y = 0, .len = 1 };
const scratch: Mark = .{
    .rest = &.{ .{ .x = -2, .y = 0, .len = 3 }, .{ .x = 1, .y = 2, .len = 2 } },
    .roots = &.{ .{ -1, 0 }, .{ 1, 2 } },
    .long = 4,
    .color = .orange,
    .tip = .rust,
};
const petal: Mark = .{
    .rest = &.{ .{ .x = 0, .y = -1, .len = 1 }, .{ .x = -1, .y = 0, .len = 2 } },
    .roots = &.{ .{ 0, 0 }, .{ 2, 1 } },
    .long = 3,
    .color = .peach,
    .tip = .snow,
};

const fallen: Mark = .{
    .rest = &.{ .{ .x = 0, .y = -1, .len = 2 }, .{ .x = -1, .y = 0, .len = 2 } },
    .roots = &.{ .{ -1, 0 }, .{ 1, 1 } },
    .long = 4,
    .color = .purple,
    .tip = .wine,
};

fn colored(comptime mark: Mark, color: palette.Color, tip: palette.Color) Mark {
    var out = mark;
    out.color = color;
    out.tip = tip;
    return out;
}

pub const marks: std.EnumArray(Floor, Mark) = .init(.{
    .grass = tuft,
    .lawn = colored(tuft, .green, .navy),
    .moss = .{
        .rest = &.{
            .{ .x = -1, .y = -1, .len = 1 }, .{ .x = -1, .y = 0, .len = 1 },
            .{ .x = 1, .y = -2, .len = 1 },  .{ .x = 1, .y = -1, .len = 1 },
        },
        .roots = &.{ .{ -1, 0 }, .{ 1, 0 } },
        .long = 4,
        .color = .lime,
        .tip = .sand,
    },
    .shade = .{
        .rest = &.{ .{ .x = -2, .y = 0, .len = 4 }, .{ .x = 0, .y = 2, .len = 3 } },
        .roots = &.{ .{ -1, 0 }, .{ 1, 2 } },
        .long = 4,
        .color = .blue,
        .tip = .sky,
    },
    .heather = colored(petal, .peach, .snow),
    .road = scratch,
    .beach = scratch,
    .flat = .{
        .rest = &.{ .{ .x = -4, .y = 0, .len = 5 }, .{ .x = 1, .y = 1, .len = 4 } },
        .roots = &.{ .{ -1, 0 }, .{ 1, 2 } },
        .long = 5,
        .color = .orange,
        .tip = .rust,
    },
    .pool = .{
        .rest = &.{ .{ .x = -2, .y = 0, .len = 4 }, .{ .x = 0, .y = 2, .len = 3 } },
        .roots = &.{ .{ -1, 0 }, .{ 1, 2 } },
        .long = 4,
        .color = .snow,
        .tip = .blue,
    },
    // among so many petals only the dark ones stand out
    .heaps = fallen,
    .heaps_deep = fallen,
    .planks = .{
        .rest = &.{ .{ .x = -1, .y = 0, .len = 3 }, dot },
        .roots = &.{ .{ -1, 0 }, .{ 1, 1 } },
        .long = 4,
        .color = .wine,
        .tip = .rust,
    },
    .stone = .{
        .rest = &.{ .{ .x = -1, .y = 0, .len = 2 }, .{ .x = 0, .y = 1, .len = 2 } },
        .roots = &.{ .{ -1, 0 }, .{ 1, 1 } },
        .long = 4,
        .color = .ink,
        .tip = .snow,
    },
});

comptime {
    for (std.enums.values(grounds.Ground)) |ground| _ = Floor.of(ground);
    for (std.enums.values(Floor)) |floor| {
        const mark = marks.get(floor);
        const leaning = mark.roots.len * mark.long;
        if (mark.rest.len == 0 or mark.rest.len > most_runs) @compileError("no mark or too big");
        if (leaning == 0 or leaning > most_runs) @compileError("no stroke or too many");
        if (mark.color == mark.tip or mark.color == .clear or mark.tip == .clear) {
            @compileError("a mark needs two colors: " ++ @tagName(floor));
        }
        if (mark.color == .red or mark.tip == .red) @compileError("a reach mark is never red");
    }
}
