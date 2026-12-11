//! sheet cells of effects: oil and scrap sprays, fire, the moon sword's mist, nova and howl

const cell_file = @import("engine").cell;

const cell = cell_file.cell;
const glowing = cell_file.glowing;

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
