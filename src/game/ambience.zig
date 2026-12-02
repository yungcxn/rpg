// the world's own sounds, decided per tick and deterministic (a hash of the tick, no rng
// state). beds that never loop under everything (`engine.bed`): air that swells with the
// gusts the grass sways in, leaves by the forest, water by the pond, the night insects,
// wind moaning at the cliffs, the hum of old machines by the relics, rain. on top, short
// calls, each a little off in pitch and loudness: bird songs strung from syllables by day,
// crickets at night, cicadas in summer choruses; by place water lapping and frogs at the
// pond, the cable's hum and sparks, a woodpecker and an owl from the forest, creaks and
// ticks of old metal, each quieter the farther away. the room (echo) follows the place.
const std = @import("std");
const engine = @import("engine");
const wind = engine.wind;
const sfx = @import("sfx.zig");
const weather = @import("weather.zig");
const world = @import("world.zig");

const ticks_per_second = 60;
const cricket_every = 2;
const water_every = 2;
const buzz_ticks = 24;
const spark_every = 3;
// cicadas sing in choruses, not as a drone: each window of `chorus_ticks` holds a chorus
// by chance (`chorus_percent`), a chorus is a few calls back to back, then quiet
const chorus_ticks = 30 * ticks_per_second;
const chorus_percent = 45;
// a call lasts up to 2.5 s
const call_gap_ticks = 160;
const most_calls = 5;

// how far sources are heard: px for water and the cable, tiles for places
const water_heard = 96.0;
const buzz_heard = 96.0;
const woodpecker_heard = 9;
const owl_heard = 14;
const relic_heard = 6;
const frog_every = 2;
const woodpecker_every = 14;
const owl_every = 10;
const ping_every = 6;
const creak_every = 14;

pub const far = world.far;
// rain this strong hushes birds, cicadas and crickets and brings out the frogs
const quiet_in_rain = 0.3;
const drip_every = 1;
const near_strike = 0.6;
const fog_muffle = 0.4;
// one shots wander this far in pitch (1/`sfx.pitch_unit` of the speed) and down in gain
const pitch_jitter = 6;
const gain_jitter = 0.25;

// bird songs: two singers, each slot of their own length may hold a song of one species,
// more at dawn; syllables `syllable_gap` ticks apart (doves slower)
const singers = [_]u32{ 150, 230 };
const dawn_percent = 80;
const day_percent = 45;
const evening_percent = 60;
const song_pitch = 14;
const most_syllables = 6;
const coo_gap = 42;
const trill_gap = 20;

pub const Bed = enum { air, leaves, water, insects, cliff, hum, rain };
pub const Levels = std.enums.EnumArray(Bed, engine.Audio.Level);
pub const Room = engine.Audio.Room;

// what each bed sounds like (`engine.bed`); levels set per tick by `sounds`
pub const beds = std.enums.EnumArray(Bed, engine.bed.Spec).init(.{
    .air = .{ .freq = 380, .q = 0.6, .low = true, .swell_hz = 0.15, .swell = 0.7, .level = 0.25 },
    .leaves = .{
        .freq = 3800,
        .q = 0.8,
        .swell_hz = 0.6,
        .swell = 0.85,
        .sweep = 0.15,
        .level = 0.12,
    },
    .water = .{
        .freq = 650,
        .q = 1.2,
        .swell_hz = 0.4,
        .swell = 0.6,
        .flutter_hz = 5,
        .flutter = 0.35,
        .level = 0.4,
    },
    .insects = .{
        .freq = 4600,
        .q = 14,
        .swell_hz = 0.08,
        .swell = 0.8,
        .flutter_hz = 24,
        .flutter = 0.9,
        .level = 0.6,
    },
    .cliff = .{ .freq = 900, .q = 7, .swell_hz = 0.12, .swell = 0.9, .sweep = 0.35, .level = 0.9 },
    .hum = .{ .freq = 110, .q = 2, .swell_hz = 0.07, .swell = 0.6, .width = 0.3, .level = 1 },
    .rain = .{ .freq = 5000, .q = 0.5, .swell_hz = 0.3, .swell = 0.3, .level = 0.1 },
});
// tiles a bed is heard from its place
const leaves_heard = 8;
const water_bed_heard = 7;
const cliff_heard = 6;
const hum_heard = 5;

// the echo by place: the open field (the old console room), the forest close and damped,
// a slap off the cliff faces, long ringing metal by the relics
const meadow_room: Room = .{};
const forest_room: Room = .{ .delay_ms = 45, .feedback = 0.3, .wet = 0.25, .damp = 0.75 };
const cliff_room: Room = .{ .delay_ms = 150, .feedback = 0.3, .wet = 0.35, .damp = 0.45 };
const relic_room: Room = .{ .delay_ms = 190, .feedback = 0.5, .wet = 0.35, .damp = 0.25 };
const forest_room_heard = 5;
const cliff_room_heard = 4;
const relic_room_heard = 4;

fn gain_of(share: f32) u8 {
    return @intFromFloat(@round(std.math.clamp(share, 0, 1) * sfx.full));
}

pub const Where = struct {
    tick: u32,
    hour: f32,
    // world px from the listener to the nearest pond water and live cable end, if any
    water: ?[2]f32 = null,
    buzz: ?[2]f32 = null,
    // tiles to each place, and the side the forest lies on
    near: world.Near = @splat(far),
    forest_pan: i8 = 0,
    weather: weather.State = .{},
    // the player's feet in world px
    at: [2]f32,
};

pub const Heard = struct {
    set: sfx.Set = .empty,
    gain: sfx.Gains = .initFill(sfx.full),
    pan: sfx.Pans = .initFill(0),
    pitch: sfx.Pitches = .initFill(0),
    beds: Levels = .initFill(.{}),
    room: Room = .{},
    tick: u32 = 0,

    // a one shot, a little off in pitch and loudness each time
    fn add(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8) void {
        h.add_pitched(s, gain, pan, 0);
    }

    fn add_pitched(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i32) void {
        const v = mix(h.tick, @as(u32, @backingInt(s)) + 100);
        const off: i32 = @as(i32, @intCast(v % (2 * pitch_jitter + 1))) - pitch_jitter;
        const down = @as(f32, @floatFromInt(v >> 8 & 255)) / 255 * gain_jitter;
        const g = gain_of(@as(f32, @floatFromInt(gain)) / sfx.full * (1 - down));
        h.put(s, g, pan, @intCast(std.math.clamp(pitch + off, -127, 127)));
    }

    fn put(h: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
        h.set.insert(s);
        h.gain.set(s, gain);
        h.pan.set(s, pan);
        h.pitch.set(s, pitch);
    }

    // a source at offset d from the listener, heard up to `reach` px
    fn add_at(h: *Heard, s: sfx.Sfx, d: [2]f32, reach: f32) void {
        h.add(s, falloff(@sqrt(d[0] * d[0] + d[1] * d[1]), reach), sfx.pan_of(d[0]));
    }

    fn bed(h: *Heard, b: Bed, share: f32, pan: i8) void {
        h.beds.set(b, .{ .gain = gain_of(share), .pan = pan });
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

// `falloff` as a share 0..1, by tiles to a place
fn closeness(tiles: u8, reach: f32) f32 {
    return @as(f32, @floatFromInt(falloff(@floatFromInt(tiles), reach))) / sfx.full;
}

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * ticks_per_second) == 0;
}

// the snapped cable's frayed end crackles this tick (the game throws its sparks then too)
pub fn cable_spark(tick: u32) bool {
    return chance(tick, 4, spark_every);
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

pub const Syllable = struct { sfx: sfx.Sfx, pan: i8, pitch: i32 };

// the bird syllable singer `who` starts this tick, if any. a slot holds one song of one
// species, sung by one bird (its own pitch and side): whistles rising and falling, tee-chu
// pairs, trills, or a dove's coos
pub fn song(tick: u32, hour: f32, who: usize) ?Syllable {
    const slot = singers[who];
    const percent: u32 =
        if (hour < 8) dawn_percent else if (hour < 17) day_percent else evening_percent;
    const v = mix(tick / slot, @intCast(20 + who));
    if (v % 100 >= percent) return null;
    const species = v >> 7 & 3;
    const gap: u32 = switch (species) {
        2 => trill_gap,
        3 => coo_gap,
        else => 8 + (v >> 9) % 5,
    };
    const most: u32 = switch (species) {
        2 => 2,
        3 => 3,
        else => most_syllables,
    };
    const count = @min(2 + (v >> 12) % (most - 1), (slot - 1) / gap);
    const start = (v >> 16) % (slot - count * gap);
    const off = tick % slot;
    if (off < start or (off - start) % gap != 0) return null;
    const k = (off - start) / gap;
    if (k >= count) return null;
    const bits = v >> 20;
    const s: sfx.Sfx = switch (species) {
        0 => if (bits >> @intCast(k % 8) & 1 == 0) .tweet_up else .tweet_down,
        1 => if (k % 2 == 0) .tee else .chu,
        2 => .trill,
        else => .coo,
    };
    const own: i32 = @divTrunc(@as(i32, @intCast(v >> 24 & 31)) * 2 * song_pitch, 31) - song_pitch;
    return .{ .sfx = s, .pan = scatter(v >> 3), .pitch = own };
}

// 0..1: how much of the night it is (in at dusk, out before dawn)
fn nightness(hour: f32) f32 {
    if (hour >= 21 or hour < 4) return 1;
    if (hour >= 19.5) return (hour - 19.5) / 1.5;
    if (hour < 5) return 5 - hour;
    return 0;
}

// the room blended by how close the forest, the cliffs and the relics are; the open
// field takes the rest
fn room_of(near: world.Near) Room {
    const parts = [_]struct { Room, f32 }{
        .{ forest_room, closeness(near[@backingInt(world.Place.forest)], forest_room_heard) },
        .{ cliff_room, closeness(near[@backingInt(world.Place.cliff)], cliff_room_heard) },
        .{ relic_room, closeness(near[@backingInt(world.Place.relic)], relic_room_heard) },
    };
    var sum: f32 = 0;
    for (parts) |p| sum += p[1];
    const scale = if (sum > 1) 1 / sum else 1;
    const open = 1 - @min(sum, 1);
    var r: Room = .{
        .delay_ms = meadow_room.delay_ms * open,
        .feedback = meadow_room.feedback * open,
        .wet = meadow_room.wet * open,
        .damp = meadow_room.damp * open,
    };
    for (parts) |p| {
        const k = p[1] * scale;
        r.delay_ms += p[0].delay_ms * k;
        r.feedback += p[0].feedback * k;
        r.wet += p[0].wet * k;
        r.damp += p[0].damp * k;
    }
    return r;
}

fn set_beds(out: *Heard, w: Where, blow: f32) void {
    const windy = w.weather.of(.windy);
    const rain = w.weather.rain();
    const near = w.near;
    const forest = closeness(near[@backingInt(world.Place.forest)], leaves_heard);
    const water = closeness(near[@backingInt(world.Place.water)], water_bed_heard);
    const cliff = closeness(near[@backingInt(world.Place.cliff)], cliff_heard);
    const relic = closeness(near[@backingInt(world.Place.relic)], hum_heard);
    const water_pan = if (w.water) |d| sfx.pan_of(d[0]) else 0;
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    out.bed(.air, 0.3 + 0.5 * blow + 0.6 * windy, 0);
    out.bed(.leaves, forest * (0.35 + 0.5 * blow + 0.4 * windy), w.forest_pan);
    out.bed(.water, water, water_pan);
    out.bed(.insects, nightness(w.hour) * dry * 0.6, 0);
    out.bed(.cliff, cliff * (0.3 + 0.5 * blow + 0.8 * windy), 0);
    out.bed(.hum, relic * 0.8, 0);
    out.bed(.rain, rain, 0);
}

pub fn sounds(w: Where) Heard {
    var out: Heard = .{ .tick = w.tick };
    const day = w.hour >= 5.5 and w.hour < 19.5;
    const night = w.hour >= 21 or w.hour < 4.5;
    const evening_on = w.hour >= 18.5 or w.hour < 5;
    const rain = w.weather.rain();
    const windy = w.weather.of(.windy);
    const around = scatter(mix(w.tick, 10));
    // birds, cicadas and crickets keep quiet in the rain, frogs come out
    if (day and rain < quiet_in_rain) for (0..singers.len) |who| {
        if (song(w.tick, w.hour, who)) |y| out.add_pitched(y.sfx, sfx.full, y.pan, y.pitch);
    };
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
    // a live cable hums steadily (no wander: a hum holds), now and then the frayed end
    // sparks
    if (within(w.buzz, buzz_heard)) |d| {
        if (w.tick % buzz_ticks == 0) {
            const g = falloff(@sqrt(d[0] * d[0] + d[1] * d[1]), buzz_heard);
            out.put(.buzz, g, sfx.pan_of(d[0]), 0);
        }
        if (cable_spark(w.tick)) out.add_at(.spark, d, buzz_heard);
    }
    const forest_tiles = w.near[@backingInt(world.Place.forest)];
    const forest: f32 = @floatFromInt(forest_tiles);
    if (w.hour >= 7 and w.hour < 17 and rain < quiet_in_rain and forest_tiles < woodpecker_heard and
        chance(w.tick, 7, woodpecker_every))
        out.add(.woodpecker, falloff(forest, woodpecker_heard), w.forest_pan);
    if (night and forest_tiles < owl_heard and chance(w.tick, 8, owl_every))
        out.add(.owl, falloff(forest, owl_heard), w.forest_pan);
    // old metal ticks as it cools and creaks, more in the wind
    const relic_tiles = w.near[@backingInt(world.Place.relic)];
    if (relic_tiles < relic_heard) {
        const g = falloff(@floatFromInt(relic_tiles), relic_heard);
        if (chance(w.tick, 13, ping_every)) out.add(.ping, g, scatter(mix(w.tick, 14)));
        const creaks: u32 = if (windy > 0.3) creak_every / 2 else creak_every;
        if (chance(w.tick, 15, creaks)) out.add(.creak, g, scatter(mix(w.tick, 16)));
    }
    if (rain > quiet_in_rain and chance(w.tick, 11, drip_every))
        out.add(.drip, gain_of(rain), around);
    if (weather.thunder(w.weather, w.tick)) |near| {
        const s: sfx.Sfx = if (near > near_strike) .thunder_near else .thunder;
        out.add(s, gain_of(0.5 + near * 0.5), scatter(mix(w.tick, 12)));
    }
    // the same wind the grass sways in, stronger in a windy spell
    const blow = @min(1, @abs(wind.gust(w.tick, w.at[0], w.at[1])) * (1 + windy));
    set_beds(&out, w, blow);
    out.room = room_of(w.near);
    // fog muffles the world (the player's own sounds are not ambience)
    const fog = w.weather.of(.fog);
    if (fog > 0) {
        const keep = 1 - fog_muffle * fog;
        var it = out.set.iterator();
        while (it.next()) |s| {
            const g: f32 = @floatFromInt(out.gain.get(s));
            out.gain.set(s, @intFromFloat(g * keep));
        }
        for (&out.beds.values) |*l| l.gain = @intFromFloat(@as(f32, @floatFromInt(l.gain)) * keep);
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
    var birds: u32 = 0;
    for (syllables) |y| birds += noon.get(y);
    try t.expect(birds >= 10);
    try t.expectEqual(@as(u32, 0), noon.get(.cricket));
    try t.expectEqual(@as(u32, 0), noon.get(.water));
    const night = heard(0, minute, .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } });
    try t.expect(night.get(.cricket) >= 10);
    for (syllables) |y| try t.expectEqual(@as(u32, 0), night.get(y));
    try t.expect(night.get(.water) >= 10);
}

const syllables = [_]sfx.Sfx{ .tweet_up, .tweet_down, .tee, .chu, .trill, .coo };

fn near_to(p: world.Place, tiles: u8) world.Near {
    var n: world.Near = @splat(far);
    n[@backingInt(p)] = tiles;
    return n;
}

fn bed_gain(h: Heard, b: Bed) u8 {
    return h.beds.get(b).gain;
}

test "beds: air always, swelling with the gusts; the rest by place, night and rain" {
    const t = std.testing;
    var lo: u8 = 255;
    var hi: u8 = 0;
    for (0..60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 12, .at = .{ 400, 300 } });
        lo = @min(lo, bed_gain(h, .air));
        hi = @max(hi, bed_gain(h, .air));
        for ([_]Bed{ .leaves, .water, .insects, .cliff, .hum, .rain }) |b|
            try t.expectEqual(@as(u8, 0), bed_gain(h, b));
    }
    try t.expect(lo > 0 and hi > lo + 60);
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var w = noon;
    w.near = near_to(.forest, 1);
    try t.expect(bed_gain(sounds(w), .leaves) > 0);
    w.near = near_to(.water, 0);
    w.water = .{ -40, 0 };
    const pond = sounds(w);
    try t.expect(bed_gain(pond, .water) > 200 and pond.beds.get(.water).pan < 0);
    w.near = near_to(.cliff, 2);
    try t.expect(bed_gain(sounds(w), .cliff) > 0);
    w.near = near_to(.relic, 1);
    try t.expect(bed_gain(sounds(w), .hum) > 0);
    var dark = noon;
    dark.hour = 23;
    try t.expect(bed_gain(sounds(dark), .insects) > 100);
    dark.weather = .{ .kind = .rain, .strength = 1 };
    try t.expectEqual(@as(u8, 0), bed_gain(sounds(dark), .insects));
    try t.expectEqual(@as(u8, 255), bed_gain(sounds(dark), .rain));
}

test "the room follows the place: long by the relics, short and damped in the forest" {
    const t = std.testing;
    const open = room_of(@splat(far));
    try t.expectEqual(meadow_room.delay_ms, open.delay_ms);
    const relic = room_of(near_to(.relic, 0));
    try t.expect(relic.delay_ms > open.delay_ms and relic.feedback > open.feedback);
    const woods = room_of(near_to(.forest, 0));
    try t.expect(woods.delay_ms < open.delay_ms and woods.damp > open.damp);
    const between = room_of(near_to(.relic, 2));
    try t.expect(between.delay_ms > open.delay_ms and between.delay_ms < relic.delay_ms);
}

test "bird songs: syllables come in phrases, phrases differ, each bird its own pitch" {
    const t = std.testing;
    var songs: u32 = 0;
    var shapes = std.AutoHashMapUnmanaged(u64, void).empty;
    defer shapes.deinit(t.allocator);
    var pitches = std.AutoHashMapUnmanaged(i32, void).empty;
    defer pitches.deinit(t.allocator);
    for (0..10 * 60 * ticks_per_second / singers[0]) |slot| {
        var shape: u64 = 0;
        var n: u32 = 0;
        for (0..singers[0]) |o| {
            const tick: u32 = @intCast(slot * singers[0] + o);
            const y = song(tick, 12, 0) orelse continue;
            shape = shape * 8 + @backingInt(y.sfx) - @backingInt(sfx.Sfx.tweet_up) + 1;
            try pitches.put(t.allocator, y.pitch, {});
            n += 1;
        }
        if (n == 0) continue;
        try t.expect(n >= 2);
        songs += 1;
        try shapes.put(t.allocator, shape, {});
    }
    try t.expect(songs >= 30);
    try t.expect(shapes.count() >= 12);
    try t.expect(pitches.count() >= 12);
}

test "one shots wander a little in pitch and loudness" {
    const t = std.testing;
    var pitches = std.AutoHashMapUnmanaged(i8, void).empty;
    defer pitches.deinit(t.allocator);
    var gains = std.AutoHashMapUnmanaged(u8, void).empty;
    defer gains.deinit(t.allocator);
    for (0..5 * 60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 23, .at = .{ 0, 0 } });
        if (!h.set.contains(.cricket)) continue;
        const p = h.pitch.get(.cricket);
        try t.expect(@abs(p) <= pitch_jitter);
        try pitches.put(t.allocator, p, {});
        try gains.put(t.allocator, h.gain.get(.cricket), {});
    }
    try t.expect(pitches.count() >= 8 and gains.count() >= 8);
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
    const woods: Where = .{ .tick = 0, .hour = 10, .near = near_to(.forest, 2), .at = .{ 0, 0 } };
    const woods_day = heard(0, minutes, woods);
    try t.expect(woods_day.get(.woodpecker) >= 5 and woods_day.get(.owl) == 0);
    var woods_late = woods;
    woods_late.hour = 23;
    const woods_night = heard(0, minutes, woods_late);
    try t.expect(woods_night.get(.owl) >= 5 and woods_night.get(.woodpecker) == 0);
    const open: Where = .{ .tick = 0, .hour = 23, .near = near_to(.forest, 30), .at = .{ 0, 0 } };
    const field = heard(0, minutes, open);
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
    var hushed = rainy.get(.cicada) + rainy.get(.cicada_abura);
    for (syllables) |y| hushed += rainy.get(y);
    try t.expectEqual(@as(u32, 0), hushed);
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
        try t.expect(bed_gain(h, .air) <= gain_of(1 - fog_muffle));
    }
}
