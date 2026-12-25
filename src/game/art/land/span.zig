//! the bridges of the land: which drawn pieces lie where on the map, and the water round each

// agent/workfiles/art/world/bridge.txt builds. the game lays them (overworld/ways/bridge.zig), the
// build bakes their image and shade in the water from the same list (tool/derive/land.zig water)
const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Piece = @import("Piece.zig");
const bridge = @import("drawn.zig").bridge;
const way = @import("way.zig");

const tile = layout.tile_px;

/// one piece on the map, its top left at px x, y
pub const Laid = struct {
    paint: Piece.Paint,
    x: i32,
    y: i32,
    mirrored: bool = false,
    // before him; all else he walks on or before
    stands: bool = false,
    // a mound in the colours of the ground it stands on (land_pack.ramps)
    is_ramp: bool = false,
    // the row of its feet, if not the drawn one
    feet: ?u8 = null,
    // so many of its tiles from the first on, along its strip
    cut: ?struct { along: bool, first: u8, count: u8 } = null,
};

/// start: once. more: once a step. end: once, that many steps on
const Part = enum { start, more, end };

const Lay = struct {
    part: Part,
    paint: Piece.Paint,
    // from the bridge's point: the middle line of the way, the middle of the shortest bridge
    x: i32,
    y: i32,
    mirrored: bool = false,
    is_ramp: bool = false,
    stands: bool = false,
    feet: ?u8 = null,
};

pub const Arch = struct {
    lays: []const Lay,
    /// px a step adds
    step: i32,
    most_steps: usize,
    /// its west end, and its east end without a step
    west: i32,
    east: i32,
    deck: Deck,
    shade: Shade,
    image: ?Image,
    /// tiles from its box's first one that its roots stand on
    roots: []const [2]i8 = &.{},

    pub const Stand = struct { point: [2]i32, steps: usize, west: i32, east: i32 };

    /// where it stands over a river as wide as `box`; null: too wide for its kind
    pub fn stand(comptime arch: Arch, comptime box: Box) ?Stand {
        // deep water starts half a tile inside its first and last tile (lay.zig corner)
        const water = (box.w - 1) * tile;
        const missing = @max(0, water + 2 * least_bank - (arch.east - arch.west));
        const steps = std.math.divCeil(i32, missing, arch.step) catch unreachable;
        if (steps > arch.most_steps) return null;
        const more = steps * arch.step;
        const point = [2]i32{
            box.x * tile + box.w * tile / 2 - @divTrunc(arch.west + arch.east + more, 2),
            box.y * tile + box.h * tile / 2,
        };
        return .{
            .point = point,
            .steps = steps,
            .west = point[0] + arch.west,
            .east = point[0] + arch.east + more,
        };
    }

    pub fn pieces(comptime arch: Arch, comptime at: Stand) []const Laid {
        var out: []const Laid = &.{};
        for (arch.lays) |lay| {
            const first: usize, const count: usize = switch (lay.part) {
                .start => .{ 0, 1 },
                .more => .{ 0, at.steps },
                .end => .{ at.steps, 1 },
            };
            for (first..first + count) |i| out = out ++ .{Laid{
                .paint = lay.paint,
                .x = at.point[0] + lay.x + @as(i32, i) * arch.step,
                .y = at.point[1] + lay.y,
                .mirrored = lay.mirrored,
                .stands = lay.stands,
                .is_ramp = lay.is_ramp,
                .feet = lay.feet,
            }};
        }
        return out;
    }
};

/// px of bank under each end
const least_bank = tile;

/// where he walks: rows of px round the middle line, higher up the screen as the way climbs
pub const Deck = struct {
    north: i32,
    south: i32,
    /// over the ends, and over those in the middle
    base: f32,
    rise: f32,
    shape: enum { round, flat },
    // px the way takes to climb
    run: f32,

    /// px the way stands over the ground, `in` px from its nearer end
    pub fn high(deck: Deck, in: f32) f32 {
        const part = std.math.clamp(in / deck.run, 0, 1);
        return deck.base + deck.rise * switch (deck.shape) {
            .round => 1 - (1 - part) * (1 - part),
            .flat => part,
        };
    }
};

pub const Shade = union(enum) {
    /// under the whole way, further south the higher it stands
    way,
    /// what stands in it, so many px further on; `flats`: its flat pieces too
    cast: struct { x: i32, y: i32, flats: bool },
};

pub const Image = struct {
    /// px it lies lower
    down: i32 = 0,
    /// the round hole's radius: the water shows it dark
    hole: i32 = 0,
    /// drawn colours of what stands that have no image: the caps
    dry: []const palette.Color = &.{},
};

/// crooked planks: straight runs, px from the box's corner, 24 px wide, as long as their boards
/// repeat by tiles. their boards lie 6 px over the ground: a run along at y0 = 10, one across at
/// x0 = 4 (from any tile on) lies in the middle of two tiles, so he stands on wood, not on water
pub const Run = struct {
    x0: i32,
    x1: i32,
    y0: i32,
    y1: i32,
    begin: u8 = 0,

    fn is_along(run: Run) bool {
        return run.y1 - run.y0 == 24;
    }

    /// the boards he sees, px from the box's corner: x, y, right, bottom
    pub fn boards(run: Run) [4]i32 {
        if (run.is_along()) return .{ run.x0, run.y0 - 6, run.x1, run.y1 - 6 };
        return .{ run.x0, run.y0 - 7, run.x1, run.y1 - 7 };
    }

    fn pieces(comptime run: Run, comptime box: Box) []const Laid {
        const x0 = box.x * tile + run.x0;
        const x1 = box.x * tile + run.x1;
        const y0 = box.y * tile + run.y0;
        const y1 = box.y * tile + run.y1;
        if (run.is_along()) return strip(bridge.planks_mid, x0, y0 - 8, x1 - x0, run.begin) ++ .{
            Laid{ .paint = plain(bridge.planks_end), .x = x0 - 1, .y = y0 - 9 },
            Laid{ .paint = plain(bridge.planks_end), .x = x1 - 15, .y = y0 - 9, .mirrored = true },
        };
        return strip(bridge.planks_over, x0 - 4, y0 - 6, y1 - y0 + 1, run.begin) ++ .{
            Laid{ .paint = plain(bridge.planks_far), .x = x0 - 4, .y = y0 - 9 },
            Laid{ .paint = plain(bridge.planks_fore), .x = x0 - 4, .y = y1 - 12 },
        };
    }

    // boards from the strip's tile `begin` on, `long` px, as often as it needs
    fn strip(comptime of: Piece, x: i32, y: i32, long: i32, begin: u8) []const Laid {
        const along = of.w > of.h;
        var out: []const Laid = &.{};
        var left = @divExact(long, tile);
        var done: i32 = 0;
        var first = begin;
        while (left > 0) {
            const now: i32 = @min(left, (if (along) of.w else of.h) - first);
            out = out ++ .{Laid{
                .paint = plain(of),
                .x = if (along) x + done else x,
                .y = if (along) y else y + done,
                .cut = .{ .along = along, .first = first, .count = now },
            }};
            done += now * tile;
            left -= now;
            first = 0;
        }
        return out;
    }
};

fn plain(of: Piece) Piece.Paint {
    return .{ .of = of, .swaps = &.{} };
}

pub const bow: Arch = .{
    .lays = &[_]Lay{
        .{ .part = .start, .paint = plain(bridge.bow_we_deck_left), .x = -96, .y = -92 },
        .{ .part = .more, .paint = plain(bridge.bow_we_deck_more), .x = 0, .y = -90 },
        .{ .part = .end, .paint = plain(bridge.bow_we_deck_right), .x = 0, .y = -92 },
        .{ .part = .start, .paint = way.bow_far.left, .x = -96, .y = -100 },
        .{ .part = .more, .paint = way.bow_far.more, .x = 0, .y = -100 },
        .{ .part = .end, .paint = way.bow_far.right, .x = 0, .y = -100 },
    } ++ near(.{
        bridge.bow_we_near_red_left,
        bridge.bow_we_near_more_red_left,
        bridge.bow_we_near_red_right,
    }, -14),
    .step = 32,
    .most_steps = 3,
    .west = -82,
    .east = 82,
    .deck = .{ .north = -36, .south = 44, .base = 4, .rise = 34, .shape = .round, .run = 82 },
    .shade = .way,
    .image = .{ .down = -1, .dry = &.{ .sand, .pink, .lime, .sky } },
};

pub const moon: Arch = .{
    .lays = &[_]Lay{
        .{ .part = .start, .paint = bridge.moon_we_deck_left_stone, .x = -95, .y = -92 },
        .{ .part = .more, .paint = bridge.moon_we_deck_more_stone, .x = 0, .y = -92 },
        .{ .part = .end, .paint = bridge.moon_we_deck_right_stone, .x = 0, .y = -92 },
        .{ .part = .start, .paint = way.moon_far.left, .x = -96, .y = -103 },
        .{ .part = .more, .paint = way.moon_far.more, .x = 0, .y = -103 },
        .{ .part = .end, .paint = way.moon_far.right, .x = 0, .y = -103 },
    } ++ near(.{
        bridge.moon_we_near_stone_left,
        bridge.moon_we_near_more_stone_left,
        bridge.moon_we_near_stone_right,
    }, -19),
    .step = 32,
    .most_steps = 2,
    .west = -82,
    .east = 82,
    .deck = .{ .north = -36, .south = 44, .base = 4, .rise = 40, .shape = .round, .run = 82 },
    .shade = .way,
    .image = .{ .hole = 36 },
};

pub const giant: Arch = .{
    .lays = &.{
        .{
            .part = .start,
            .paint = plain(bridge.giant_we_ramp),
            .x = -54,
            .y = -64,
            .is_ramp = true,
        },
        .{
            .part = .end,
            .paint = plain(bridge.giant_we_ramp),
            .x = 160,
            .y = -64,
            .mirrored = true,
            .is_ramp = true,
        },
        .{ .part = .start, .paint = plain(bridge.giant_we_west), .x = -11, .y = -50 },
        .{ .part = .more, .paint = plain(bridge.giant_we_more), .x = 69, .y = -50 },
        .{ .part = .end, .paint = plain(bridge.giant_we_mid), .x = 69, .y = -50 },
        .{ .part = .end, .paint = plain(bridge.giant_we_east), .x = 117, .y = -50 },
        // it stands on the trunk's far edge: he walks on the way before it
        .{
            .part = .end,
            .paint = plain(bridge.giant_we_root),
            .x = 141,
            .y = -91,
            .stands = true,
            .feet = 41,
        },
        .{ .part = .end, .paint = plain(bridge.giant_we_foot), .x = 117, .y = -3, .stands = true },
    },
    .step = 48,
    .most_steps = std.math.maxInt(usize),
    .west = 0,
    .east = 162,
    .deck = .{ .north = -24, .south = 22, .base = 25, .rise = 0, .shape = .flat, .run = 1 },
    .shade = .{ .cast = .{ .x = 5, .y = 7, .flats = false } },
    .image = null,
    .roots = &.{
        .{ 12, -2 }, .{ 13, -2 }, .{ 14, -2 }, .{ 15, -2 }, .{ 11, 3 }, .{ 12, 3 }, .{ 13, 3 },
        .{ 11, 4 },  .{ 12, 4 },  .{ 13, 4 },  .{ 14, 4 },
    },
};

// the rail and the wall before him: west half, a step, the east half
fn near(comptime paints: [3]Piece.Paint, comptime y: i32) []const Lay {
    return &.{
        .{ .part = .start, .paint = paints[0], .x = -96, .y = y, .stands = true },
        .{ .part = .more, .paint = paints[1], .x = 0, .y = y, .stands = true },
        .{ .part = .end, .paint = paints[2], .x = 0, .y = y, .mirrored = true, .stands = true },
    };
}

pub const Box = struct { x: u16, y: u16, w: u16, h: u16 };

/// the river round a bridge as far as its image and shade reach
pub const Water = struct {
    // its first tile on the map
    x: u16,
    y: u16,
    /// a letter a corner of its tiles, # where the river lies (lay.zig corners); overworld/ways/
    /// mirror.zig holds it against the map and says it anew where they differ
    wet: []const []const u8,

    pub fn wide(water: Water) u8 {
        return @intCast(water.wet[0].len - 1);
    }

    pub fn high(water: Water) u8 {
        return @intCast(water.wet.len - 1);
    }

    /// the corners the river holds of the tile x, y tiles into it, as grounds.zig counts them
    pub fn corners(water: Water, x: usize, y: usize) u4 {
        var held: u4 = 0;
        for ([4][2]usize{ .{ 0, 0 }, .{ 1, 0 }, .{ 0, 1 }, .{ 1, 1 } }, 0..) |corner, i| {
            if (water.wet[y + corner[1]][x + corner[0]] == '#') held |= @as(u4, 1) << @intCast(i);
        }
        return held;
    }
};

pub const Kind = union(enum) { arch: Arch, planks: []const Run };

pub const Bridge = struct {
    /// its tiles on the map: a red box of map.png
    box: Box,
    kind: Kind,
    water: Water,

    pub fn stand(comptime span: Bridge) Arch.Stand {
        const wide = "the river at {d},{d} is too wide for its bridge";
        return comptime span.kind.arch.stand(span.box) orelse
            @compileError(std.fmt.comptimePrint(wide, .{ span.box.x, span.box.y }));
    }

    /// in the order they are laid
    pub fn pieces(comptime span: Bridge) []const Laid {
        comptime {
            @setEvalBranchQuota(100_000);
            var out: []const Laid = &.{};
            switch (span.kind) {
                .arch => |arch| out = arch.pieces(span.stand()),
                .planks => |runs| for (runs) |run| {
                    out = out ++ run.pieces(span.box);
                },
            }
            return out;
        }
    }

    /// the pictures of its river: a cell holds four at most; shade alone stays still
    pub fn frames(span: Bridge) u8 {
        return if (span.image() == null) 1 else 4;
    }

    pub fn shade(span: Bridge) Shade {
        return switch (span.kind) {
            .arch => |arch| arch.shade,
            .planks => .{ .cast = .{ .x = 1, .y = 5, .flats = true } },
        };
    }

    pub fn image(span: Bridge) ?Image {
        return switch (span.kind) {
            .arch => |arch| arch.image,
            .planks => .{},
        };
    }
};

/// which bridge stands where, the session's choice by region (2026-12-24): blue stone below the
/// lake on the mountain, a felled giant between grass and heath, the crooked planks where the bank
/// runs aslant, the red bow over the two waters outside the woods, west and east of the great tree
pub const all = [_]Bridge{
    .{
        .box = .{ .x = 540, .y = 105, .w = 12, .h = 3 },
        .kind = .{ .arch = moon },
        .water = .{ .x = 539, .y = 106, .wet = &.{
            ".############.",
            ".############.",
            ".###########..",
            "..##########..",
            ".###########..",
            ".###########..",
            "###########...",
            "###########...",
        } },
    },
    .{
        .box = .{ .x = 462, .y = 147, .w = 12, .h = 3 },
        .kind = .{ .arch = giant },
        .water = .{ .x = 462, .y = 150, .wet = &.{
            "############.",
            ".##########..",
        } },
    },
    .{
        .box = .{ .x = 332, .y = 231, .w = 22, .h = 3 },
        .kind = .{ .planks = &.{
            .{ .x0 = -8, .x1 = 72, .y0 = 10, .y1 = 34, .begin = 3 },
            .{ .x0 = 68, .x1 = 92, .y0 = 7, .y1 = 54 },
            .{ .x0 = 82, .x1 = 162, .y0 = 26, .y1 = 50, .begin = 4 },
            .{ .x0 = 148, .x1 = 172, .y0 = 7, .y1 = 54, .begin = 1 },
            .{ .x0 = 162, .x1 = 242, .y0 = 10, .y1 = 34, .begin = 1 },
            .{ .x0 = 228, .x1 = 252, .y0 = 7, .y1 = 54, .begin = 2 },
            .{ .x0 = 242, .x1 = 322, .y0 = 26, .y1 = 50 },
        } },
        .water = .{ .x = 331, .y = 231, .wet = &.{
            "...###################",
            "..##################..",
            ".#################....",
            ".#############........",
            ".############.........",
        } },
    },
    .{
        .box = .{ .x = 133, .y = 370, .w = 6, .h = 11 },
        .kind = .{ .planks = &.{
            .{ .x0 = 4, .x1 = 28, .y0 = -16, .y1 = 31 },
            .{ .x0 = -4, .x1 = 44, .y0 = 26, .y1 = 50, .begin = 3 },
            .{ .x0 = 20, .x1 = 44, .y0 = 33, .y1 = 80, .begin = 1 },
            .{ .x0 = 12, .x1 = 60, .y0 = 74, .y1 = 98 },
            .{ .x0 = 36, .x1 = 60, .y0 = 81, .y1 = 128, .begin = 2 },
            .{ .x0 = 28, .x1 = 76, .y0 = 122, .y1 = 146, .begin = 2 },
            .{ .x0 = 52, .x1 = 76, .y0 = 135, .y1 = 182 },
        } },
        .water = .{ .x = 132, .y = 370, .wet = &.{
            "..#####",
            ".######",
            ".######",
            "#######",
            "#######",
            "#######",
            "#######",
            "#######",
            "#######",
            "#######",
            "#####..",
            "##.....",
        } },
    },
    .{
        .box = .{ .x = 630, .y = 601, .w = 8, .h = 5 },
        .kind = .{ .arch = bow },
        .water = .{ .x = 629, .y = 603, .wet = &.{
            ".########..",
            ".########..",
            ".########..",
            ".########..",
            "..#######..",
            "...#####...",
            "...#####...",
            "...#####...",
        } },
    },
    .{
        .box = .{ .x = 390, .y = 610, .w = 8, .h = 5 },
        .kind = .{ .arch = bow },
        .water = .{ .x = 389, .y = 612, .wet = &.{
            ".########..",
            ".########..",
            ".########..",
            ".########..",
            "..#######..",
            "########...",
            "########...",
            "###########",
        } },
    },
};
