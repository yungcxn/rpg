//! his rock as map cells: the parts of a cliff, which paints the build makes of them, by which name

const std = @import("std");
const Piece = @import("Piece.zig");
const land_drawn = @import("drawn.zig");
const High = @import("grounds.zig").High;

/// the pieces a cliff is laid of (agent/workfiles/art/world/rock.txt has the rules)
pub const Part = enum {
    lip,
    lip_wave,
    face,
    foot,
    foot_wave,
    shade,
    shade_wave,
    bend_lip,
    bend_line_one,
    bend_line_top,
    bend_line,
    bend_line_low,
    bend_foot,
    bend_shade,
    bend_lip_top,
    bend_lip_mid,
    bend_lip_low,
    bend_lip_end,
    bend_lip_foot,
    bend_side_one,
    bend_side_top,
    bend_side,
    bend_side_low,
    bend_foot_top,
    bend_foot_top_lip,
    bend_foot_lip,
    bend_foot_mid,
    bend_foot_low,
    root_long,
    root_short,
    ledge,
    scree,

    pub fn piece(part: Part) Piece {
        return switch (part) {
            inline else => |tag| @field(land_drawn.rock, @tagName(tag)),
        };
    }

    // a bend and what hangs on a face lie either way round
    fn turns(part: Part) bool {
        return switch (part) {
            .lip, .lip_wave, .face, .foot, .foot_wave, .shade, .shade_wave => false,
            .bend_lip, .bend_line_one, .bend_line_top, .bend_line, .bend_line_low => true,
            .bend_foot, .bend_shade, .bend_lip_top, .bend_lip_mid, .bend_lip_low => true,
            .bend_lip_end, .bend_lip_foot, .bend_side_one, .bend_side_top, .bend_side => true,
            .bend_side_low, .bend_foot_top, .bend_foot_top_lip, .bend_foot_lip => true,
            .bend_foot_mid, .bend_foot_low, .root_long, .root_short, .ledge, .scree => true,
        };
    }

    // high land lies right of its rock
    fn ends_high(part: Part) bool {
        return switch (part) {
            .bend_lip, .bend_lip_top, .bend_lip_mid, .bend_lip_low, .bend_lip_end => true,
            .bend_lip_foot, .bend_side_one, .bend_side_top, .bend_side, .bend_side_low => true,
            .lip, .lip_wave, .face, .foot, .foot_wave, .shade, .shade_wave => false,
            .bend_line_one, .bend_line_top, .bend_line, .bend_line_low, .bend_foot => false,
            .bend_shade, .bend_foot_top, .bend_foot_top_lip, .bend_foot_lip => false,
            .bend_foot_mid, .bend_foot_low, .root_long, .root_short, .ledge, .scree => false,
        };
    }

    // its green is the shade on the ground under the foot, not grass on the rock
    fn shades(part: Part) bool {
        return switch (part) {
            .foot_wave, .shade, .shade_wave, .bend_foot, .bend_shade, .bend_foot_top => true,
            .bend_foot_top_lip, .bend_foot_low, .bend_side_one, .bend_side_top => true,
            .lip, .lip_wave, .face, .foot, .bend_lip, .bend_line_one, .bend_line_top => false,
            .bend_line, .bend_line_low, .bend_lip_top, .bend_lip_mid, .bend_lip_low => false,
            .bend_lip_end, .bend_lip_foot, .bend_side, .bend_side_low, .bend_foot_lip => false,
            .bend_foot_mid => false,
            .root_long, .root_short, .ledge, .scree => false,
        };
    }
};

/// the shade under a cliff takes a colour a step darker than the ground it falls on
pub const Hatch = enum {
    green,
    navy,
    wine,
    ink,
    orange,

    fn swaps(hatch: Hatch) []const Piece.Swap {
        return switch (hatch) {
            .green => &.{},
            .navy => &.{.{ .green, .navy }},
            .wine => &.{.{ .green, .wine }},
            .ink => &.{.{ .green, .ink }},
            .orange => &.{.{ .green, .orange }},
        };
    }
};

pub const Look = struct {
    part: Part,
    hatch: Hatch = .green,
    mirrored: bool = false,
    high: High = .lawn,
};

/// what the build makes of a part for that look; the drawn piece itself when nothing changes
pub fn paint(look: Look) Piece.Paint {
    const fill = look.high.fill();
    const hatch: Hatch = if (look.part.shades()) look.hatch else .green;
    return .{
        .of = look.part.piece(),
        .swaps = hatch.swaps(),
        .mirrored = look.mirrored and look.part.turns(),
        .high = if (look.part.ends_high())
            .{ .ground = fill.of, .swaps = fill.swaps, .where = .right_of_rock }
        else
            null,
    };
}

/// every paint of a part that is not the drawn piece itself, once
pub const paints: []const Piece.Paint = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const Piece.Paint = &.{};
    for (std.enums.values(Part)) |part| for (std.enums.values(Hatch)) |hatch| {
        if (hatch != .green and !part.shades()) continue;
        for ([_]bool{ false, true }) |mirrored| for (std.enums.values(High)) |high| {
            if (high != .lawn and !part.ends_high()) continue;
            const look: Look = .{
                .part = part,
                .hatch = hatch,
                .mirrored = mirrored,
                .high = high,
            };
            const made = paint(look);
            if (made.mirrored != mirrored or made.is_plain()) continue;
            out = out ++ .{made};
        };
    };
    break :blk out;
};
