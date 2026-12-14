//! the integer rule of a roll: whole pixels a tick, cut short by the gap ahead

const Knock = @This();

moved: i32,
stopped: bool,

pub fn step(speed: i32, gap: i32) Knock {
    return .{ .moved = @min(speed, @max(gap, 0)), .stopped = gap < speed };
}

pub fn slam_tick(speed: i32, gap: i32) i32 {
    return @divFloor(gap, speed);
}

pub fn travelled(speed: i32, gap: i32, ticks: i32) i32 {
    var left = gap;
    var total: i32 = 0;
    var k: i32 = 0;
    while (k < ticks) : (k += 1) {
        const moved_by = step(speed, left);
        total += moved_by.moved;
        left -= moved_by.moved;
    }
    return total;
}
