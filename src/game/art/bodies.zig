//! sheet strips of the player and the sword

const std = @import("std");

const cell_file = @import("cell.zig");
const blade_room = @import("blade_room.zig");
const tile_px = @import("engine").Renderer.tile_px;
const strip_file = @import("strip.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Arc = strip_file.Arc;
const Look = strip_file.Look;
const Smear = @import("../combat.zig").Smear;

pub const player = struct {
    pub const idle = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 57, .ty = 0, .frames = 2 },
        .up = .{ .tx = 59, .ty = 0, .frames = 2 },
        .right = .{ .tx = 61, .ty = 0, .frames = 2 },
        .left = .{ .tx = 63, .ty = 0, .frames = 2 },
    });
    pub const move = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 33, .ty = 0, .frames = 6 },
        .up = .{ .tx = 39, .ty = 0, .frames = 6 },
        .right = .{ .tx = 45, .ty = 0, .frames = 6 },
        .left = .{ .tx = 51, .ty = 0, .frames = 6 },
    });
    pub const run = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(10, 11, 6),
        .up = wide(28, 11, 6),
        .right = wide(46, 11, 6),
        .left = wide(64, 11, 6),
    });
    pub const swing = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(0, 15, 4),
        .up = wide(12, 15, 4),
        .right = wide(24, 15, 4),
        .left = wide(36, 15, 4),
    });
    pub const hurt = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 65, .ty = 0, .frames = 1 },
        .up = .{ .tx = 66, .ty = 0, .frames = 1 },
        .right = .{ .tx = 67, .ty = 0, .frames = 1 },
        .left = .{ .tx = 68, .ty = 0, .frames = 1 },
    });
    pub const hurt_flash = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 69, .ty = 0, .frames = 1 },
        .up = .{ .tx = 70, .ty = 0, .frames = 1 },
        .right = .{ .tx = 71, .ty = 0, .frames = 1 },
        .left = .{ .tx = 72, .ty = 0, .frames = 1 },
    });
    pub const lift = carrying(48, 2);
    pub const carry = carrying(50, 6);
    pub const throw = carrying(56, 2);
    pub const grip = cell(88, 15);
    pub const roll = std.enums.EnumArray(Dir, Strip).init(.{
        .down = .{ .tx = 9, .ty = 39, .frames = 9 },
        .up = .{ .tx = 0, .ty = 39, .frames = 9 },
        .right = .{ .tx = 18, .ty = 39, .frames = 9 },
        .left = .{ .tx = 18, .ty = 39, .frames = 9, .flip = true },
    });
    pub const arcs = std.enums.EnumArray(Arc, Strips).init(.{
        .swing = swing,
        .back = .init(.{
            .down = wide(0, 17, 4),
            .up = wide(12, 17, 4),
            .right = row4(41),
            .left = row4(45),
        }),
        .chop = .init(.{
            .down = row4(49),
            .up = row4(53),
            .right = wide(24, 17, 4),
            .left = wide(36, 17, 4),
        }),
        .thrust = .init(.{
            .down = wide(48, 17, 4),
            .up = row4(69),
            .right = wide(60, 17, 4),
            .left = wide(72, 17, 4),
        }),
        .sweep = .init(.{
            .down = wide(8, 13, 4),
            .up = wide(20, 13, 4),
            .right = wide(32, 13, 4),
            .left = wide(44, 13, 4),
        }),
        .stab = .init(.{
            .down = wide(56, 13, 4),
            .up = wide(68, 13, 4),
            .right = wide(80, 13, 4),
            .left = wide(92, 13, 4),
        }),
        .back_cut = .init(.{
            .down = wide(164, 9, 4),
            .up = wide(176, 9, 4),
            .right = wide(188, 9, 4),
            .left = wide(104, 11, 4),
        }),
        .turn = .init(.{
            .down = wide(104, 9, 5),
            .up = wide(119, 9, 5),
            .right = wide(134, 9, 5),
            .left = wide(149, 9, 5),
        }),
        .long_lunge = .init(.{
            .down = wide(116, 11, 4),
            .up = wide(128, 11, 4),
            .right = wide(140, 11, 4),
            .left = wide(152, 11, 4),
        }),
    });
    // the late chop: a held coil, then the chop's own frames (its blade is the chop's)
    pub const held = std.enums.EnumArray(Dir, Strip).init(.{
        .down = wide(164, 11, 4),
        .up = wide(176, 11, 4),
        .right = wide(188, 11, 4),
        .left = wide(104, 13, 4),
    });

    fn row4(tx: u8) Strip {
        return .{ .tx = tx, .ty = 4, .frames = 4 };
    }

    fn wide(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = 3 };
    }

    pub const look: Look = .{
        .idle = idle,
        .move = move,
        .run = run,
        .roll = roll,
        .swing = swing,
        .hurt = hurt,
        .hurt_flash = hurt_flash,
        .steps = .{ 1, 4 },
    };
};

pub const sword = struct {
    pub const room = blade_room;
    pub const frames = 5;
    pub const cell_tiles = [2]u8{
        blade_room.cell_px[0] / tile_px,
        blade_room.cell_px[1] / tile_px,
    };
    const Blocks = std.enums.EnumArray(Arc, [2]u8);
    // a block: a row of frames per facing (right, down, up); all blocks and smear sets in rows
    // 80-139 cols 104-207. A class never shows the branch arcs it has no move for: those
    // point at its nearest arc
    const classes = [_]Blocks{
        blade(.{ 104, 80 }, .{ 124, 80 }, .{ 144, 80 }, .{ 164, 80 }, .{
            .sweep = .{ 184, 80 },
            .back_cut = .{ 104, 92 },
            .turn = .{ 124, 92 },
        }),
        blade(.{ 144, 92 }, .{ 164, 92 }, .{ 184, 92 }, .{ 104, 104 }, .{
            .sweep = .{ 124, 104 },
            .long_lunge = .{ 144, 104 },
        }),
        blade(.{ 164, 104 }, .{ 184, 104 }, .{ 104, 116 }, .{ 124, 116 }, .{
            .stab = .{ 144, 116 },
            .back_cut = .{ 164, 116 },
            .turn = .{ 184, 116 },
        }),
        .initFill(.{ 104, 128 }),
    };
    pub const pounce = [2]u8{ 124, 128 };

    fn blade(swing: [2]u8, back: [2]u8, chop: [2]u8, thrust: [2]u8, own: anytype) Blocks {
        var out = Blocks.init(.{
            .swing = swing,
            .back = back,
            .chop = chop,
            .thrust = thrust,
            .sweep = swing,
            .stab = thrust,
            .back_cut = back,
            .turn = swing,
            .long_lunge = thrust,
        });
        for (std.meta.fieldNames(@TypeOf(own))) |a| out.set(@field(Arc, a), @field(own, a));
        if (!@hasField(@TypeOf(own), "turn")) out.set(.turn, out.get(.sweep));
        return out;
    }

    pub fn block(class: u8, arc: Arc) [2]u8 {
        return classes[class].get(arc);
    }

    // a move's own crescent: the blade's slash and contact frames (phases 1 and 2) redrawn
    // with it, each facing's pair of cells at its own tile
    pub const Smeared = struct { right: [2]u8, down: [2]u8, up: [2]u8 };
    pub const smeared_phases = [2]u32{ 1, 2 };
    const Sets = std.enums.EnumArray(Smear, ?Smeared);
    const sets = [_]Sets{
        .init(.{
            .baked = null,
            .late = stacked(144),
            .finisher = stacked(152),
            .late_heavy = null,
            .lunge = stacked(160),
        }),
        .init(.{
            .baked = null,
            .late = null,
            .finisher = stacked(168),
            .late_heavy = stacked(176),
            .lunge = null,
        }),
        .init(.{
            .baked = null,
            .late = stacked(184),
            .finisher = stacked(192),
            .late_heavy = null,
            .lunge = stacked(200),
        }),
    };

    fn stacked(tx: u8) Smeared {
        const ty = 128;
        const h = cell_tiles[1];
        return .{ .right = .{ tx, ty }, .down = .{ tx, ty + h }, .up = .{ tx, ty + 2 * h } };
    }

    pub fn smeared(class: u8, smear: Smear) ?Smeared {
        if (class >= sets.len) return null;
        return sets[class].get(smear);
    }

    // the cell a blade shows on a phase: the block's, or on the slash and contact the
    // move's own smear's
    pub fn frame(b: [2]u8, own: ?Smeared, dir: Dir, phase: u32) u32 {
        if (own) |s| if (phase >= smeared_phases[0] and phase <= smeared_phases[1]) {
            const at = switch (dir) {
                .right, .left => s.right,
                .down => s.down,
                .up => s.up,
            };
            const k: u8 = @intCast(phase - smeared_phases[0]);
            return glowing(cell(at[0] + cell_tiles[0] * k, at[1]));
        };
        return switch (dir) {
            .right, .left => right(b)[phase],
            .down => down(b)[phase],
            .up => up(b)[phase],
        };
    }

    pub fn right(b: [2]u8) [frames]u32 {
        return row(b[0], b[1]);
    }

    pub fn down(b: [2]u8) [frames]u32 {
        return row(b[0], b[1] + cell_tiles[1]);
    }

    pub fn up(b: [2]u8) [frames]u32 {
        return row(b[0], b[1] + 2 * cell_tiles[1]);
    }

    fn row(tx: u8, ty: u8) [frames]u32 {
        var out: [frames]u32 = undefined;
        for (&out, 0..) |*c, i| c.* = glowing(cell(tx + cell_tiles[0] * @as(u8, @intCast(i)), ty));
        return out;
    }
};

fn carrying(tx: u8, frames: u8) Strips {
    const facing = 10;
    return .init(.{
        .down = .{ .tx = tx, .ty = 15, .frames = frames },
        .up = .{ .tx = tx + facing, .ty = 15, .frames = frames },
        .right = .{ .tx = tx + 2 * facing, .ty = 15, .frames = frames },
        .left = .{ .tx = tx + 3 * facing, .ty = 15, .frames = frames },
    });
}
