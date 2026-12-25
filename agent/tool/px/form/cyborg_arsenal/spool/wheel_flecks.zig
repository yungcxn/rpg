//! what flies off the wheel, another thing a level: the game's own, off the strips' ground

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

pub const Throw = struct {
    level: usize,
    n: usize,
    aim: f64,
    fan: f64,
    speed: f64,
    // the grass it falls on
    floor: f64 = kit.ground,
};

pub fn throw(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Throw) void {
    cyborg_drawn.flecks.throw(c, at, age, seed, .{
        .level = how.level,
        .n = how.n,
        .aim = how.aim,
        .fan = how.fan,
        .speed = how.speed,
        .floor = floor_of(how.level, how.floor),
    });
}

/// only slag falls on the grass it flew up from, the rest on the strips' ground
pub fn floor_of(level: usize, floor: f64) f64 {
    return if (level == 1) floor else kit.ground;
}
