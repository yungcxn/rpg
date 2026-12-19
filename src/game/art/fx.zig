//! sheet cells of effects: sprays, fire, the moon sword's mist, nova, howl, Kittygun's rounds

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");

const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

pub const oil = cell.at(14, 42);
pub const scrap = cell.at(15, 42);
// Fallow's poison drop, picked by its motion (fx/particle.zig drop_cell): per aim up, up
// right, right, down right, down a long and a short streak, the round drop, the splash's droplet
pub const poison_drop: SheetStrip = .{ .tx = 40, .ty = 41, .frames = 12, .h = 1 };
// Back To Ashes' inferno bomb in flight: a ball of flame, flickering
pub const inferno = [2]u32{
    cell.glowing(cell.at(26, 48)),
    cell.glowing(cell.at(27, 48)),
};
// Back To Ashes' small fireball, thrown in pairs
pub const fire_ball = [2]u32{
    cell.glowing(cell.at(28, 48)),
    cell.glowing(cell.at(29, 48)),
};
// a flame standing on the ground or on a burning body, flickering
pub const flame = [3]u32{
    cell.glowing(cell.at(30, 48)),
    cell.glowing(cell.at(31, 48)),
    cell.glowing(cell.at(32, 48)),
};
// the moon sword's level 3 shot: a crescent of mist, convex side leading; left mirrors right
pub const moon_crescent = struct {
    pub const right = cell.glowing(cell.at(24, 41));
    pub const down = cell.glowing(cell.at(25, 41));
    pub const up = cell.glowing(cell.at(25, 42));
};
// the moon sword's mist puffs: per fade stage (fresh, sky, a dithered blue with a purple
// underside) three sizes
pub const moon_mist = blk: {
    var out: [3][3]u32 = undefined;
    for (&out, 0..) |*stage, s| for (stage, 0..) |*puff, k| {
        puff.* = cell.glowing(cell.at(17 + s * 3 + k, 43));
    };
    break :blk out;
};
pub const nova = [3]u32{
    cell.glowing(cell.at(11, 45)),
    cell.glowing(cell.at(14, 45)),
    cell.glowing(cell.at(17, 45)),
};
pub const howl = [3]u32{
    cell.at(11, 55),
    cell.at(14, 55),
    cell.at(17, 55),
};

// Kittygun's rounds per heading, up to down by 22.5 degrees (left mirrors them): the burst's
// tracer, level 3's slug and the shotgun's pellet, each smeared back along its flight
// (agent/workfiles/art/kittygun/)
pub const bullet: SheetStrip = .{ .tx = 80, .ty = 0, .frames = 9, .h = 1, .glow = true };
pub const slug: SheetStrip = .{ .tx = 89, .ty = 0, .frames = 9, .h = 1, .glow = true };
pub const pellet: SheetStrip = .{ .tx = 131, .ty = 0, .frames = 9, .h = 1, .glow = true };

// Ebur's arrows per heading as the rounds, a strip a look: the steel tipped arrow nocked on the
// bow, the slowing ember arrow of level 2, the arrow of light of level 3; the piercing shot's
// long arrows on 32 px cells (agent/workfiles/art/ebur/)
pub const arrow: SheetStrip = .{ .tx = 41, .ty = 37, .frames = 9, .h = 1 };
pub const arrow_ember: SheetStrip = .{ .tx = 50, .ty = 37, .frames = 9, .h = 1, .glow = true };
pub const arrow_light: SheetStrip = .{ .tx = 59, .ty = 37, .frames = 9, .h = 1, .glow = true };
pub const piercing: SheetStrip = .{ .tx = 41, .ty = 35, .frames = 9, .w = 2 };
pub const piercing_ember: SheetStrip = .{ .tx = 59, .ty = 35, .frames = 9, .w = 2, .glow = true };
pub const piercing_light: SheetStrip = .{ .tx = 41, .ty = 2, .frames = 9, .w = 2, .glow = true };
// Ebur's draw star on the nocked arrow's tip, its middle at the cell's (agent/workfiles/art/ebur/
// star.txt): levels 1 and 2 four steps each, level 3 eight (view/fight/ebur.zig)
pub const ebur_star: SheetStrip = .{ .tx = 0, .ty = 63, .frames = 16, .w = 2, .glow = true };
pub const ebur_star_middle = 16;

// the flash at the cat's mouth as a round goes: a burst's strobe, a blast's plume (its core
// leaving, then embers)
pub const muzzle_flash = struct {
    pub const Kind = enum(u8) { burst, blast };
    pub const frames = std.EnumArray(Kind, u8).init(.{ .burst = 2, .blast = 3 });
    // each kind's cells: right, down, up (each a quarter turn of right), its frames each
    const first_tx = std.EnumArray(Kind, u8).init(.{ .burst = 100, .blast = 140 });

    /// the flash's frame facing its way, glowing; left mirrors right
    pub fn frame_cell(kind: Kind, facing: SheetStrip.Dir, frame: u32) u32 {
        const turn: u8 = switch (facing) {
            .right, .left => 0,
            .down => 1,
            .up => 2,
        };
        const tx = first_tx.get(kind) + turn * frames.get(kind) + @as(u8, @intCast(frame));
        var shown: layout.Cell = @bitCast(cell.at(tx, 0));
        shown.glow = true;
        shown.flip = facing == .left;
        return @bitCast(shown);
    }

    /// the px in that cell the fire leaves the mouth from
    pub fn mouth(facing: SheetStrip.Dir) [2]u8 {
        return switch (facing) {
            .right => .{ 1, 8 },
            .left => .{ 14, 8 },
            .down => .{ 7, 1 },
            .up => .{ 8, 14 },
        };
    }
};
