//! a waterfall's parts: which move, which paints the build makes of them, by which name

const std = @import("std");
const Piece = @import("Piece.zig");
const rock = @import("rock.zig");
const falls = @import("drawn.zig").falls;

/// a moving part's frames lie under one another, a tile high each; drip's side by side
pub const frames = 4;
/// how long each is shown
pub const ticks = 4;

/// what a fall is laid of as map cells (agent/workfiles/art/world/falls.txt has the rules)
pub const Part = enum {
    veil,
    brink,
    edge,
    brink_edge,
    pull,
    ring,
    isle,
    slim,
    // the cliff's own face behind the water
    wet_face,

    fn piece(part: Part) Piece {
        return switch (part) {
            .wet_face => rock.Part.face.piece(),
            inline .veil, .brink, .edge, .brink_edge, .pull, .ring, .isle, .slim => |tag| {
                return @field(falls, @tagName(tag));
            },
        };
    }

    pub fn moves(part: Part) bool {
        return switch (part) {
            .veil, .brink, .edge, .brink_edge, .pull, .ring => true,
            .isle, .slim, .wet_face => false,
        };
    }

    // lies either way round
    fn turns(part: Part) bool {
        return switch (part) {
            .edge, .brink_edge, .pull, .ring, .slim => true,
            .veil, .brink, .isle, .wet_face => false,
        };
    }
};

pub const Look = struct { part: Part, mirrored: bool = false };

/// what the build makes of a part for that look; the drawn piece itself when nothing changes
pub fn paint(look: Look) Piece.Paint {
    return .{
        .of = look.part.piece(),
        .swaps = if (look.part != .wet_face) &.{} else &.{
            .{ .orange, .rust }, .{ .rust, .wine }, .{ .wine, .navy }, .{ .navy, .ink },
        },
        .mirrored = look.mirrored and look.part.turns(),
    };
}

/// every paint of a part that is not the drawn piece itself, once
pub const paints: []const Piece.Paint = blk: {
    var out: []const Piece.Paint = &.{};
    for (std.enums.values(Part)) |part| for ([_]bool{ false, true }) |mirrored| {
        const made = paint(.{ .part = part, .mirrored = mirrored });
        if (made.mirrored == mirrored and !made.is_plain()) out = out ++ .{made};
    };
    break :blk out;
};
