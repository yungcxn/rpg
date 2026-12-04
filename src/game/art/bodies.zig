const std = @import("std");

const cell_file = @import("cell.zig");
const strip_file = @import("strip.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Arc = strip_file.Arc;
const Look = strip_file.Look;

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

pub const wolf = struct {
    fn strips(first_tx_per_facing: [3]u8, ty: u8, frames: u8, w: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const tx = switch (d) {
                .down => first_tx_per_facing[0],
                .up => first_tx_per_facing[1],
                .right, .left => first_tx_per_facing[2],
            };
            var s: Strip = .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3, .glow = true };
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }

    fn body(tx: u8, frames: u8) Strips {
        return strips(.{ tx, 32 + tx, 64 + tx }, 26, frames, 2);
    }

    pub const look: Look = .{
        .idle = body(0, 2),
        .move = body(4, 4),
        .run = body(4, 4),
        .swing = body(12, 4),
        .roll = body(24, dash_frames),
        .hurt = body(28, 1),
        .hurt_flash = body(30, 1),
        .steps = .{ 0, 2 },
    };
    pub const pounce = strips(.{ 0, 12, 24 }, 29, 3, 4);
    pub const howl = body(20, 2);
    pub const dash_frames = 2;
    pub const morph = Strip{ .tx = 36, .ty = 52, .frames = 5, .w = 2, .glow = true };
};

pub const sword = struct {
    pub const frames = 5;
    const Blocks = std.enums.EnumArray(Arc, [2]u8);
    const classes = [_]Blocks{
        blade(0, .{ 36, 35 }, .{ 0, 85 }),
        blade(15, .{ 51, 35 }, .{ 15, 85 }),
        blade(30, .{ 30, 65 }, .{ 66, 35 }),
        .initFill(.{ 20, 46 }),
    };
    pub const pounce = [2]u8{ 74, 46 };

    fn blade(tx: u8, sweep: [2]u8, stab: [2]u8) Blocks {
        return .init(.{
            .swing = .{ tx, 65 },
            .back = .{ tx, 76 },
            .chop = .{ 45 + tx, 76 },
            .thrust = .{ tx, 85 },
            .sweep = sweep,
            .stab = stab,
        });
    }

    pub fn block(class: u8, arc: Arc) [2]u8 {
        return classes[class].get(arc);
    }

    pub fn right(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1]);
    }

    pub fn down(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1] + 3);
    }

    pub fn up(b: [2]u8) [frames]u32 {
        return strip3(b[0], b[1] + 6);
    }

    fn strip3(tx: u8, ty: u8) [frames]u32 {
        var out: [frames]u32 = undefined;
        for (&out, 0..) |*c, i| c.* = glowing(cell(tx + 3 * @as(u8, @intCast(i)), ty));
        return out;
    }
};
