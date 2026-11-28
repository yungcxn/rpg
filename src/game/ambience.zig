// the world's own sounds, decided per tick and deterministic (a hash of the tick, no rng
// state): birds by day, crickets at night, wind when a gust passes the player (the same
// wind the grass sways in), water near the pond.
const std = @import("std");
const wind = @import("engine").wind;
const sfx = @import("sfx.zig");

// mean seconds between sounds
const bird_every = 4;
const cricket_every = 2;
const water_every = 2;
const ticks_per_second = 60;
const buzz_ticks = 24;
const spark_every = 3;
// a gust this strong at the player is heard
const gust_heard = 0.8;

pub const Where = struct {
    tick: u32,
    hour: f32,
    near_water: bool,
    near_buzz: bool = false,
    // the player's feet in world px
    at: [2]f32,
};

fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    var v = tick *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    v ^= v >> 12;
    return v % (every_seconds * ticks_per_second) == 0;
}

pub fn sounds(w: Where) sfx.Set {
    var out: sfx.Set = .empty;
    const day = w.hour >= 5.5 and w.hour < 19.5;
    const night = w.hour >= 21 or w.hour < 4.5;
    if (day and chance(w.tick, 1, bird_every)) {
        const calls = [_]sfx.Sfx{ .bird, .bird_b, .bird_c, .bird_d };
        out.insert(calls[w.tick / 7 % calls.len]);
    }
    if (night and chance(w.tick, 2, cricket_every)) out.insert(.cricket);
    if (w.near_water and chance(w.tick, 3, water_every)) out.insert(.water);
    // a live cable hums steadily
    if (w.near_buzz and w.tick % buzz_ticks == 0) out.insert(.buzz);
    // now and then the frayed end sparks
    if (w.near_buzz and chance(w.tick, 4, spark_every)) out.insert(.spark);
    const now = wind.gust(w.tick, w.at[0], w.at[1]);
    const before = wind.gust(w.tick -% 1, w.at[0], w.at[1]);
    if (now >= gust_heard and before < gust_heard) out.insert(.wind);
    return out;
}

fn heard(from: u32, ticks: u32, where: Where) std.enums.EnumArray(sfx.Sfx, u32) {
    var n = std.enums.EnumArray(sfx.Sfx, u32).initFill(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        var it = sounds(w).iterator();
        while (it.next()) |s| n.getPtr(s).* += 1;
    }
    return n;
}

test "birds by day, crickets at night, water only near water" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon = heard(0, minute, .{ .tick = 0, .hour = 12, .near_water = false, .at = .{ 0, 0 } });
    const birds = noon.get(.bird) + noon.get(.bird_b) + noon.get(.bird_c) + noon.get(.bird_d);
    try t.expect(birds >= 5);
    try t.expectEqual(@as(u32, 0), noon.get(.cricket));
    try t.expectEqual(@as(u32, 0), noon.get(.water));
    const night = heard(0, minute, .{ .tick = 0, .hour = 23, .near_water = true, .at = .{ 0, 0 } });
    try t.expect(night.get(.cricket) >= 10);
    try t.expectEqual(@as(u32, 0), night.get(.bird));
    try t.expect(night.get(.water) >= 10);
}

test "wind is heard a few times a minute, once per gust" {
    const where: Where = .{ .tick = 0, .hour = 12, .near_water = false, .at = .{ 400, 300 } };
    const n = heard(0, 60 * 60, where);
    try std.testing.expect(n.get(.wind) >= 1 and n.get(.wind) <= 30);
}
