//! the back edge of high land as map cells: its parts, in the colours of the ground it ends

const std = @import("std");
const Piece = @import("Piece.zig");
const land_drawn = @import("drawn.zig");
const High = @import("grounds.zig").High;

/// laid in the high land's outermost tiles (agent/workfiles/art/world/rim.txt has the rules)
pub const Part = enum {
    a,
    b,
    c,
    d,
    corner,
    corner_east,
    inner,
    inner_east,
    side,
    side_east,
    side_low,
    side_low_east,

    pub const straight = [_]Part{ .a, .b, .c, .d };

    // the lit west and the dark east are drawn apart, only the straight ones lie either way round
    fn turns(part: Part) bool {
        return switch (part) {
            .a, .b, .c, .d => true,
            .corner, .corner_east, .inner, .inner_east => false,
            .side, .side_east, .side_low, .side_low_east => false,
        };
    }
};

pub const Look = struct { part: Part, high: High, mirrored: bool = false };

/// what the build makes of a part: the blades in the ground's colours, the ground under them
pub fn paint(comptime look: Look) Piece.Paint {
    const fill = look.high.fill();
    return .{
        .of = @field(land_drawn.rim, "rim_" ++ @tagName(look.part)),
        .swaps = switch (look.high) {
            .lawn => &.{},
            .heather => &.{ .{ .sand, .pink }, .{ .green, .navy } },
            .grass, .shade => &.{ .{ .sand, .lime }, .{ .green, .navy } },
        },
        .mirrored = look.mirrored and look.part.turns(),
        .high = .{ .ground = fill.of, .swaps = fill.swaps, .where = .given },
    };
}

/// every paint, once
pub const paints: []const Piece.Paint = blk: {
    var out: []const Piece.Paint = &.{};
    for (std.enums.values(Part)) |part| for (std.enums.values(High)) |high| {
        out = out ++ .{paint(.{ .part = part, .high = high })};
        if (part.turns()) out = out ++ .{paint(.{ .part = part, .high = high, .mirrored = true })};
    };
    break :blk out;
};
