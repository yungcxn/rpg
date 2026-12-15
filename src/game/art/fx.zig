//! sheet cells of effects: oil, scrap and poison sprays, fire, the moon sword's mist, nova and howl

const EngineSheetStrip = @import("engine:sheet/Strip.zig");

const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const oil = engine_sheet_cell.at(14, 42);
pub const scrap = engine_sheet_cell.at(15, 42);
// Fallow's poison drop, picked by its motion (fx/particles.zig drop_cell): per aim up, up
// right, right, down right, down a long and a short streak, the round drop, the splash's droplet
pub const poison_drop: EngineSheetStrip = .{ .tx = 40, .ty = 41, .frames = 12, .h = 1 };
// Back To Ashes' inferno bomb in flight: a ball of flame, flickering
pub const inferno = [2]u32{
    engine_sheet_cell.glowing(engine_sheet_cell.at(26, 48)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(27, 48)),
};
// Back To Ashes' small fireball, thrown in pairs
pub const fire_ball = [2]u32{
    engine_sheet_cell.glowing(engine_sheet_cell.at(28, 48)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(29, 48)),
};
// a flame standing on the ground or on a burning body, flickering
pub const flame = [3]u32{
    engine_sheet_cell.glowing(engine_sheet_cell.at(30, 48)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(31, 48)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(32, 48)),
};
// the moon sword's mist puffs: per fade stage (fresh, sky, a dithered blue with a purple
// underside) three sizes, glowing like the moon
// the moon sword's level 3 shot: a crescent of mist, convex side leading; left mirrors right
pub const moon_crescent = struct {
    pub const right = engine_sheet_cell.glowing(engine_sheet_cell.at(24, 41));
    pub const down = engine_sheet_cell.glowing(engine_sheet_cell.at(25, 41));
    pub const up = engine_sheet_cell.glowing(engine_sheet_cell.at(25, 42));
};
pub const moon_mist = blk: {
    var out: [3][3]u32 = undefined;
    for (&out, 0..) |*stage, s| for (stage, 0..) |*puff, k| {
        puff.* = engine_sheet_cell.glowing(engine_sheet_cell.at(17 + s * 3 + k, 43));
    };
    break :blk out;
};
pub const nova = [3]u32{
    engine_sheet_cell.glowing(engine_sheet_cell.at(11, 45)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(14, 45)),
    engine_sheet_cell.glowing(engine_sheet_cell.at(17, 45)),
};
pub const howl = [3]u32{
    engine_sheet_cell.at(11, 55),
    engine_sheet_cell.at(14, 55),
    engine_sheet_cell.at(17, 55),
};
