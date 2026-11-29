// the world's own sounds, decided per tick and deterministic (a hash of the tick, no rng
// state): birds by day, crickets at night, wind when a gust passes the player (the same
// wind the grass sways in), water near the pond, cicadas in summer choruses.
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
// cicadas sing in choruses, not as a drone: each window of `chorus_ticks` holds a chorus
// by chance (`chorus_percent`), a chorus is a few calls back to back, then quiet
const chorus_ticks = 30 * ticks_per_second;
const chorus_percent = 45;
// a call lasts up to 2.5 s
const call_gap_ticks = 160;
const most_calls = 5;

pub const Where = struct {
    tick: u32,
    hour: f32,
    near_water: bool,
    near_buzz: bool = false,
    // the player's feet in world px
    at: [2]f32,
};

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * ticks_per_second) == 0;
}

// the cicada call starting this tick, if any: higurashi at dawn and dusk, min-min or the
// sizzling abura through the warm day, none at night
fn cicada(tick: u32, hour: f32) ?sfx.Sfx {
    const dawn = hour >= 4.5 and hour < 6;
    const dusk = hour >= 16.5 and hour < 19;
    const warm = hour >= 8 and hour < 16.5;
    if (!dawn and !dusk and !warm) return null;
    const v = mix(tick / chorus_ticks, 5);
    if (v % 100 >= chorus_percent) return null;
    const calls = 2 + (v >> 8) % (most_calls - 1);
    const start = (v >> 12) % (chorus_ticks - most_calls * call_gap_ticks);
    const off = tick % chorus_ticks;
    if (off < start or (off - start) % call_gap_ticks != 0) return null;
    if ((off - start) / call_gap_ticks >= calls) return null;
    if (!warm) return .higurashi;
    return if (v >> 20 & 1 == 0) .cicada else .cicada_abura;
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
    if (cicada(w.tick, w.hour)) |c| out.insert(c);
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

test "cicadas sing in choruses by day, never as a drone, the higurashi at dusk" {
    const t = std.testing;
    const ten_minutes = 10 * 60 * ticks_per_second;
    var noon_calls: u32 = 0;
    var longest_quiet: u32 = 0;
    var last: u32 = 0;
    for (0..ten_minutes) |i| {
        const tick: u32 = @intCast(i);
        const c = cicada(tick, 12) orelse continue;
        try t.expect(c == .cicada or c == .cicada_abura);
        noon_calls += 1;
        longest_quiet = @max(longest_quiet, tick - last);
        last = tick;
    }
    try t.expect(noon_calls >= 20 and noon_calls <= 10 * 20 * most_calls);
    // quiet stretches of at least half a minute between choruses
    try t.expect(longest_quiet >= chorus_ticks);
    var dusk: u32 = 0;
    for (0..ten_minutes) |i| {
        const c = cicada(@intCast(i), 18) orelse continue;
        try t.expectEqual(sfx.Sfx.higurashi, c);
        dusk += 1;
    }
    try t.expect(dusk > 0);
    for (0..ten_minutes) |i| try t.expectEqual(@as(?sfx.Sfx, null), cicada(@intCast(i), 23));
}

test "cicada calls never overlap each other" {
    var last: ?u32 = null;
    for (0..20 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        if (cicada(tick, 12) == null) continue;
        if (last) |l| try std.testing.expect(tick - l >= call_gap_ticks);
        last = tick;
    }
}

test "a cicada call ends before the next one of its chorus starts" {
    const synth = @import("engine").synth;
    for ([_]sfx.Sfx{ .cicada, .cicada_abura, .higurashi }) |s| {
        try std.testing.expect(sfx.samples.get(s).len * ticks_per_second <
            call_gap_ticks * synth.rate);
    }
}
