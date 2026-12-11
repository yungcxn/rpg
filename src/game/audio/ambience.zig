//! the sound of the land as the sim fires it: beds, calls and the room, by place and hour

const std = @import("std");
const engine = @import("engine");
const wind = engine.wind;
const call = engine.call;
const air = @import("../world/air.zig");
pub const calls = @import("calls.zig");
const sfx = @import("sfx.zig");
const weather = @import("../world/weather.zig");
const overworld = @import("../world/overworld.zig");

const roll = @import("engine").roll;

const beds_file = @import("ambience/beds.zig");
const callers_file = @import("ambience/callers.zig");

pub const Bed = beds_file.Bed;
pub const Levels = beds_file.Levels;
pub const Room = beds_file.Room;
pub const beds = beds_file.beds;

// FIXME: 25 local aliases of its own sub files' decls (beds_file, callers_file, Heard, roll):
// a reader maps each name back by hand; call them qualified (beds.room_of, roll.mix) and the
// file's own body says where each comes from
const room_of = beds_file.room_of;
const set_beds = beds_file.set_beds;
const set_crickets = beds_file.set_crickets;
const chorus = callers_file.chorus;
const callers = callers_file.callers;
const side_of = callers_file.side_of;
const day_callers = callers_file.day_callers;
const night_callers = callers_file.night_callers;
const quiet_in_rain = beds_file.quiet_in_rain;
const calm_blow = beds_file.calm_blow;

pub const Heard = @import("ambience/Heard.zig");
pub const Calls = Heard.Calls;

const gain_of = Heard.gain_of;
const scatter = Heard.scatter;
const within = Heard.within;
const falloff = Heard.falloff;

const ticks_per_second = roll.ticks_per_second;
const mix = roll.mix;
const hash = roll.hash;
const chance = roll.chance;
const poisson = roll.poisson;
const since_slotted = roll.since_slotted;
const water_every = 2;
const buzz_ticks = 24;
const spark_every = 3;
pub const chorus_ticks = 30 * ticks_per_second;
const chorus_percent = 45;
pub const call_gap_ticks = 160;
pub const chorus_calls_most = 5;

const water_heard = 96.0;
const buzz_heard = 96.0;
const woodpecker_heard = 9;
pub const relic_heard = 6;
const day_salt = 200;
const night_salt = 300;
const bubbles_heard = 56.0;
const bubbles_per_minute = 9;
const bubbles_far = 160.0;
const twig_heard = 8;
const twig_slot = 40 * ticks_per_second;
const twig_percent = 55;
pub const twig_hush = 45;
const twig_far = 70;
const creak_heard = 7;
const creaks_per_minute = 9;
const creak_far = 40;
const frog_every = 2;
const woodpecker_every = 14;
const woodpecker_near = 40;
const woodpecker_step = 18;
const frog_far: f32 = 190;
const cicada_far = [2]u32{ 70, 200 };
const ping_every = 6;
const creak_every = 14;

pub const far = overworld.far;
const drip_every = 1;
const near_strike = 0.6;
pub const fog_muffle = 0.4;

pub const Where = struct {
    tick: u32,
    hour: f32,
    water: ?[2]f32 = null,
    buzz: ?[2]f32 = null,
    near: overworld.Near = @splat(far),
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
    cicada_call = 26,
    frog_call = 27,
    ping_call = 28,
    relic_creak_call = 29,
};

pub const RelicSound = enum { ping, creak };

// the creak starts far: it groans inside the metal, as dull as the old baked one (soft 0.35)
const relic_near = std.enums.EnumArray(RelicSound, u8).init(.{ .ping = 20, .creak = 150 });
const relic_step = std.enums.EnumArray(RelicSound, u8).init(.{ .ping = 40, .creak = 20 });

pub fn relic_away(s: RelicSound, tiles: u8) u8 {
    return @intCast(@as(u32, relic_near.get(s)) + @as(u32, @min(tiles, relic_heard - 1)) *
        relic_step.get(s));
}

pub fn call_name(c: *const call.Call) []const u8 {
    inline for (@typeInfo(calls).@"struct".decl_names) |name| {
        const d = &@field(calls, name);
        if (@TypeOf(d.*) == call.Call and d == c) return name;
    }
    return "?";
}

pub fn cable_spark(tick: u32) bool {
    return chance(tick, @backingInt(Salt.spark), spark_every);
}

pub fn cicada(tick: u32, hour: f32) ?*const call.Call {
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
    if (!warm) return &calls.higurashi;
    return if (bits >> 20 & 1 == 0) &calls.cicada else &calls.cicada_abura;
}

pub const Hours = struct {
    pub const dawn_from = 4.5;
    pub const dawn_to = 6;
    pub const dusk_from = 16.5;
    pub const dusk_to = 19;
    pub const warm_from = 8;
    pub const dark_from = 21;
    pub const dark_to = 4;
    pub const dusk_fade_from = 19.5;
    pub const dusk_fade_hours = 1.5;
    pub const dawn_fade_to = 5;
    pub const night_calls_to = 4.5;
    pub const frogs_from = 18.5;
    pub const frogs_to = 5;
    pub const night_callers_from = 20.5;
    pub const woodpecker_from = 7;
    pub const woodpecker_to = 17;
    pub const chorus_from = 4.0;
};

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

    if (!hushed) if (cicada(tick, where.hour)) |c| {
        const bits = mix(tick / chorus_ticks, @backingInt(Salt.cicada_pan));
        const away: u8 = @intCast(cicada_far[0] + (bits >> 8) % (cicada_far[1] - cicada_far[0]));
        out.call_from(c, hash(tick, @backingInt(Salt.cicada_call)), scatter(bits), away, 0);
    };

    if (within(where.water, water_heard)) |offset| {
        if (chance(tick, @backingInt(Salt.water), water_every)) {
            out.add_at(.water, offset, water_heard);
        }

        const frogs = evening_on or hushed;
        const every: u32 = if (hushed) 1 else frog_every;
        if (frogs and chance(tick, @backingInt(Salt.frog), every)) {
            const distance = @sqrt(offset[0] * offset[0] + offset[1] * offset[1]);
            const away: u8 = @intFromFloat(distance / water_heard * frog_far);
            const kind = if (tick / 11 % 3 == 0) &calls.frog_trill else &calls.frog;
            const seed = hash(tick, @backingInt(Salt.frog_call));
            out.call_from(kind, seed, sfx.pan_of(offset[0]), away, 0);
        }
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

    const forest_tiles = where.near[@backingInt(overworld.Place.forest)];

    const pecking_hours = where.hour >= Hours.woodpecker_from and
        where.hour < Hours.woodpecker_to;
    if (pecking_hours and !hushed and forest_tiles < woodpecker_heard and
        chance(tick, @backingInt(Salt.woodpecker), woodpecker_every))
    {
        const away: u8 = @intCast(woodpecker_near + forest_tiles * woodpecker_step);
        const seed = hash(tick, @backingInt(Salt.woodpecker) + 100);
        out.call_from(&calls.woodpecker, seed, where.forest_pan, away, 0);
    }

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

    const relic_tiles = where.near[@backingInt(overworld.Place.relic)];
    if (relic_tiles < relic_heard) {
        if (chance(tick, @backingInt(Salt.ping), ping_every)) {
            const pan = scatter(mix(tick, @backingInt(Salt.ping_pan)));
            const seed = hash(tick, @backingInt(Salt.ping_call));
            out.call_from(&calls.relic_ping, seed, pan, relic_away(.ping, relic_tiles), 0);
        }

        const creaks: u32 = if (windy > 0.3) creak_every / 2 else creak_every;
        if (chance(tick, @backingInt(Salt.relic_creak), creaks)) {
            const pan = scatter(mix(tick, @backingInt(Salt.relic_creak_pan)));
            const seed = hash(tick, @backingInt(Salt.relic_creak_call));
            out.call_from(&calls.relic_creak, seed, pan, relic_away(.creak, relic_tiles), 0);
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
        for (out.shots.items[0..out.shots.len]) |*s| s.gain = muffled(s.gain, keep);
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
    _ = @import("ambience/test_calls.zig");
    _ = @import("ambience/test_beds.zig");
    _ = @import("ambience/test_relics.zig");
}
