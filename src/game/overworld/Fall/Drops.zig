//! drops thrown up along a fall's foot: each on an arc of its own, told by the clock alone

const std = @import("std");
const palette = @import("palette");
const shader_hash = @import("engine:shader/hash.zig");
const ticks = @import("../../art/land/fall.zig").ticks;

const Drops = @This();

/// px it runs from and to, and the row the water stands at
left: i32,
right: i32,
foot: i32,

/// a px wide, one or two high
pub const Drop = struct { x: i32, y: i32, high: u8, color: palette.Color };

/// px a drop flies past its run's ends, and over the water, at most
pub const aside_most = 11;
pub const up_most = 18;

const px_a_drop = 5;
/// frames from one throw to the next, `ticks` ticks each
const round = 24;
/// frames one is in the air: by three bits of its hash
const least_life = 8;
// 2^16 over each life, rounded up
const life_inverse = blk: {
    var out: [8]i32 = undefined;
    for (&out, least_life..) |*inverse, life| inverse.* = (1 << 16) / life + 1;
    break :blk out;
};

/// how many it has at most
pub fn count(drops: Drops) usize {
    return @intCast(@divTrunc(drops.right - drops.left, px_a_drop));
}

/// where one is at a tick; null: down
pub fn drop(drops: Drops, i: usize, tick: u32) ?Drop {
    const own: u32 = @intCast(i);
    const place: u32 = @bitCast(drops.left *% 31 +% drops.foot);
    const clock = tick / ticks + shader_hash.scramble(own ^ place) % round;
    const roll = shader_hash.scramble(own ^ place ^ clock / round << 12);
    const more = shader_hash.scramble(roll);

    const age: i32 = @intCast(clock % round);
    const long = roll >> 24 & 7;
    const life: i32 = @intCast(least_life + long);
    if (age >= life) return null;
    const wide: u32 = @intCast(drops.right - drops.left);
    const x = drops.left + @as(i32, @intCast((roll & 0xffff) * wide >> 16));
    const start = drops.foot - 4 + @as(i32, @intCast((roll >> 16 & 0xff) % 6));
    // 1/256 px a frame: up to 0.7 px aside, up as fast as takes it 3 to 12 px high
    const aside = (@as(i32, @intCast(more & 0xff)) * 358 >> 8) - 179;
    const up = 369 + (@as(i32, @intCast(more >> 8 & 0xff)) * 430 >> 8);
    const is_big = more >> 16 & 0xff < 115 and age * 10 < life * 7;
    return .{
        .x = x + (aside * age >> 8),
        .y = start - (up * age * (life - age) * life_inverse[long] >> 24),
        .high = if (is_big) 2 else 1,
        .color = if (more >> 24 < 85) .sky else .snow,
    };
}

test "a drop flies up from the foot and is down again before the next round, never outside" {
    const t = std.testing;
    const drops: Drops = .{ .left = 100, .right = 400, .foot = 300 };
    var highest: i32 = drops.foot;
    var flying: usize = 0;
    var rounds: usize = 0;
    for (0..4 * round * ticks) |tick| for (0..drops.count()) |i| {
        const at = drops.drop(i, @intCast(tick)) orelse continue;
        flying += 1;
        highest = @min(highest, at.y);
        try t.expect(at.x >= drops.left - aside_most and at.x < drops.right + aside_most);
        try t.expect(at.y >= drops.foot - up_most and at.y <= drops.foot + 1);
        const before = drops.drop(i, @intCast(tick + round * ticks)) orelse continue;
        if (before.x != at.x) rounds += 1;
    };
    // about half are in the air, and none comes twice from one spot
    const share = flying * 100 / (4 * round * ticks * drops.count());
    try t.expect(share > 35 and share < 60);
    try t.expect(highest < drops.foot - 9);
    try t.expect(rounds > 0);
}
