//! sheet cells of the princess, the dummy, the robots and the other creatures

const std = @import("std");
const chunk = @import("chunk.zig");
const engine = @import("engine");

const cell_file = @import("cell.zig");
const strip_file = @import("strip.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Cell = engine.Renderer.Cell;

pub const princess = std.enums.EnumArray(Dir, u32).init(.{
    .down = cell(0, 33),
    .up = cell(1, 33),
    .right = cell(2, 33),
    .left = cell(3, 33),
});

pub const dummy = struct {
    pub const stand = cell(0, 42);
    pub const lean = cell(1, 42);
    pub const lean_back = cell(2, 42);
    pub const straw = cell(3, 42);
};
pub const robot = struct {
    pub const walk = [4]u32{ at(36, 29), at(39, 29), at(42, 29), at(45, 29) };
    pub const w = 3;
    pub const alert = at(77, 1);
    pub const alert_dark = at(98, 1);
    pub const windup = [2]u32{ at(80, 1), at(83, 1) };
    pub const lunge = at(86, 1);
    pub const recover = at(89, 1);
    pub const stagger = at(92, 1);
    pub const wreck = at(95, 1);

    fn at(tx: u8, ty: u8) u32 {
        return glowing(cell(tx, ty));
    }
};
pub const crab = struct {
    pub const w = 4;
    pub const feet_up = 7;
    pub const walk = strips(.{ .{ 48, 86 }, .{ 64, 86 }, .{ 80, 86 } }, 4);
    pub const idle = strips(.{ .{ 96, 86 }, .{ 96, 88 }, .{ 88, 92 } }, 2);
    pub const jab = strips(.{ .{ 48, 88 }, .{ 64, 88 }, .{ 80, 88 } }, 4);
    pub const clamp = strips(.{ .{ 48, 90 }, .{ 64, 90 }, .{ 48, 92 } }, 4);
    pub const hurt = strips(.{ .{ 80, 90 }, .{ 92, 90 }, .{ 64, 92 } }, 3);
    pub const spin = one(48, 33, 4);
    pub const back = one(96, 92, 2);
    pub const death = one(76, 92, 3);
    pub const Jab = enum(u8) { wind, shiver, snap, recover };
    pub const Clamp = enum(u8) { wind, snap, gap, recover };
    pub const Hurt = enum(u8) { hit, dazed };

    fn one(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .glow = true };
    }

    fn strips(at: [3][2]u8, frames: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const a = at[@min(@backingInt(d), 2)];
            var s = one(a[0], a[1], frames);
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }
};
pub const collie = struct {
    pub const w = crab.w;
    pub const feet_up = 7;
    pub const trot = strips(.{ .{ 8, 22 }, .{ 68, 22 }, .{ 32, 24 } }, 4);
    pub const crouch = strips(.{ .{ 24, 22 }, .{ 96, 22 }, .{ 48, 24 } }, 2);
    pub const nip = strips(.{ .{ 32, 22 }, .{ 8, 24 }, .{ 56, 24 } }, 2);
    pub const drive = strips(.{ .{ 40, 22 }, .{ 84, 22 }, .{ 64, 24 } }, 3);
    pub const hurt = strips(.{ .{ 52, 22 }, .{ 16, 24 }, .{ 76, 24 } }, 2);
    pub const whistle = strips(.{ .{ 60, 22 }, .{ 24, 24 }, .{ 84, 24 } }, 2);
    pub const death = crab.one(92, 24, 3);
    pub const Nip = enum(u8) { dart, recover };
    pub const Drive = enum(u8) { wind, gallop };
    pub const Hurt = enum(u8) { hit, dazed };
    pub const Whistle = enum(u8) { lit, dark };
    const strips = crab.strips;
};

pub const banger = struct {
    pub const w = crab.w;
    pub const feet_up = 4;
    pub const walk = crab.strips(.{ .{ 0, 74 }, .{ 16, 74 }, .{ 32, 74 } }, 4);
    pub const hiss = crab.strips(.{ .{ 48, 74 }, .{ 56, 74 }, .{ 64, 74 } }, 2);
    pub const bang = crab.strips(.{ .{ 48, 29 }, .{ 56, 29 }, .{ 64, 29 } }, 2);
    pub const shove = crab.strips(.{ .{ 72, 29 }, .{ 80, 29 }, .{ 88, 29 } }, 2);
    pub const hurt = crab.strips(.{ .{ 72, 74 }, .{ 96, 29 }, .{ 100, 29 } }, 1);
    pub const turn_down_right = crab.one(5, 33, 3);
    pub const turn_right_up = crab.one(17, 33, 3);
    pub const topple = crab.one(29, 33, 2);
    pub const death = crab.one(37, 33, 3);
    pub const Hiss = enum(u8) { braced, snow };
    pub const Bang = enum(u8) { bang, vent };
    pub const Shove = enum(u8) { cock, kick };
};
pub const tripod = struct {
    pub const w = 3;
    pub const feet_up = 4;
    pub const walk = one(60, 3, 3);
    pub const plant = one(82, 3, 1);
    pub const kick = Strips.init(.{
        .down = one(85, 3, 2),
        .up = one(91, 3, 2),
        .right = one(97, 3, 2),
        .left = one(66, 7, 2),
    });
    pub const topple = one(73, 6, 2);
    pub const death = one(79, 6, 3);
    pub const fold = one(97, 6, 1);
    pub const head = strips(.{ .{ 88, 6 }, .{ 48, 7 }, .{ 57, 7 } }, 3, w);
    pub const Kick = enum(u8) { lift, stab };
    pub const Head = enum(u8) { idle, droop, hurt };

    fn one(tx: u8, ty: u8, frames: u8) Strip {
        return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3 };
    }

    fn strips(at: [3][2]u8, frames: u8, width: u8) Strips {
        var out: Strips = undefined;
        for (std.enums.values(Dir)) |d| {
            const a = at[@min(@backingInt(d), 2)];
            var s = one(a[0], a[1], frames);
            s.w = width;
            s.flip = d == .left;
            out.set(d, s);
        }
        return out;
    }

    pub fn chunk_cell(c: usize, r: u32, steep: bool, flip: bool) u32 {
        const at = cell(@intCast(chunk.tx + r), @intCast(chunk.ty + 2 * c + @intFromBool(steep)));
        var out: Cell = @bitCast(glowing(at));
        out.flip = flip;
        return @bitCast(out);
    }
};
pub const pigeonhole = struct {
    pub const w = 4;
    pub const h = 3;
    pub const feet_up = 4;
    pub const roll = tripod.strips(.{ .{ 5, 60 }, .{ 21, 60 }, .{ 37, 60 } }, 4, w);
    pub const spread = taller(.{ 28, 123 }, 1, 146, 150);
    pub const catch_ = taller(.{ 0, 123 }, 2, 130, 138);

    // down at `down`; up and right (left its mirror) reach past the 48 px top: 4 tiles high on
    // row 1
    fn taller(down: [2]u8, frames: u8, up_tx: u8, right_tx: u8) Strips {
        var out = tripod.strips(.{ down, down, down }, frames, w);
        for ([_]Dir{ .up, .right, .left }) |d| {
            var s = out.get(d);
            s.tx = if (d == .up) up_tx else right_tx;
            s.ty = 1;
            s.h = h + 1;
            out.set(d, s);
        }
        return out;
    }
    pub const file = tripod.strips(.{ .{ 8, 123 }, .{ 49, 50 }, .{ 20, 55 } }, 5, w);
    pub const jam = tripod.strips(.{ .{ 32, 123 }, .{ 73, 62 }, .{ 69, 62 } }, 1, w);
    pub const shut = Strip{ .tx = 53, .ty = 60, .frames = 1, .w = w, .h = h };
};
pub const oil = cell(14, 42);
pub const scrap = cell(15, 42);
// Back To Ashes' inferno bomb in flight: a ball of flame, flickering
pub const inferno = [2]u32{ glowing(cell(26, 48)), glowing(cell(27, 48)) };
// Back To Ashes' small fireball, thrown in pairs
pub const fire_ball = [2]u32{ glowing(cell(28, 48)), glowing(cell(29, 48)) };
// a flame standing on the ground or on a burning body, flickering
pub const flame = [3]u32{ glowing(cell(30, 48)), glowing(cell(31, 48)), glowing(cell(32, 48)) };
// the moon sword's mist puffs: per fade stage (fresh, sky, a dithered blue with a purple
// underside) three sizes, glowing like the moon
// the moon sword's level 3 shot: a crescent of mist, convex side leading; left mirrors right
pub const moon_crescent = struct {
    pub const right = glowing(cell(24, 41));
    pub const down = glowing(cell(25, 41));
    pub const up = glowing(cell(25, 42));
};
pub const moon_mist = blk: {
    var out: [3][3]u32 = undefined;
    for (&out, 0..) |*stage, s| for (stage, 0..) |*puff, k| {
        puff.* = glowing(cell(17 + s * 3 + k, 43));
    };
    break :blk out;
};
pub const nova = [3]u32{ glowing(cell(11, 45)), glowing(cell(14, 45)), glowing(cell(17, 45)) };
pub const howl = [3]u32{ cell(11, 55), cell(14, 55), cell(17, 55) };
