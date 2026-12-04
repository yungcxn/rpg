const std = @import("std");
const engine = @import("engine");
const wind = engine.wind;
const call = engine.call;
const air = @import("air.zig");
const calls = @import("calls.zig");
const particles = @import("particles.zig");
const sfx = @import("sfx.zig");
const weather = @import("weather.zig");
const world = @import("world.zig");

const ticks_per_second = 60;
const water_every = 2;
const buzz_ticks = 24;
const spark_every = 3;
const chorus_ticks = 30 * ticks_per_second;
const chorus_percent = 45;
const call_gap_ticks = 160;
const chorus_calls_most = 5;

const water_heard = 96.0;
const buzz_heard = 96.0;
const woodpecker_heard = 9;
const relic_heard = 6;
const forest_callers_heard = 16;
const pond_callers_heard = 14;
const near_loud = 150;
const far_quiet = 65;
const day_salt = 200;
const night_salt = 300;
const bubbles_heard = 56.0;
const bubbles_per_minute = 9;
const bubbles_far = 160.0;
const twig_heard = 8;
const twig_slot = 40 * ticks_per_second;
const twig_percent = 55;
const twig_hush = 45;
const twig_far = 70;
const creak_heard = 7;
const creaks_per_minute = 9;
const creak_far = 40;
const gust_full = 2.0;
const whistle_from = 0.9;
const calm_blow = 0.25;
const rustle_full = 1.5;
const tip_swell = 1.5;
const tip_drive = 0.6;
const cricket_epoch = 90 * ticks_per_second;
const cricket_salt = 60;
const cricket_near = 0.35;
const frog_every = 2;
const woodpecker_every = 14;
const ping_every = 6;
const creak_every = 14;

pub const far = world.far;
const quiet_in_rain = 0.3;
const drip_every = 1;
const near_strike = 0.6;
const fog_muffle = 0.4;
const pitch_jitter = 6;
const gain_jitter = 0.25;

pub const Bed = enum {
    air,
    whistle,
    rustle,
    water,
    insects,
    cliff,
    hum,
    rain,
    cricket_a,
    cricket_b,
    cricket_c,
    cricket_d,
    cricket_e,
};
pub const Levels = std.enums.EnumArray(Bed, engine.Audio.Level);

fn cricket(hz: u16, syllables: u8, on_ms: u8, every_ms: u8, pace: i8, level: u8) engine.Audio.Bed {
    return .{ .cricket = .{
        .hz = hz,
        .syllables = syllables,
        .on_ms = on_ms,
        .every_ms = every_ms,
        .pace = pace,
        .level = level,
    } };
}
pub const Room = engine.Audio.Room;
const crickets = [_]Bed{ .cricket_a, .cricket_b, .cricket_c, .cricket_d, .cricket_e };

pub const beds = std.enums.EnumArray(Bed, engine.Audio.Bed).init(.{
    .air = .{ .noise = .{
        .freq = 380,
        .q = 0.6,
        .low = true,
        .swell = 0.85,
        .sweep = 0.5,
        .driven = true,
        .level = 0.35,
    } },
    .whistle = .{ .noise = .{
        .freq = 1400,
        .q = 16,
        .swell = 1,
        .sweep = 0.25,
        .driven = true,
        .width = 0.4,
        .level = 0.25,
    } },
    .rustle = .{ .rustle = .{ .most = 260, .level = 130 } },
    .water = .{ .noise = .{
        .freq = 650,
        .q = 1.2,
        .swell_hz = 0.4,
        .swell = 0.6,
        .flutter_hz = 5,
        .flutter = 0.35,
        .level = 0.4,
    } },
    .insects = .{ .noise = .{
        .freq = 4600,
        .q = 14,
        .swell_hz = 0.08,
        .swell = 0.8,
        .flutter_hz = 24,
        .flutter = 0.9,
        .level = 0.3,
    } },
    .cliff = .{ .noise = .{
        .freq = 900,
        .q = 7,
        .swell = 0.8,
        .sweep = 0.35,
        .driven = true,
        .level = 0.9,
    } },
    .hum = .{
        .noise = .{ .freq = 110, .q = 2, .swell_hz = 0.07, .swell = 0.6, .width = 0.3, .level = 1 },
    },
    .rain = .{ .noise = .{ .freq = 5000, .q = 0.5, .swell_hz = 0.3, .swell = 0.3, .level = 0.06 } },
    .cricket_a = cricket(4550, 4, 20, 36, -20, 18),
    .cricket_b = cricket(4700, 3, 19, 34, 12, 16),
    .cricket_c = cricket(4850, 4, 21, 37, 0, 17),
    .cricket_d = cricket(4950, 4, 19, 35, -8, 15),
    .cricket_e = cricket(5100, 3, 20, 33, 22, 16),
});
const water_bed_heard = 7;
const cliff_heard = 6;
const hum_heard = 5;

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
    water: ?[2]f32 = null,
    buzz: ?[2]f32 = null,
    near: world.Near = @splat(far),
    forest_pan: i8 = 0,
    weather: weather.State = .{},
    at: [2]f32,
    still: bool = true,
    crowns: air.Crowns = .{},
    scared: bool = false,
    howled: u8 = long_ago,
};
pub const long_ago = std.math.maxInt(u8);
const fox_odds = 3;
const fox_wait = [2]u32{ 90, 190 };
const fox_far = [2]u32{ 200, 240 };

pub fn fox_answer(howl_tick: u32) ?u32 {
    const v = hash(howl_tick, @backingInt(Salt.fox));
    if (v % fox_odds != 0) return null;
    return fox_wait[0] + (v >> 8) % (fox_wait[1] - fox_wait[0] + 1);
}
const Salt = enum(u32) {
    water = 3,
    spark = 4,
    cicada_chorus = 5,
    frog = 6,
    woodpecker = 7,
    cicada_pan = 9,
    drip_pan = 10,
    drip = 11,
    thunder_pan = 12,
    ping = 13,
    ping_pan = 14,
    relic_creak = 15,
    relic_creak_pan = 16,
    bubbles = 17,
    bubbles_call = 18,
    twig = 19,
    twig_call = 20,
    trunk = 21,
    trunk_call = 22,
    trunk_pan = 23,
    twig_pan = 24,
    fox = 25,
};

const calls_per_tick_most = 4;

pub const Calls = struct {
    items: [calls_per_tick_most]call.Event = undefined,
    len: u8 = 0,

    pub fn slice(self: *const Calls) []const call.Event {
        return self.items[0..self.len];
    }
};

pub const Heard = struct {
    set: sfx.Set = .empty,
    gain: sfx.Gains = .initFill(sfx.full),
    pan: sfx.Pans = .initFill(0),
    pitch: sfx.Pitches = .initFill(0),
    beds: Levels = .initFill(.{}),
    room: Room = .{},
    calls: Calls = .{},
    tick: u32 = 0,

    fn add(self: *Heard, s: sfx.Sfx, gain: u8, pan: i8) void {
        self.add_pitched(s, gain, pan, 0);
    }

    fn add_pitched(self: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i32) void {
        const bits = mix(self.tick, @as(u32, @backingInt(s)) + 100);
        const off: i32 = @as(i32, @intCast(bits % (2 * pitch_jitter + 1))) - pitch_jitter;
        const down = @as(f32, @floatFromInt(bits >> 8 & 255)) / 255 * gain_jitter;
        const g = gain_of(@as(f32, @floatFromInt(gain)) / sfx.full * (1 - down));
        self.put(s, g, pan, @intCast(std.math.clamp(pitch + off, -127, 127)));
    }

    fn put(self: *Heard, s: sfx.Sfx, gain: u8, pan: i8, pitch: i8) void {
        self.set.insert(s);
        self.gain.set(s, gain);
        self.pan.set(s, pan);
        self.pitch.set(s, pitch);
    }

    fn add_at(self: *Heard, s: sfx.Sfx, offset: [2]f32, reach: f32) void {
        const distance = @sqrt(offset[0] * offset[0] + offset[1] * offset[1]);
        self.add(s, falloff(distance, reach), sfx.pan_of(offset[0]));
    }

    fn bed(self: *Heard, b: Bed, share: f32, pan: i8) void {
        self.beds.set(b, .{ .gain = gain_of(share), .pan = pan });
    }

    fn call_from(
        self: *Heard,
        c: *const call.Call,
        seed: u32,
        pan: i8,
        away: u8,
        answers: u8,
    ) void {
        if (self.calls.len == calls_per_tick_most) return;
        const gain: u8 = @intCast(near_loud - @as(u32, away) * far_quiet / 255);
        self.calls.items[self.calls.len] =
            .{ .call = c, .seed = seed, .gain = gain, .pan = pan, .far = away, .answers = answers };
        self.calls.len += 1;
    }
};

fn scatter(bits: u32) i8 {
    const spread: i32 = @intFromFloat(sfx.widest * sfx.side);
    return @intCast(@as(i32, @intCast(bits % @as(u32, @intCast(2 * spread + 1)))) - spread);
}

fn within(offset: ?[2]f32, reach: f32) ?[2]f32 {
    const v = offset orelse return null;
    return if (v[0] * v[0] + v[1] * v[1] < reach * reach) v else null;
}

fn falloff(d: f32, reach: f32) u8 {
    const near = std.math.clamp(1 - d / reach, 0, 1);
    return @intFromFloat(@round(near * near * sfx.full));
}

fn closeness(tiles: u8, reach: f32) f32 {
    return @as(f32, @floatFromInt(falloff(@floatFromInt(tiles), reach))) / sfx.full;
}

pub fn call_name(c: *const call.Call) []const u8 {
    inline for (@typeInfo(calls).@"struct".decl_names) |name| {
        const d = &@field(calls, name);
        if (@TypeOf(d.*) == call.Call and d == c) return name;
    }
    return "?";
}

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

fn hash(v0: u32, salt: u32) u32 {
    var v = mix(v0, salt);
    v = (v ^ v >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

fn chance(tick: u32, salt: u32, every_seconds: u32) bool {
    return mix(tick, salt) % (every_seconds * ticks_per_second) == 0;
}

fn poisson(tick: u32, salt: u32, per_minute: f32) bool {
    const p = per_minute / (60 * ticks_per_second);
    return @as(f32, @floatFromInt(hash(tick, salt))) < p * 4294967296.0;
}

fn since_slotted(tick: u32, salt: u32, slot: u32, percent: u32) ?u32 {
    const now = tick / slot;
    for ([2]u32{ now, now -% 1 }) |k| {
        if (k > now) continue;
        const bits = hash(k, salt);
        if (bits % 100 >= percent) continue;
        const at = k * slot + (bits >> 8) % slot;
        if (at <= tick) return tick - at;
    }
    return null;
}

pub fn cable_spark(tick: u32) bool {
    return chance(tick, @backingInt(Salt.spark), spark_every);
}

fn cicada(tick: u32, hour: f32) ?sfx.Sfx {
    const dawn = hour >= Hours.dawn_from and hour < Hours.dawn_to;
    const dusk = hour >= Hours.dusk_from and hour < Hours.dusk_to;
    const warm = hour >= Hours.warm_from and hour < Hours.dusk_from;
    if (!dawn and !dusk and !warm) return null;
    const bits = mix(tick / chorus_ticks, @backingInt(Salt.cicada_chorus));
    if (bits % 100 >= chorus_percent) return null;
    const count = 2 + (bits >> 8) % (chorus_calls_most - 1);
    const start = (bits >> 12) % (chorus_ticks - chorus_calls_most * call_gap_ticks);
    const off = tick % chorus_ticks;
    if (off < start or (off - start) % call_gap_ticks != 0) return null;
    if ((off - start) / call_gap_ticks >= count) return null;
    if (!warm) return .higurashi;
    return if (bits >> 20 & 1 == 0) .cicada else .cicada_abura;
}

fn nightness(hour: f32) f32 {
    if (hour >= Hours.dark_from or hour < Hours.dark_to) return 1;
    if (hour >= Hours.dusk_fade_from) {
        return (hour - Hours.dusk_fade_from) / Hours.dusk_fade_hours;
    }
    if (hour < Hours.dawn_fade_to) return Hours.dawn_fade_to - hour;
    return 0;
}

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

fn set_beds(out: *Heard, where: Where, blow: f32) void {
    const rain = where.weather.rain();
    const near = where.near;
    const water = closeness(near[@backingInt(world.Place.water)], water_bed_heard);
    const cliff = closeness(near[@backingInt(world.Place.cliff)], cliff_heard);
    const relic = closeness(near[@backingInt(world.Place.relic)], hum_heard);
    const water_pan = if (where.water) |d| sfx.pan_of(d[0]) else 0;
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const drive = wind_drive(blow);
    const whistle = (blow - whistle_from) / (gust_full - whistle_from);
    out.beds.set(.air, .{ .gain = sfx.full, .drive = drive });
    out.beds.set(.whistle, .{ .gain = sfx.full, .drive = gain_of(whistle) });
    out.beds.set(.rustle, rustle(where.crowns, blow));
    out.bed(.water, water, water_pan);
    out.bed(.insects, nightness(where.hour) * dry * 0.6, 0);
    out.beds.set(.cliff, .{ .gain = gain_of(cliff), .drive = drive });
    out.bed(.hum, relic * 0.8, 0);
    out.bed(.rain, rain, 0);
}

fn wind_drive(blow: f32) u8 {
    return gain_of(@sqrt(@min(blow, gust_full) / gust_full));
}

fn rustle(c: air.Crowns, blow: f32) engine.Audio.Level {
    const wind_share = std.math.clamp((blow - calm_blow) / (rustle_full - calm_blow), 0, 1);
    const swell = @min(1, c.tipped * tip_swell) * tip_drive;
    return .{
        .gain = gain_of(c.around),
        .pan = @intFromFloat(std.math.clamp(c.side, -1, 1) * sfx.widest * sfx.side),
        .drive = gain_of(wind_share * wind_share + swell),
    };
}

fn warmth(hour: f32, rain: f32) f32 {
    return 21 + 6 * @cos(std.math.tau * (hour - 15) / 24) - 3 * rain;
}

fn dolbear(celsius: f32) u8 {
    return @intFromFloat(std.math.clamp(7.2 * celsius - 32, 0, 255));
}

fn set_crickets(out: *Heard, where: Where, snapped: bool) void {
    const rain = where.weather.rain();
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const pond = closeness(where.near[@backingInt(world.Place.water)], water_bed_heard);
    const sing = nightness(where.hour) * dry * (1 - 0.5 * pond);
    const drive = dolbear(warmth(where.hour, rain));
    const epoch = where.tick / cricket_epoch;
    for (crickets, 0..) |bed, index| {
        const bits = hash(epoch, @intCast(cricket_salt + index));
        const away: f32 = @as(f32, @floatFromInt(bits % 100)) / 100;
        const hushed = snapped or (away < cricket_near and !where.still);
        const share = if (hushed) 0 else sing * (1 - 0.55 * away);
        out.beds.set(bed, .{ .gain = gain_of(share), .pan = scatter(bits >> 8), .drive = drive });
    }
}

fn chorus(hour: f32) f32 {
    const knots = [_]f32{
        0,   0.15, 0.8, 1.9, 2.4, 2.4, 2.0, 1.6, 1.3, 1.1, 1.0, 1.0, 0.9, 0.7, 0.55, 0.5, 0.5,
        0.5, 0.5,  0.5, 0.6, 0.8, 0.9, 1.0, 1.1, 1.2, 1.3, 1.3, 1.3, 1.1, 0.7, 0.3,  0.1, 0,
    };
    const at = (hour - Hours.chorus_from) * 2;
    if (at < 0 or at >= knots.len - 1) return 0;
    const i: usize = @intFromFloat(at);
    const t = at - @as(f32, @floatFromInt(i));
    return knots[i] + (knots[i + 1] - knots[i]) * t;
}

const Hours = struct {
    const dawn_from = 4.5;
    const dawn_to = 6;
    const dusk_from = 16.5;
    const dusk_to = 19;
    const warm_from = 8;
    const dark_from = 21;
    const dark_to = 4;
    const dusk_fade_from = 19.5;
    const dusk_fade_hours = 1.5;
    const dawn_fade_to = 5;
    const night_calls_to = 4.5;
    const frogs_from = 18.5;
    const frogs_to = 5;
    const night_callers_from = 20.5;
    const woodpecker_from = 7;
    const woodpecker_to = 17;
    const chorus_from = 4.0;
};

const Habitat = enum { field, forest, pond, any };

const Caller = struct {
    call: *const call.Call,
    habitat: Habitat,
    per_minute: f32,
    far: [2]u8,
    answered: u8 = 0,
    answers: u8 = 1,
    steady: bool = false,
};
const steady_slot = 30 * ticks_per_second;

const day_callers = [_]Caller{
    .{
        .call = &calls.lark,
        .habitat = .field,
        .per_minute = 1.8,
        .far = .{ 110, 200 },
        .steady = true,
    },
    .{
        .call = &calls.yellowhammer,
        .habitat = .field,
        .per_minute = 1.6,
        .far = .{ 80, 190 },
        .steady = true,
    },
    .{ .call = &calls.pipit, .habitat = .field, .per_minute = 1.2, .far = .{ 80, 200 } },
    .{ .call = &calls.quail, .habitat = .field, .per_minute = 0.8, .far = .{ 70, 190 } },
    .{
        .call = &calls.wren,
        .habitat = .forest,
        .per_minute = 2.4,
        .far = .{ 70, 180 },
        .answered = 45,
    },
    .{ .call = &calls.chaffinch, .habitat = .forest, .per_minute = 2.0, .far = .{ 70, 200 } },
    .{
        .call = &calls.great_tit,
        .habitat = .forest,
        .per_minute = 1.8,
        .far = .{ 70, 200 },
        .answered = 30,
    },
    .{ .call = &calls.blackbird, .habitat = .forest, .per_minute = 1.4, .far = .{ 60, 200 } },
    .{ .call = &calls.pigeon, .habitat = .forest, .per_minute = 1.2, .far = .{ 60, 200 } },
    .{
        .call = &calls.reed_warbler,
        .habitat = .pond,
        .per_minute = 2.6,
        .far = .{ 70, 170 },
        .steady = true,
    },
    .{
        .call = &calls.coot,
        .habitat = .pond,
        .per_minute = 1.6,
        .far = .{ 70, 180 },
        .answered = 35,
    },
    .{
        .call = &calls.crow,
        .habitat = .any,
        .per_minute = 1.0,
        .far = .{ 90, 230 },
        .answered = 50,
        .answers = 2,
    },
};

const night_callers = [_]Caller{
    .{
        .call = &calls.owl,
        .habitat = .forest,
        .per_minute = 0.9,
        .far = .{ 70, 190 },
        .answered = 40,
    },
    .{
        .call = &calls.ke_wick,
        .habitat = .forest,
        .per_minute = 0.7,
        .far = .{ 80, 200 },
        .answered = 85,
        .answers = 3,
    },
    .{
        .call = &calls.fox,
        .habitat = .any,
        .per_minute = 0.3,
        .far = .{ 170, 240 },
        .answered = 25,
    },
    .{ .call = &calls.nightjar, .habitat = .field, .per_minute = 1.0, .far = .{ 110, 200 } },
    .{ .call = &calls.steps, .habitat = .forest, .per_minute = 1.0, .far = .{ 90, 170 } },
    .{ .call = &calls.quail, .habitat = .field, .per_minute = 0.6, .far = .{ 90, 200 } },
    .{ .call = &calls.reed_warbler, .habitat = .pond, .per_minute = 0.8, .far = .{ 60, 170 } },
    .{ .call = &calls.coot, .habitat = .pond, .per_minute = 0.5, .far = .{ 60, 180 } },
};

fn habitats(where: Where) std.enums.EnumArray(Habitat, f32) {
    const forest = closeness(where.near[@backingInt(world.Place.forest)], forest_callers_heard);
    const pond = closeness(where.near[@backingInt(world.Place.water)], pond_callers_heard);
    return .init(.{ .field = 1 - @max(forest, pond), .forest = forest, .pond = pond, .any = 1 });
}

fn side_of(habitat: Habitat, where: Where, bits: u32) i8 {
    if (habitat != .forest or where.forest_pan == 0) return scatter(bits);
    const off: i32 = @as(i32, @intCast(bits % 41)) - 20;
    return @intCast(std.math.clamp(@as(i32, where.forest_pan) + off, -sfx.side, sfx.side));
}

fn callers(out: *Heard, where: Where, list: []const Caller, rate: f32, salt: u32) void {
    const around = habitats(where);
    const here = hash(@bitCast(where.near), salt);
    for (list, 0..) |c, i| {
        const slot_salt: u32 = here +% @as(u32, @intCast(i));
        const busy = if (c.steady and rate > 0) @max(rate, 1) else rate;
        const per_minute = c.per_minute * busy * around.get(c.habitat);
        const slots_a_minute = 60.0 * ticks_per_second / @as(f32, steady_slot);
        const percent: u32 = @intFromFloat(@min(100, per_minute / slots_a_minute * 100));
        const starts = if (c.steady)
            since_slotted(where.tick, slot_salt, steady_slot, percent) == 0
        else
            poisson(where.tick, slot_salt, per_minute);
        if (!starts) continue;
        const bits = hash(where.tick, slot_salt +% 1000);
        const away: u8 = @intCast(c.far[0] + (bits >> 8) % (@as(u32, c.far[1] - c.far[0]) + 1));
        const more: u8 = @intCast((bits >> 20) % c.answers);
        const answers: u8 = if (bits % 100 < c.answered) 1 + more else 0;
        const side = side_of(c.habitat, where, bits >> 4);
        out.call_from(c.call, hash(where.tick, slot_salt +% 2000), side, away, answers);
    }
}

pub fn sounds(where: Where) Heard {
    const tick = where.tick;
    var out: Heard = .{ .tick = tick };
    const night = where.hour >= Hours.dark_from or where.hour < Hours.night_calls_to;
    const evening_on = where.hour >= Hours.frogs_from or where.hour < Hours.frogs_to;
    const rain = where.weather.rain();
    const windy = where.weather.of(.windy);
    const around = scatter(mix(tick, @backingInt(Salt.drip_pan)));
    const hushed = rain >= quiet_in_rain;

    if (!hushed and !where.scared) callers(&out, where, &day_callers, chorus(where.hour), day_salt);
    const night_birds = night or where.hour >= Hours.night_callers_from;
    if (!hushed and night_birds) callers(&out, where, &night_callers, 1, night_salt);

    if (!hushed) if (cicada(tick, where.hour)) |c|
        out.add(c, sfx.full, scatter(mix(tick / chorus_ticks, @backingInt(Salt.cicada_pan))));

    if (within(where.water, water_heard)) |offset| {
        if (chance(tick, @backingInt(Salt.water), water_every)) {
            out.add_at(.water, offset, water_heard);
        }

        const frogs = evening_on or hushed;
        const every: u32 = if (hushed) 1 else frog_every;
        if (frogs and chance(tick, @backingInt(Salt.frog), every))
            out.add_at(if (tick / 11 % 3 == 0) .frog_b else .frog, offset, water_heard);
    }

    if (within(where.water, bubbles_heard)) |offset| {
        if (poisson(tick, @backingInt(Salt.bubbles), bubbles_per_minute)) {
            const distance = @sqrt(offset[0] * offset[0] + offset[1] * offset[1]);
            const away = distance / bubbles_heard * bubbles_far;
            const seed = hash(tick, @backingInt(Salt.bubbles_call));
            out.call_from(&calls.bubbles, seed, sfx.pan_of(offset[0]), @intFromFloat(away), 0);
        }
    }

    if (within(where.buzz, buzz_heard)) |offset| {
        if (tick % buzz_ticks == 0) {
            const g = falloff(@sqrt(offset[0] * offset[0] + offset[1] * offset[1]), buzz_heard);
            out.put(.buzz, g, sfx.pan_of(offset[0]), 0);
        }

        if (cable_spark(tick)) out.add_at(.spark, offset, buzz_heard);
    }

    const forest_tiles = where.near[@backingInt(world.Place.forest)];
    const forest: f32 = @floatFromInt(forest_tiles);

    const pecking_hours = where.hour >= Hours.woodpecker_from and
        where.hour < Hours.woodpecker_to;
    if (pecking_hours and !hushed and forest_tiles < woodpecker_heard and
        chance(tick, @backingInt(Salt.woodpecker), woodpecker_every))
        out.add(.woodpecker, falloff(forest, woodpecker_heard), where.forest_pan);

    const depth: u32 = @min(forest_tiles, twig_heard);
    const snap = if (night and depth < twig_heard)
        since_slotted(tick, @backingInt(Salt.twig), twig_slot, twig_percent)
    else
        null;

    if (snap == 0) {
        const away: u8 = @intCast(twig_far + depth * 12);
        const side = side_of(.forest, where, hash(tick, @backingInt(Salt.twig_pan)));
        out.call_from(&calls.twig, hash(tick, @backingInt(Salt.twig_call)), side, away, 0);
    }

    const howling = where.howled < long_ago;
    if (!hushed) set_crickets(&out, where, howling or if (snap) |s| s < twig_hush else false);

    const answer = if (night and !hushed and howling) fox_answer(tick -% where.howled) else null;
    if (answer) |wait| if (wait == where.howled) {
        const bits = hash(tick, @backingInt(Salt.fox) + 1);
        const away: u8 = @intCast(fox_far[0] + bits % (fox_far[1] - fox_far[0] + 1));
        const seed = hash(tick, @backingInt(Salt.fox) + 2);
        out.call_from(&calls.fox, seed, scatter(bits >> 8), away, 0);
    };

    const blow = @abs(wind.blow(tick, where.at[0], where.at[1], where.weather.gusts()));
    const gusting = (@min(1, blow) - calm_blow) / (1 - calm_blow);

    if (forest_tiles < creak_heard and blow > calm_blow and
        poisson(tick, @backingInt(Salt.trunk), creaks_per_minute * gusting))
    {
        const away: u8 = @intCast(creak_far + @as(u32, forest_tiles) * 16);
        const side = side_of(.forest, where, hash(tick, @backingInt(Salt.trunk_pan)));
        out.call_from(&calls.trunk, hash(tick, @backingInt(Salt.trunk_call)), side, away, 0);
    }

    const relic_tiles = where.near[@backingInt(world.Place.relic)];
    if (relic_tiles < relic_heard) {
        const g = falloff(@floatFromInt(relic_tiles), relic_heard);
        if (chance(tick, @backingInt(Salt.ping), ping_every)) {
            out.add(.ping, g, scatter(mix(tick, @backingInt(Salt.ping_pan))));
        }

        const creaks: u32 = if (windy > 0.3) creak_every / 2 else creak_every;
        if (chance(tick, @backingInt(Salt.relic_creak), creaks)) {
            out.add(.creak, g, scatter(mix(tick, @backingInt(Salt.relic_creak_pan))));
        }
    }

    if (rain > quiet_in_rain and chance(tick, @backingInt(Salt.drip), drip_every))
        out.add(.drip, gain_of(rain), around);

    if (weather.thunder(where.weather, tick)) |near| {
        const s: sfx.Sfx = if (near > near_strike) .thunder_near else .thunder;
        out.add(s, gain_of(0.5 + near * 0.5), scatter(mix(tick, @backingInt(Salt.thunder_pan))));
    }

    set_beds(&out, where, blow);
    out.room = room_of(where.near);

    const fog = where.weather.of(.fog);
    if (fog > 0) {
        const keep = 1 - fog_muffle * fog;
        var it = out.set.iterator();
        while (it.next()) |s| out.gain.set(s, muffled(out.gain.get(s), keep));
        for (&out.beds.values) |*l| l.gain = muffled(l.gain, keep);
        for (out.calls.items[0..out.calls.len]) |*c| c.gain = muffled(c.gain, keep);
    }
    return out;
}

fn muffled(gain: u8, by: f32) u8 {
    return @intFromFloat(@as(f32, @floatFromInt(gain)) * by);
}

test {
    _ = calls;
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

const all_calls = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
    &calls.owl,       &calls.ke_wick,      &calls.fox,          &calls.nightjar,  &calls.steps,
    &calls.twig,      &calls.trunk,        &calls.bubbles,      &calls.pipit,     &calls.quail,
};
const Counts = [all_calls.len]u32;

fn index_of(c: *const call.Call) usize {
    for (all_calls, 0..) |a, i| if (a == c) return i;
    unreachable;
}

fn called(from: u32, ticks: u32, where: Where) Counts {
    var n: Counts = @splat(0);
    var w = where;
    for (from..from + ticks) |t| {
        w.tick = @intCast(t);
        const h = sounds(w);
        for (h.calls.slice()) |e| n[index_of(e.call)] += 1;
    }
    return n;
}

fn total(n: Counts, of: []const *const call.Call) u32 {
    var s: u32 = 0;
    for (of) |c| s += n[index_of(c)];
    return s;
}

const day_birds = [_]*const call.Call{
    &calls.lark,      &calls.yellowhammer, &calls.wren,         &calls.chaffinch, &calls.great_tit,
    &calls.blackbird, &calls.pigeon,       &calls.reed_warbler, &calls.coot,      &calls.crow,
};
const night_calls = [_]*const call.Call{ &calls.owl, &calls.ke_wick, &calls.fox, &calls.nightjar };

test "birds by day, the night's callers and crickets at night, water only near water" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon = called(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } });
    try t.expect(total(noon, &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(noon, &night_calls));
    try t.expectEqual(@as(u32, 0), heard(0, ten, .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } })
        .get(.water));
    const dark: Where = .{ .tick = 0, .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } };
    const night = called(0, ten, dark);
    try t.expectEqual(@as(u32, 0), total(night, &day_birds));
    try t.expect(heard(0, 60 * ticks_per_second, dark).get(.water) >= 10);
    for (crickets) |c| try t.expect(bed_gain(sounds(dark), c) > 0);
    var day = dark;
    day.hour = 12;
    for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(sounds(day), c));
}

test "species by place: lark over the field, wren in the forest, reed bird at the pond" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const field = called(0, ten, .{ .tick = 0, .hour = 9, .at = .{ 0, 0 } });
    try t.expect(field[index_of(&calls.lark)] >= 3 and field[index_of(&calls.yellowhammer)] >= 2);
    try t.expectEqual(@as(u32, 0), field[index_of(&calls.wren)] + field[index_of(&calls.coot)]);
    const woods = called(0, ten, at_hour(9, near_to(.forest, 0)));
    const forest_birds = [_]*const call.Call{
        &calls.wren, &calls.chaffinch, &calls.great_tit, &calls.blackbird, &calls.pigeon,
    };
    for (forest_birds) |b| try t.expect(woods[index_of(b)] >= 2);
    const strays = woods[index_of(&calls.lark)] + woods[index_of(&calls.reed_warbler)];
    try t.expectEqual(@as(u32, 0), strays);
    const pond = called(0, ten, at_hour(9, near_to(.water, 0)));
    try t.expect(pond[index_of(&calls.reed_warbler)] >= 4 and pond[index_of(&calls.coot)] >= 2);
    try t.expectEqual(@as(u32, 0), pond[index_of(&calls.lark)]);
    for ([_]Counts{ field, woods, pond }) |n| try t.expect(n[index_of(&calls.crow)] >= 1);
}

test "a dawn chorus, a midday lull" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const at = struct {
        fn birds(hour: f32) u32 {
            const w = at_hour(hour, near_to(.forest, 3));
            return total(called(0, ten, w), &day_birds);
        }
    }.birds;
    const dawn = at(6);
    const morning = at(9);
    const noon = at(13);
    try t.expect(dawn > 2 * morning and morning > noon + noon / 3);
    try t.expectEqual(@as(u32, 0), at(3));
}

test "callers start at random ticks: gaps short and long (poisson), some answered" {
    const t = std.testing;
    const w: Where = .{ .tick = 0, .hour = 9, .near = near_to(.forest, 0), .at = .{ 0, 0 } };
    var last: ?u32 = null;
    var shortest: u32 = std.math.maxInt(u32);
    var longest: u32 = 0;
    var spans: u32 = 0;
    var gaps: u32 = 0;
    var answered: u32 = 0;
    var x = w;
    for (0..60 * 60 * ticks_per_second) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| {
            if (e.call != &calls.wren) continue;
            answered += @intFromBool(e.answers > 0);
            if (last) |l| {
                shortest = @min(shortest, x.tick - l);
                longest = @max(longest, x.tick - l);
                spans += x.tick - l;
                gaps += 1;
            }
            last = x.tick;
        }
    }
    const mean = spans / gaps;
    try t.expect(gaps >= 30 and shortest < mean / 4 and longest > 2 * mean);
    try t.expect(answered > gaps / 5 and answered < gaps * 3 / 4);
}

test "the night: owl pairs and steps by the forest, a nightjar over the field, a far fox" {
    const t = std.testing;
    const half_hour = 30 * 60 * ticks_per_second;
    const woods = called(0, half_hour, .{
        .tick = 0,
        .hour = 23,
        .near = near_to(.forest, 1),
        .at = .{ 0, 0 },
    });
    try t.expect(woods[index_of(&calls.owl)] >= 4 and woods[index_of(&calls.ke_wick)] >= 4);
    try t.expect(woods[index_of(&calls.steps)] >= 4 and woods[index_of(&calls.twig)] >= 4);
    const field = called(0, half_hour, .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } });
    const nightjar = index_of(&calls.nightjar);
    try t.expect(field[nightjar] >= 4 and woods[nightjar] * 3 < field[nightjar]);
    try t.expectEqual(@as(u32, 0), total(field, &.{ &calls.owl, &calls.ke_wick, &calls.steps }));
    const fox = woods[index_of(&calls.fox)] + field[index_of(&calls.fox)];
    try t.expect(fox >= 2 and fox <= 30);
    var x: Where = .{ .tick = 0, .hour = 1, .at = .{ 0, 0 } };
    for (0..half_hour) |i| {
        x.tick = @intCast(i);
        for (sounds(x).calls.slice()) |e| if (e.call == &calls.fox) try t.expect(e.far >= 170);
    }
}

test "crickets: faster when warm, near ones hush for a moving player, all after a snap" {
    const t = std.testing;
    try t.expect(dolbear(warmth(20, 0)) > dolbear(warmth(3, 0)));
    try t.expect(dolbear(warmth(23, 1)) < dolbear(warmth(23, 0)));
    try t.expectEqual(@as(u8, 112), dolbear(20));
    const still: Where = .{ .tick = 0, .hour = 23, .at = .{ 0, 0 } };
    var moving = still;
    moving.still = false;
    var quiet_still: u32 = 0;
    var quiet_moving: u32 = 0;
    for (0..20) |k| {
        var a = still;
        a.tick = @intCast(k * cricket_epoch);
        var b = moving;
        b.tick = a.tick;
        for (crickets) |c| {
            quiet_still += @intFromBool(bed_gain(sounds(a), c) == 0);
            quiet_moving += @intFromBool(bed_gain(sounds(b), c) == 0);
        }
    }
    try t.expectEqual(@as(u32, 0), quiet_still);
    try t.expect(quiet_moving > 10 and quiet_moving < 80);
    var woods = still;
    woods.near = near_to(.forest, 1);
    var snaps: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        woods.tick = @intCast(i);
        const h = sounds(woods);
        const snap = for (h.calls.slice()) |e| {
            if (e.call == &calls.twig) break true;
        } else false;
        if (!snap) continue;
        snaps += 1;
        for (crickets) |c| try t.expectEqual(@as(u8, 0), bed_gain(h, c));
        woods.tick += twig_hush;
        for (crickets) |c| try t.expect(bed_gain(sounds(woods), c) > 0);
    }
    try t.expect(snaps >= 4);
}

test "trunks creak only in the gusts, bubbles only close to the water" {
    const t = std.testing;
    var w: Where = .{ .tick = 0, .hour = 14, .near = near_to(.forest, 1), .at = .{ 300, 200 } };
    var creaks: u32 = 0;
    for (0..30 * 60 * ticks_per_second) |i| {
        w.tick = @intCast(i);
        for (sounds(w).calls.slice()) |e| if (e.call == &calls.trunk) {
            creaks += 1;
            try t.expect(@abs(wind.blow(w.tick, w.at[0], w.at[1], 1)) > calm_blow);
        };
    }
    try t.expect(creaks >= 10 and creaks <= 40);
    const ten = 10 * 60 * ticks_per_second;
    const shore = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 20, 0 }, .at = .{ 0, 0 } });
    try t.expect(shore[index_of(&calls.bubbles)] >= 30);
    const off = called(0, ten, .{ .tick = 0, .hour = 12, .water = .{ 80, 0 }, .at = .{ 0, 0 } });
    try t.expectEqual(@as(u32, 0), off[index_of(&calls.bubbles)]);
}

test "far calls are quieter: the gain falls with how far" {
    var h: Heard = .{};
    h.call_from(&calls.crow, 1, 0, 0, 0);
    h.call_from(&calls.crow, 1, 0, 255, 0);
    try std.testing.expectEqual(@as(u8, near_loud), h.calls.items[0].gain);
    try std.testing.expectEqual(@as(u8, near_loud - far_quiet), h.calls.items[1].gain);
}

fn render(gpa: std.mem.Allocator, where: Where, seconds: u32) ![]i16 {
    const Mixer = engine.Mixer;
    const frames = engine.synth.rate / ticks_per_second;
    const out = try gpa.alloc(i16, seconds * ticks_per_second * frames * Mixer.channels);
    var m: Mixer = .{};
    m.set_beds(&beds.values);
    var w = where;
    for (0..seconds * ticks_per_second) |i| {
        w.tick = @intCast(i);
        const h = sounds(w);
        var it = h.set.iterator();
        while (it.next()) |s|
            m.play(sfx.samples.get(s), h.gain.get(s), h.pan.get(s), h.pitch.get(s));
        m.set_levels(&h.beds.values);
        m.set_room(h.room);
        for (h.calls.slice()) |e| m.play_call(e);
        m.mix(out[i * frames * Mixer.channels ..][0 .. frames * Mixer.channels]);
    }
    return out;
}

test "a minute of night and day never repeats: no two 5 s windows alike, no clicks" {
    const t = std.testing;
    const Meter = engine.Meter;
    var woods = at_hour(23, near_to(.forest, 1));
    woods.forest_pan = -100;
    var shore = at_hour(12, near_to(.water, 0));
    shore.water = .{ 24, 0 };
    var gusty = at_hour(10, near_to(.forest, 1));
    gusty.weather = .{ .kind = .windy, .strength = 1 };
    gusty.crowns = .{ .around = 1, .side = -0.6 };
    const scenes = [_]Where{
        at_hour(23, @splat(far)),
        woods,
        at_hour(5.5, near_to(.forest, 2)),
        shore,
        gusty,
    };
    for (scenes) |w| {
        const pcm = try render(t.allocator, w, 60);
        defer t.allocator.free(pcm);
        try t.expect(try Meter.likeness(t.allocator, pcm, engine.synth.rate, 2, 5000) < 0.9);
        try t.expectEqual(@as(u64, 0), Meter.measure(pcm, engine.synth.rate, 2).clicks);
    }
}

fn near_to(p: world.Place, tiles: u8) world.Near {
    var n: world.Near = @splat(far);
    n[@backingInt(p)] = tiles;
    return n;
}

fn at_hour(hour: f32, near: world.Near) Where {
    return .{ .tick = 0, .hour = hour, .near = near, .at = @splat(0) };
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
        try t.expect(bed_gain(h, .air) > 0);
        lo = @min(lo, h.beds.get(.air).drive);
        hi = @max(hi, h.beds.get(.air).drive);
        for ([_]Bed{ .rustle, .water, .insects, .cliff, .hum, .rain }) |b|
            try t.expectEqual(@as(u8, 0), bed_gain(h, b));
    }
    try t.expect(hi > lo + 60);
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var w = noon;
    w.crowns = .{ .around = 0.5 };
    try t.expect(bed_gain(sounds(w), .rustle) > 0);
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

test "one shots wander a little in pitch and loudness" {
    const t = std.testing;
    var pitches = std.AutoHashMapUnmanaged(i8, void).empty;
    defer pitches.deinit(t.allocator);
    var gains = std.AutoHashMapUnmanaged(u8, void).empty;
    defer gains.deinit(t.allocator);
    for (0..5 * 60 * ticks_per_second) |i| {
        const h = sounds(.{ .tick = @intCast(i), .hour = 23, .water = .{ 0, 0 }, .at = .{ 0, 0 } });
        if (!h.set.contains(.water)) continue;
        const p = h.pitch.get(.water);
        try t.expect(@abs(p) <= pitch_jitter);
        try pitches.put(t.allocator, p, {});
        try gains.put(t.allocator, h.gain.get(.water), {});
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
    try t.expect(noon_calls >= 20 and noon_calls <= 10 * 20 * chorus_calls_most);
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

test "places: frogs and water louder nearer the pond, woodpecker by day" {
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
    try t.expect(woods_day.get(.woodpecker) >= 5);
    var woods_late = woods;
    woods_late.hour = 23;
    try t.expectEqual(@as(u32, 0), heard(0, minutes, woods_late).get(.woodpecker));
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

test "a bang near: the day's birds keep quiet, the other sounds go on" {
    const t = std.testing;
    const ten = 10 * 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var scared = noon;
    scared.scared = true;
    try t.expect(total(called(0, ten, noon), &day_birds) >= 5);
    try t.expectEqual(@as(u32, 0), total(called(0, ten, scared), &day_birds));
    const cicadas = heard(0, ten, scared);
    try t.expect(cicadas.get(.cicada) + cicadas.get(.cicada_abura) > 0);
}

test "weather: rain hushes the birds and hisses, storms thunder, fog muffles" {
    const t = std.testing;
    const minute = 60 * ticks_per_second;
    const noon: Where = .{ .tick = 0, .hour = 12, .at = .{ 0, 0 } };
    var wet = noon;
    wet.weather = .{ .kind = .rain, .strength = 1 };
    const rainy = heard(0, minute, wet);
    const hushed = rainy.get(.cicada) + rainy.get(.cicada_abura);
    try t.expectEqual(@as(u32, 0), hushed + total(called(0, minute, wet), &day_birds));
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
        for (h.calls.slice()) |e| try t.expect(e.gain < sfx.full);
        try t.expect(bed_gain(h, .air) <= gain_of(1 - fog_muffle));
    }
}

test "the wind's beds follow the one wind: the whistle only in strong gusts, more when windy" {
    const t = std.testing;
    var calm = at_hour(12, near_to(.cliff, 1));
    calm.at = .{ 736, 432 };
    var windy = calm;
    windy.weather = .{ .kind = .windy, .strength = 1 };
    var whistles = [2]u32{ 0, 0 };
    for ([_]Where{ calm, windy }, &whistles) |w0, *n| {
        var w = w0;
        for (0..10 * 60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            const h = sounds(w);
            const blow = @abs(wind.blow(w.tick, w.at[0], w.at[1], w.weather.gusts()));
            try t.expectEqual(wind_drive(blow), h.beds.get(.air).drive);
            try t.expectEqual(h.beds.get(.air).drive, h.beds.get(.cliff).drive);
            const sings = h.beds.get(.whistle).drive > 0;
            if (blow <= whistle_from) try t.expect(!sings);
            n.* += @intFromBool(sings);
        }
    }
    try t.expect(whistles[0] > 0 and whistles[1] > 4 * whistles[0]);
}

fn crown_leaves(kinds: []const particles.Kind) u32 {
    var n: u32 = 0;
    for (kinds) |k| n += @intFromBool(switch (k) {
        .leaf_lime, .leaf_sand, .leaf_orange, .leaf_rust => true,
        else => false,
    });
    return n;
}

test "leaves rustle only near crowns, never in still air, swelling the tick a crown sheds" {
    const t = std.testing;
    var still = at_hour(12, @splat(far));
    still.crowns = .{ .around = 1 };
    var bare = still;
    bare.crowns = .{};
    for (0..10 * 60 * ticks_per_second) |i| {
        still.tick = @intCast(i);
        bare.tick = still.tick;
        try t.expectEqual(@as(u8, 0), bed_gain(sounds(bare), .rustle));
        const blow = @abs(wind.blow(still.tick, still.at[0], still.at[1], 1));
        if (blow < calm_blow) try t.expectEqual(@as(u8, 0), sounds(still).beds.get(.rustle).drive);
    }
    for ([_][2]f32{ .{ 46, 27 }, .{ 6, 30 } }) |tile| for ([_]f32{ 0, 1 }) |windy| {
        var p: particles.Pool = .{};
        var w = at_hour(12, @splat(far));
        w.at = .{ tile[0] * 16, tile[1] * 16 };
        w.weather = .{ .kind = .windy, .strength = windy };
        var shed: u32 = 0;
        for (0..60 * ticks_per_second) |i| {
            w.tick = @intCast(i);
            p.seed(w.tick);
            p.step();
            const kept = p.n;
            const now: air.Now = .{ .tick = w.tick, .at = w.at, .hour = 12, .weather = w.weather };
            w.crowns = air.spawn(&p, &world.overworld, now);
            if (crown_leaves(p.kind[kept..p.n]) == 0) continue;
            shed += 1;
            var wind_alone = w;
            wind_alone.crowns.tipped = 0;
            const swelled = sounds(w).beds.get(.rustle).drive;
            const steady = sounds(wind_alone).beds.get(.rustle).drive;
            try t.expect(swelled > steady or steady == sfx.full);
        }
        try t.expect(shed >= 2);
    };
}
