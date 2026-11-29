// the world's own sounds, decided per tick and deterministic (a hash of the tick, no rng
// state): birds by day, crickets at night, wind when a gust passes the player (the same
// wind the grass sways in), cicadas in summer choruses; by place: water lapping and frogs
// at the pond, the cable's hum and sparks, a woodpecker and an owl from the forest, each
// quieter the farther away.
const std = @import("std");
const wind = @import("engine").wind;
const sfx = @import("sfx.zig");
const weather = @import("weather.zig");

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

// how far sources are heard: px for water and the cable, tiles for the forest
const water_heard = 96.0;
const buzz_heard = 96.0;
const woodpecker_heard = 9;
const owl_heard = 14;
const frog_every = 2;
const woodpecker_every = 14;
const owl_every = 10;

pub const far = 255;
// rain this strong hushes birds, cicadas and crickets and brings out the frogs
const quiet_in_rain = 0.3;
const bed_ticks = ticks_per_second;
const drip_every = 1;
const near_strike = 0.6;
const fog_muffle = 0.4;

fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * sfx.full));
}

pub const Where = struct {
    tick: u32,
    hour: f32,
    // world px from the listener to the nearest pond water and live cable end, if any
    water: ?[2]f32 = null,
    buzz: ?[2]f32 = null,
    // tiles to the forest edge, and the side it lies on
    forest: u32 = far,
    forest_pan: i8 = 0,
    weather: weather.State = .{},
    // the player's feet in world px
    at: [2]f32,
};

pub const Heard = struct {
    set: sfx.Set = .empty,
    gain: sfx.Gains = .initFill(sfx.full),
    pan: sfx.Pans = .initFill(0),

    fn add(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8) void {
        h.set.insert(s);
        h.gain.set(s, gain);
        h.pan.set(s, pan);
    }

    // a source at offset d from the listener, heard up to `reach` px
    fn add_at(h: *Heard, s: sfx.Sfx, d: [2]f32, reach: f32) void {
        h.add(s, falloff(@sqrt(d[0] * d[0] + d[1] * d[1]), reach), sfx.pan_of(d[0]));
    }
};

// a side for a sound without a place (a bird somewhere around), fixed per hash
fn scatter(v: u32) i8 {
    const spread: i32 = @intFromFloat(sfx.widest * sfx.side);
    return @intCast(@as(i32, @intCast(v % @as(u32, @intCast(2 * spread + 1)))) - spread);
}

fn within(d: ?[2]f32, reach: f32) ?[2]f32 {
    const v = d orelse return null;
    return if (v[0] * v[0] + v[1] * v[1] < reach * reach) v else null;
}

// louder the nearer: full at 0, falling off squared, silent at `reach`
fn falloff(d: f32, reach: f32) u8 {
    const near = std.math.clamp(1 - d / reach, 0, 1);
    return @intFromFloat(@round(near * near * sfx.full));
}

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

pub fn sounds(w: Where) Heard {
    var out: Heard = .{};
    const day = w.hour >= 5.5 and w.hour < 19.5;
    const night = w.hour >= 21 or w.hour < 4.5;
    const evening_on = w.hour >= 18.5 or w.hour < 5;
    const rain = w.weather.rain();
    const windy = w.weather.of(.windy);
    const around = scatter(mix(w.tick, 10));
    // birds, cicadas and crickets keep quiet in the rain, frogs come out
    if (day and rain < quiet_in_rain and chance(w.tick, 1, bird_every)) {
        const calls = [_]sfx.Sfx{ .bird, .bird_b, .bird_c, .bird_d };
        out.add(calls[w.tick / 7 % calls.len], sfx.full, around);
    }
    if (night and rain < quiet_in_rain and chance(w.tick, 2, cricket_every))
        out.add(.cricket, sfx.full, around);
    if (rain < quiet_in_rain) if (cicada(w.tick, w.hour)) |c|
        out.add(c, sfx.full, scatter(mix(w.tick / chorus_ticks, 9)));
    if (within(w.water, water_heard)) |d| {
        if (chance(w.tick, 3, water_every)) out.add_at(.water, d, water_heard);
        const frogs = evening_on or rain >= quiet_in_rain;
        const every: u32 = if (rain >= quiet_in_rain) 1 else frog_every;
        if (frogs and chance(w.tick, 6, every))
            out.add_at(if (w.tick / 11 % 3 == 0) .frog_b else .frog, d, water_heard);
    }
    // a live cable hums steadily, now and then the frayed end sparks
    if (within(w.buzz, buzz_heard)) |d| {
        if (w.tick % buzz_ticks == 0) out.add_at(.buzz, d, buzz_heard);
        if (chance(w.tick, 4, spark_every)) out.add_at(.spark, d, buzz_heard);
    }
    const forest: f32 = @floatFromInt(w.forest);
    if (w.hour >= 7 and w.hour < 17 and rain < quiet_in_rain and w.forest < woodpecker_heard and
        chance(w.tick, 7, woodpecker_every))
        out.add(.woodpecker, falloff(forest, woodpecker_heard), w.forest_pan);
    if (night and w.forest < owl_heard and chance(w.tick, 8, owl_every))
        out.add(.owl, falloff(forest, owl_heard), w.forest_pan);
    // weather beds: one sound a second, the fades overlap into a steady hiss or roar
    if (rain > 0.02 and w.tick % bed_ticks == 0)
        out.add(if (w.tick / bed_ticks % 2 == 0) .rain else .rain_b, gain_of(rain), 0);
    if (rain > quiet_in_rain and chance(w.tick, 11, drip_every))
        out.add(.drip, gain_of(rain), around);
    if (weather.thunder(w.weather, w.tick)) |near| {
        const s: sfx.Sfx = if (near > near_strike) .thunder_near else .thunder;
        out.add(s, gain_of(0.5 + near * 0.5), scatter(mix(w.tick, 12)));
    }
    if (windy > 0.02 and w.tick % bed_ticks == 0) out.add(.gale, gain_of(windy), 0);
    // the same wind the grass sways in, stronger in a windy spell
    const scale = 1 + windy;
    const now = wind.gust(w.tick, w.at[0], w.at[1]) * scale;
    const before = wind.gust(w.tick -% 1, w.at[0], w.at[1]) * scale;
    if (now >= gust_heard and before < gust_heard) out.add(.wind, sfx.full, 0);
    // fog muffles the world (the player's own sounds are not ambience)
    const fog = w.weather.of(.fog);
    if (fog > 0) {
        var it = out.set.iterator();
        while (it.next()) |s| {
            const g: f32 = @floatFromInt(out.gain.get(s));
            out.gain.set(s, @intFromFloat(g * (1 - fog_muffle * fog)));
        }
    }
    return out;
}

fn heard(from: u32, ticks: u32, where: Where) std.enums.EnumArray(sfx.Sfx, u32) {
    var n = std.enums.EnumArray(sfx.Sfx, u32).initFill(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        var it = sounds(w).set.iterator();
        while (it.next()) |s| n.getPtr(s).* += 1;
    }
    return n;
}

test "birds by day, crickets at night, water only near water" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon = heard(0, minute, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } });
    const birds = noon.get(.bird) + noon.get(.bird_b) + noon.get(.bird_c) + noon.get(.bird_d);
    try t.expect(birds >= 5);
    try t.expectEqual(@as(u32, 0), noon.get(.cricket));
    try t.expectEqual(@as(u32, 0), noon.get(.water));
    const night = heard(0, minute, .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } });
    try t.expect(night.get(.cricket) >= 10);
    try t.expectEqual(@as(u32, 0), night.get(.bird));
    try t.expect(night.get(.water) >= 10);
}

test "wind is heard a few times a minute, once per gust" {
    const where: Where = .{ .tick = 0, .hour = 12, .at = .{ 400, 300 } };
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

test "places: frogs and water louder nearer the pond, woodpecker by day and owl at night" {
    const t = std.testing;
    const minutes = 5 * 60 * ticks_per_second;
    const pond: Where = .{ .tick = 0, .hour = 22, .water = .{ 16, 0 }, .at = .{ 0, 0 } };
    const pond_night = heard(0, minutes, pond);
    try t.expect(pond_night.get(.frog) + pond_night.get(.frog_b) >= 30);
    var pond_day = pond;
    pond_day.hour = 12;
    const pond_noon = heard(0, minutes, pond_day);
    try t.expectEqual(@as(u32, 0), pond_noon.get(.frog) + pond_noon.get(.frog_b));
    const dry = heard(0, minutes, .{ .tick = 0, .hour = 22, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), dry.get(.frog) + dry.get(.water));
    const woods: Where = .{ .tick = 0, .hour = 10, .forest = 2, .at = .{ 0, 0 } };
    const woods_day = heard(0, minutes, woods);
    try t.expect(woods_day.get(.woodpecker) >= 5 and woods_day.get(.owl) == 0);
    var woods_late = woods;
    woods_late.hour = 23;
    const woods_night = heard(0, minutes, woods_late);
    try t.expect(woods_night.get(.owl) >= 5 and woods_night.get(.woodpecker) == 0);
    const field = heard(0, minutes, .{ .tick = 0, .hour = 23, .forest = 30, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), field.get(.owl));
}

test "falloff: full at the source, quieter away, silent at the reach" {
    const t = std.testing;
    try t.expectEqual(@as(u8, sfx.full), falloff(0, 6));
    try t.expect(falloff(2, 6) < sfx.full and falloff(2, 6) > falloff(4, 6));
    try t.expectEqual(@as(u8, 0), falloff(6, 6));
    try t.expectEqual(@as(u8, 0), falloff(9, 6));
}

test "sounds from a place come from its side, louder nearer" {
    const t = std.testing;
    var left: ?Heard = null;
    var right: ?Heard = null;
    for (0..10 * 60 * ticks_per_second) |i| {
        const tick: u32 = @intCast(i);
        const far_left: [2]f32 = .{ -60, 0 };
        const l = sounds(.{ .tick = tick, .hour = 22, .water = far_left, .at = .{ 0, 0 } });
        if (l.set.contains(.water)) left = l;
        const near_right: [2]f32 = .{ 20, 10 };
        const r = sounds(.{ .tick = tick, .hour = 22, .water = near_right, .at = .{ 0, 0 } });
        if (r.set.contains(.water)) right = r;
    }
    try t.expect(left.?.pan.get(.water) < 0 and right.?.pan.get(.water) > 0);
    try t.expect(left.?.gain.get(.water) < right.?.gain.get(.water));
}

test "weather: rain hushes the birds and hisses, storms thunder, fog muffles" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var wet = noon;
    wet.weather = .{ .kind = .rain, .strength = 1 };
    const rainy = heard(0, minute, wet);
    const hushed = rainy.get(.bird) + rainy.get(.cicada) + rainy.get(.cicada_abura);
    try t.expectEqual(@as(u32, 0), hushed);
    try t.expect(rainy.get(.rain) + rainy.get(.rain_b) >= 59);
    try t.expect(rainy.get(.drip) >= 20);
    var stormy = noon;
    stormy.weather = .{ .kind = .storm, .strength = 1 };
    const s = heard(0, 3 * minute, stormy);
    try t.expect(s.get(.thunder) + s.get(.thunder_near) >= 6);
    var foggy = noon;
    foggy.weather = .{ .kind = .fog, .strength = 1 };
    for (0..minute) |i| {
        foggy.tick = @intCast(i);
        const h = sounds(foggy);
        var it = h.set.iterator();
        while (it.next()) |x| try t.expect(h.gain.get(x) < sfx.full);
    }
}
