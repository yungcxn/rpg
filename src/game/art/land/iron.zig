//! the old things' pieces as the build asks for them: rows of like ones, and what lies on page one

const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Piece = @import("Piece.zig");
const land_pack = @import("pack.zig");
const land_drawn = @import("drawn.zig");

/// a groyne's boulders and the loose ones on the flat
pub const stones = [_]Piece{
    land_drawn.iron.stone0, land_drawn.iron.stone1, land_drawn.iron.stone2,
    land_drawn.iron.stone3, land_drawn.iron.stone4, land_drawn.iron.stone5,
};

pub const reefs = [_]Piece{ land_drawn.iron.reef0, land_drawn.iron.reef1, land_drawn.iron.reef2 };

/// a hollow giant in its wood's paint
pub const Giant = struct { ring: Piece, log: Piece, moss: Piece, end: Piece, trunk: Piece };

pub const giants = struct {
    pub const drowned: Giant = .{
        .ring = land_pack.of(land_drawn.ends.ring_dark),
        .log = land_pack.of(land_drawn.ends.log_dark),
        .moss = land_pack.of(land_drawn.ends.log_moss_dark),
        .end = land_pack.of(land_drawn.ends.log_end_dark),
        .trunk = land_pack.of(land_drawn.ends.trunk_dark),
    };
    pub const red: Giant = .{
        .ring = land_pack.of(land_drawn.ends.ring_red),
        .log = land_pack.of(land_drawn.ends.log),
        .moss = land_pack.of(land_drawn.ends.log_moss_red),
        .end = land_pack.of(land_drawn.ends.log_end_red),
        .trunk = land_pack.of(land_drawn.ends.trunk_red),
    };
    pub const sakura: Giant = .{
        .ring = land_pack.of(land_drawn.ends.ring_pink),
        .log = land_pack.of(land_drawn.ends.log_pink),
        .moss = land_pack.of(land_drawn.ends.log_moss_pink),
        .end = land_pack.of(land_drawn.ends.log_end_pink),
        .trunk = land_pack.of(land_drawn.ends.trunk_pink),
    };
};

/// what the sheet had before the land: a piece on its first page
pub const Old = enum {
    pole,
    rock,
    stump,

    pub fn piece(old: Old) Piece {
        return switch (old) {
            .pole => .{ .tx = 2, .ty = 51, .w = 1, .h = 4, .stands = 63 },
            .rock => .{ .tx = 1, .ty = 55, .w = 1, .h = 1, .stands = 15 },
            .stump => .{ .tx = 99, .ty = 16, .w = 1, .h = 1, .stands = 15 },
        };
    }

    pub fn sprite(old: Old, x: f32, y: f32) layout.Sprite {
        const at = old.piece();
        return cell.sprite(x, y, cell.at(at.tx, at.ty), at.w, at.h);
    }
};
