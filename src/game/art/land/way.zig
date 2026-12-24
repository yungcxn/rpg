//! the main road cut into a step, as map cells: its parts in the colours of the ground it climbs

const std = @import("std");
const Piece = @import("Piece.zig");
const land_drawn = @import("drawn.zig");
const High = @import("grounds.zig").High;

/// laid by agent/workfiles/art/world/rock.txt "road into a step"
pub const Part = enum {
    way_left,
    way_right,
    way,
    grass,
    shade,
    left_foot_high,
    right_foot_high,
    left_foot_low,
    dark,
    right_foot_low,
    lit,
    left_under,
    right_under,
    left_foot_high_lip,
    left_lip,
    right_foot_high_lip,
    right_lip,
    left_end_foot,
    right_end_foot,
    left_end,
    right_end,
    // the small blades on its grass
    tuft,

    fn piece(comptime part: Part) Piece {
        if (part == .tuft) return land_drawn.land.tuftg;
        return @field(land_drawn.rock, "cut_" ++ @tagName(part));
    }

    /// its clear px are the slope's grass, else flat high land over a lip
    fn on_slope(part: Part) bool {
        return switch (part) {
            .way_left, .way_right, .grass, .shade, .left_foot_high, .right_foot_high => true,
            .left_foot_low, .right_foot_low, .left_foot_high_lip, .right_foot_high_lip => true,
            .left_end_foot, .right_end_foot, .left_end, .right_end => true,
            .way, .dark, .lit, .left_under, .right_under, .left_lip, .right_lip, .tuft => false,
        };
    }

    // its green is shade or blades on the slope, not the lip's or the road's grass
    fn shades(part: Part) bool {
        return switch (part) {
            .shade, .left_foot_high, .left_foot_low, .left_foot_high_lip, .left_end_foot => true,
            .tuft => true,
            .way_left, .way_right, .way, .grass, .right_foot_high, .dark, .right_foot_low => false,
            .lit, .left_under, .right_under, .left_lip, .right_foot_high_lip, .right_lip => false,
            .right_end_foot, .left_end, .right_end => false,
        };
    }

    /// some of its px lie open: what lies there shows through
    pub fn is_open(part: Part) bool {
        return switch (part) {
            .left_lip, .right_lip, .left_end, .right_end, .tuft => true,
            .way_left, .way_right, .way, .grass, .shade, .left_foot_high, .right_foot_high => false,
            .left_foot_low, .dark, .right_foot_low, .lit, .left_under, .right_under => false,
            .left_foot_high_lip, .right_foot_high_lip, .left_end_foot, .right_end_foot => false,
        };
    }
};

pub const Look = struct { part: Part, high: High };

/// what the build makes of a part; the drawn piece itself when nothing changes
pub fn paint(comptime look: Look) Piece.Paint {
    const fill = look.high.fill();
    return .{
        .of = look.part.piece(),
        .swaps = if (!look.part.shades()) &.{} else switch (look.high) {
            .lawn => &.{},
            .heather => &.{.{ .green, .wine }},
            .grass => &.{.{ .green, .navy }},
            .shade => &.{.{ .green, .ink }},
        },
        .high = if (look.part.on_slope())
            .{ .ground = fill.of, .swaps = fill.swaps, .where = .given }
        else
            null,
    };
}

/// the ramp up to a felled giant on a ground: its mound's grass and blades
pub fn ramp(comptime high: High) Piece.Paint {
    return .{ .of = land_drawn.bridge.giant_we_ramp, .swaps = switch (high) {
        .lawn => &.{},
        .heather => &.{ .{ .lime, .purple }, .{ .green, .wine } },
        .grass => &.{ .{ .lime, .green }, .{ .green, .navy } },
        .shade => &.{ .{ .lime, .navy }, .{ .green, .ink } },
    } };
}

/// the far rail of a bridge, laid over its deck: the wall under it stands behind the deck
const Far = struct { left: Piece.Paint, more: Piece.Paint, right: Piece.Paint };

const bridge = land_drawn.bridge;
pub const bow_far: Far = .{
    .left = far(bridge.bow_we_near_red_left, bridge.bow_we_deck_left, 0, 8),
    .more = far(bridge.bow_we_near_more_red_left, bridge.bow_we_deck_more, 0, 10),
    .right = turned(far(bridge.bow_we_near_red_right, bridge.bow_we_deck_right, 0, 8)),
};
pub const moon_far: Far = .{
    .left = far(bridge.moon_we_near_stone_left_far, bridge.moon_we_deck_left, 1, 11),
    .more = far(bridge.moon_we_near_more_stone_left_far, bridge.moon_we_deck_more, 0, 11),
    .right = turned(far(bridge.moon_we_near_stone_right_far, bridge.moon_we_deck_right, 0, 11)),
};

fn far(rail: Piece.Paint, deck: Piece, x: u8, y: u8) Piece.Paint {
    var out = rail;
    out.behind = .{ .of = deck, .x = x, .y = y };
    return out;
}

fn turned(rail: Piece.Paint) Piece.Paint {
    var out = rail;
    out.mirrored = true;
    return out;
}

/// every paint of a part that is not the drawn piece itself, once
pub const paints: []const Piece.Paint = blk: {
    var out: []const Piece.Paint = &.{};
    for (std.enums.values(Part)) |part| for (std.enums.values(High)) |high| {
        const made = paint(.{ .part = part, .high = high });
        if (!made.is_plain()) out = out ++ .{made};
    };
    for ([_]Far{ bow_far, moon_far }) |rail| out = out ++ .{ rail.left, rail.more, rail.right };
    for (std.enums.values(High)) |high| {
        if (!ramp(high).is_plain()) out = out ++ .{ramp(high)};
    }
    break :blk out;
};
