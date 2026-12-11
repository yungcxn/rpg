//! sheet cells of the world: weather, items and objects

const cell_file = @import("engine").cell;
const Stamp = @import("ground.zig").Stamp;

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const swaying = cell_file.swaying;
const shimmering = cell_file.shimmering;
const anim = cell_file.anim;

pub const weather = struct {
    pub const drop = cell(3, 43);
    pub const splash = [3]u32{ cell(4, 43), cell(5, 43), cell(6, 43) };
    pub const puddle = [2]u32{ shimmering(cell(7, 43)), shimmering(cell(8, 43)) };
    pub const leaf_frames = 4;
    pub const leaf = [2]u8{ 9, 13 };
    pub const leaf_ty = 43;
};

pub const items = struct {
    pub const lantern = glowing(cell(0, 47));
    pub const apple = cell(1, 47);
    pub const lantern_held = glowing(cell(2, 47));
    pub const slot = cell(3, 47);
    pub const soda = cell(4, 47);
    pub const moon_ring = cell(5, 47);
    pub const plated_ring = cell(6, 47);
    pub const blood_ring = cell(7, 47);
    pub const animal_ring = cell(8, 47);
    pub const thunder_scroll = cell(9, 47);
    pub const fire_scroll = cell(10, 47);
    pub const scare_em = cell(7, 48);
    pub const slowheal = cell(8, 48);
    pub const ragebait = cell(9, 48);
    // the left hand's quickslot marks under its icon: empty, filled, the active one
    pub const pips = [3]u32{ cell(4, 48), cell(5, 48), cell(6, 48) };
};

pub const objects = struct {
    pub const pot = cell(0, 55);
    pub const rock = cell(1, 55);
    pub const bush = swaying(cell(2, 55));
    pub const leaf = cell(3, 55);
    pub const shard = cell(4, 55);
    pub const ripple = anim(5, 55, 2, 10, false);
    pub const fence = [3]u32{ cell(7, 55), cell(8, 55), cell(9, 55) };
    pub const ledge = [3]u32{ cell(0, 56), cell(1, 56), cell(2, 56) };
    pub const bridge = [3]u32{ cell(3, 56), cell(4, 56), cell(5, 56) };
    pub const well = cell(4, 57);
    pub const dish = glowing(cell(6, 57));
};

pub const House = struct { stamp: Stamp, door: u8, windows: []const Window };
pub const Window = struct {
    tx: u8 = 0,
    ty: u8 = 0,
    // 0: a light without glass (the barn's door lamp)
    tiles: u8 = 1,
    x: u8,
    y: u8,
    light: [3]u8,
    radius: u8 = 18,
};
pub const houses = struct {
    pub const a: House = .{
        .stamp = .{ .tx = 80, .ty = 55, .w = 8, .h = 8 },
        .door = 4,
        .windows = &.{
            .{ .tx = 79, .ty = 3, .x = 27, .y = 100, .light = .{ 35, 127, 19 }, .radius = 14 },
            .{ .tx = 79, .ty = 3, .x = 87, .y = 100, .light = .{ 95, 127, 19 }, .radius = 14 },
        },
    };
    pub const b: House = .{
        .stamp = .{ .tx = 62, .ty = 54, .w = 7, .h = 8 },
        .door = 3,
        .windows = &.{
            .{ .tx = 76, .ty = 3, .tiles = 2, .x = 18, .y = 94, .light = .{ 26, 127, 16 } },
            .{ .tx = 76, .ty = 3, .tiles = 2, .x = 78, .y = 94, .light = .{ 86, 127, 16 } },
            .{ .tx = 77, .ty = 3, .x = 20, .y = 54, .light = .{ 28, 115, 53 } },
            .{ .tx = 77, .ty = 3, .x = 76, .y = 54, .light = .{ 84, 115, 53 } },
        },
    };
    pub const c: House = .{
        .stamp = .{ .tx = 69, .ty = 55, .w = 10, .h = 7 },
        .door = 3,
        .windows = &.{
            .{ .tx = 78, .ty = 3, .x = 18, .y = 85, .light = .{ 26, 111, 18 } },
            .{ .tx = 78, .ty = 3, .x = 78, .y = 85, .light = .{ 86, 111, 18 } },
        },
    };
    pub const barn: House = .{
        .stamp = .{ .tx = 89, .ty = 55, .w = 8, .h = 10 },
        .door = 4,
        .windows = &.{
            .{ .tiles = 0, .x = 0, .y = 0, .light = .{ 64, 152, 30 }, .radius = 44 },
        },
    };
};

pub const things = struct {
    pub const sign = cell(0, 50);
    pub const chest = cell(1, 50);
    pub const chest_open = cell(2, 50);
    pub const thorns = cell(3, 50);
    pub const mushrooms = glowing(cell(4, 50));
    pub const firefly = glowing(cell(5, 50));
    pub const cable = glowing(anim(6, 50, 2, 6, false));
    // the Hedgecutter's hedge wall around the bramble (flora.brambles[0]): it rises, then dries
    pub const hedge_rise = [2]u32{ cell(8, 50), cell(9, 50) };
    pub const hedge_dry = cell(10, 50);
    pub const hedge_sag = cell(11, 50);
    pub const hedge_stubs = cell(12, 50);
    pub const lamp = glowing(cell(0, 51));
    pub const vending = glowing(cell(1, 51));
    pub const pole = cell(2, 51);
    pub const car = cell(3, 51);
    // Boulderhead's drop: the rock spikes it raises (Game/weapons/Boulderhead.zig), 1x2 tiles
    // each, per level (field stone earth, hooped stone rock, millstone pale), size and rise frame
    // (agent/workfiles/art/spikes.py drew them)
    pub fn spike(level: u2, size: u2, frame: u2) u32 {
        return cell(spike_tx + @as(u8, size) * spike_frames + frame, spike_ty + @as(u8, level) * 2);
    }
    pub const spike_frames = 3;
    // Millstone roll: the stone rolling across the screen (its furrows turning) or up and down
    // it (the rivets on its rim running) (agent/workfiles/art/millstone_roll.py drew them)
    pub const rolling = [4]u32{ cell(199, 6), cell(200, 6), cell(201, 6), cell(202, 6) };
    pub const rolling_edge = [2]u32{ cell(203, 6), cell(204, 6) };
    const spike_tx = 199;
    const spike_ty = 0;
};
