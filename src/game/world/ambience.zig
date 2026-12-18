//! the sound of the land as the sim fires it: beds, calls and the room, by place and hour

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_audio_maker_call = @import("engine:audio/maker/call.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_shader_wind = @import("engine:shader/wind.zig");
const engine_vecmath = @import("engine:vecmath.zig");
const ambience_call = @import("ambience/call.zig");
const audio_sfx = @import("../audio/sfx.zig");
const weather = @import("weather.zig");

const ambience_bed = @import("ambience/bed.zig");
const ambience_caller = @import("ambience/caller.zig");

const AmbienceHeard = @import("ambience/Heard.zig");
const recipe = @import("recipe");
const ground = @import("ground.zig");
const ambience_call_id = @import("ambience/call_id.zig");
const AmbienceWhere = @import("ambience/Where.zig");
const ambience_hour = @import("ambience/hour.zig");
const water_every = 2;
const buzz_ticks = 24;
const spark_every = 3;
pub const chorus_ticks = 30 * engine_shader_layout.ticks_per_second;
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
const twig_slot = 40 * engine_shader_layout.ticks_per_second;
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

const drip_every = 1;
const near_strike = 0.6;
pub const fog_muffle = 0.4;

const fox_odds = 3;
const fox_wait = [2]u32{ 90, 190 };
const fox_far = [2]u32{ 200, 240 };

pub fn fox_answer(howl_tick: u32) ?u32 {
    const roll = EngineRng.hash(howl_tick, @backingInt(Salt.fox));
    if (roll % fox_odds != 0) return null;
    return fox_wait[0] + (roll >> 8) % (fox_wait[1] - fox_wait[0] + 1);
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

pub fn relic_away(sound: RelicSound, tiles: u8) u8 {
    const steps: u32 = @min(tiles, relic_heard - 1);
    return @intCast(@as(u32, relic_near.get(sound)) + steps * relic_step.get(sound));
}

pub fn call_name(id: u16) []const u8 {
    return ambience_call_id.name(id);
}

pub fn cable_spark(tick: u32) bool {
    return EngineRng.chance(tick, @backingInt(Salt.spark), spark_every);
}

pub fn cicada(tick: u32, hour: f32) ?*const engine_audio_maker_call.Call {
    const dawn = hour >= ambience_hour.dawn_from and hour < ambience_hour.dawn_to;
    const dusk = hour >= ambience_hour.dusk_from and hour < ambience_hour.dusk_to;
    const warm = hour >= ambience_hour.warm_from and hour < ambience_hour.dusk_from;
    if (!dawn and !dusk and !warm) return null;
    const bits = EngineRng.mix(tick / chorus_ticks, @backingInt(Salt.cicada_chorus));
    if (bits % 100 >= chorus_percent) return null;
    const count = 2 + (bits >> 8) % (chorus_calls_most - 1);
    const start = (bits >> 12) % (chorus_ticks - chorus_calls_most * call_gap_ticks);
    const off = tick % chorus_ticks;
    if (off < start or (off - start) % call_gap_ticks != 0) return null;
    if ((off - start) / call_gap_ticks >= count) return null;
    if (!warm) return &ambience_call.higurashi;
    return if (bits >> 20 & 1 == 0) &ambience_call.cicada else &ambience_call.cicada_abura;
}

pub fn sounds(where: AmbienceWhere) AmbienceHeard {
    const tick = where.tick;
    var out: AmbienceHeard = .{ .tick = tick };
    const night = where.hour >= ambience_hour.dark_from or
        where.hour < ambience_hour.night_calls_to;
    const evening_on = where.hour >= ambience_hour.frogs_from or
        where.hour < ambience_hour.frogs_to;
    const rain = where.weather.rain();
    const windy = where.weather.of(.windy);
    const around = AmbienceHeard.scatter(EngineRng.mix(tick, @backingInt(Salt.drip_pan)));
    const hushed = rain >= ambience_bed.quiet_in_rain;

    if (!hushed and !where.scared) {
        const chorus = ambience_caller.chorus(where.hour);
        ambience_caller.callers(&out, where, &ambience_caller.day_callers, chorus, day_salt);
    }
    const night_birds = night or where.hour >= ambience_hour.night_callers_from;
    if (!hushed and night_birds) {
        ambience_caller.callers(&out, where, &ambience_caller.night_callers, 1, night_salt);
    }

    if (!hushed) if (cicada(tick, where.hour)) |cicada_call| {
        const bits = EngineRng.mix(tick / chorus_ticks, @backingInt(Salt.cicada_pan));
        const away: u8 = @intCast(cicada_far[0] + (bits >> 8) % (cicada_far[1] - cicada_far[0]));
        const call_seed = EngineRng.hash(tick, @backingInt(Salt.cicada_call));
        out.call_from(cicada_call, call_seed, AmbienceHeard.scatter(bits), away, 0);
    };

    if (AmbienceHeard.within(where.water, water_heard)) |offset| {
        if (EngineRng.chance(tick, @backingInt(Salt.water), water_every)) {
            out.add_at(.water, offset, water_heard);
        }

        const frogs = evening_on or hushed;
        const croak = if (hushed)
            EngineRng.chance(tick, @backingInt(Salt.frog), 1)
        else
            EngineRng.chance(tick, @backingInt(Salt.frog), frog_every);
        if (frogs and croak) {
            const distance = engine_vecmath.len(offset);
            const away: u8 = @intFromFloat(distance / water_heard * frog_far);
            const kind =
                if (tick / 11 % 3 == 0) &ambience_call.frog_trill else &ambience_call.frog;
            const seed = EngineRng.hash(tick, @backingInt(Salt.frog_call));
            out.call_from(kind, seed, audio_sfx.pan_of(offset[0]), away, 0);
        }
    }

    if (AmbienceHeard.within(where.water, bubbles_heard)) |offset| {
        if (EngineRng.poisson(tick, @backingInt(Salt.bubbles), bubbles_per_minute)) {
            const distance = engine_vecmath.len(offset);
            const away = distance / bubbles_heard * bubbles_far;
            const seed = EngineRng.hash(tick, @backingInt(Salt.bubbles_call));
            out.call_from(
                &ambience_call.bubbles,
                seed,
                audio_sfx.pan_of(offset[0]),
                @intFromFloat(away),
                0,
            );
        }
    }

    if (AmbienceHeard.within(where.buzz, buzz_heard)) |offset| {
        if (tick % buzz_ticks == 0) {
            const gain = EngineAudioMixer.falloff(engine_vecmath.len(offset), buzz_heard);
            out.shots.put(.buzz, gain, audio_sfx.pan_of(offset[0]), 0);
        }

        if (cable_spark(tick)) out.add_at(.spark, offset, buzz_heard);
    }

    const forest_tiles = where.near[@backingInt(ground.Place.forest)];

    const pecking_hours = where.hour >= ambience_hour.woodpecker_from and
        where.hour < ambience_hour.woodpecker_to;
    if (pecking_hours and !hushed and forest_tiles < woodpecker_heard and
        EngineRng.chance(tick, @backingInt(Salt.woodpecker), woodpecker_every))
    {
        const away: u8 = @intCast(woodpecker_near + forest_tiles * woodpecker_step);
        const seed = EngineRng.hash(tick, @backingInt(Salt.woodpecker) + 100);
        out.call_from(&ambience_call.woodpecker, seed, where.forest_pan, away, 0);
    }

    const depth: u32 = @min(forest_tiles, twig_heard);
    const snap = if (night and depth < twig_heard)
        EngineRng.since_slotted(tick, @backingInt(Salt.twig), twig_slot, twig_percent)
    else
        null;

    if (snap == 0) {
        const away: u8 = @intCast(twig_far + depth * 12);
        const pan_seed = EngineRng.hash(tick, @backingInt(Salt.twig_pan));
        const side = ambience_caller.side_of(.forest, where, pan_seed);
        out.call_from(
            &ambience_call.twig,
            EngineRng.hash(tick, @backingInt(Salt.twig_call)),
            side,
            away,
            0,
        );
    }

    const howling = where.howled < AmbienceWhere.long_ago;
    const crickets_hush = howling or if (snap) |s| s < twig_hush else false;
    if (!hushed) ambience_bed.set_crickets(&out, where, crickets_hush);

    const answer = if (night and !hushed and howling) fox_answer(tick -% where.howled) else null;
    if (answer) |wait| if (wait == where.howled) {
        const bits = EngineRng.hash(tick, @backingInt(Salt.fox) + 1);
        const away: u8 = @intCast(fox_far[0] + bits % (fox_far[1] - fox_far[0] + 1));
        const seed = EngineRng.hash(tick, @backingInt(Salt.fox) + 2);
        out.call_from(&ambience_call.fox, seed, AmbienceHeard.scatter(bits >> 8), away, 0);
    };

    const blow =
        @abs(engine_shader_wind.blow(tick, where.at[0], where.at[1], where.weather.gusts()));
    const gusting = (@min(1, blow) - ambience_bed.calm_blow) / (1 - ambience_bed.calm_blow);

    if (forest_tiles < creak_heard and blow > ambience_bed.calm_blow and
        EngineRng.poisson(tick, @backingInt(Salt.trunk), creaks_per_minute * gusting))
    {
        const away: u8 = @intCast(creak_far + @as(u32, forest_tiles) * 16);
        const pan_seed = EngineRng.hash(tick, @backingInt(Salt.trunk_pan));
        const side = ambience_caller.side_of(.forest, where, pan_seed);
        out.call_from(
            &ambience_call.trunk,
            EngineRng.hash(tick, @backingInt(Salt.trunk_call)),
            side,
            away,
            0,
        );
    }

    const relic_tiles = where.near[@backingInt(ground.Place.relic)];
    if (relic_tiles < relic_heard) {
        if (EngineRng.chance(tick, @backingInt(Salt.ping), ping_every)) {
            const pan = AmbienceHeard.scatter(EngineRng.mix(tick, @backingInt(Salt.ping_pan)));
            const seed = EngineRng.hash(tick, @backingInt(Salt.ping_call));
            out.call_from(&ambience_call.relic_ping, seed, pan, relic_away(.ping, relic_tiles), 0);
        }

        const creak = if (windy > 0.3)
            EngineRng.chance(tick, @backingInt(Salt.relic_creak), creak_every / 2)
        else
            EngineRng.chance(tick, @backingInt(Salt.relic_creak), creak_every);
        if (creak) {
            const pan = AmbienceHeard.scatter(EngineRng.mix(
                tick,
                @backingInt(Salt.relic_creak_pan),
            ));
            const seed = EngineRng.hash(tick, @backingInt(Salt.relic_creak_call));
            out.call_from(
                &ambience_call.relic_creak,
                seed,
                pan,
                relic_away(.creak, relic_tiles),
                0,
            );
        }
    }

    if (rain > ambience_bed.quiet_in_rain and EngineRng.chance(
        tick,
        @backingInt(Salt.drip),
        drip_every,
    ))
        out.add(.drip, EngineAudioMixer.gain_of(rain), around);

    if (weather.thunder(where.weather, tick)) |near| {
        const s: recipe.Id = if (near > near_strike) .thunder_near else .thunder;
        const pan = AmbienceHeard.scatter(EngineRng.mix(tick, @backingInt(Salt.thunder_pan)));
        out.add(s, EngineAudioMixer.gain_of(0.5 + near * 0.5), pan);
    }

    ambience_bed.set_beds(&out, where, blow);
    out.room = ambience_bed.room_of(where.near);

    const fog = where.weather.of(.fog);
    if (fog > 0) {
        const keep = 1 - fog_muffle * fog;
        for (out.shots.entries[0..out.shots.len]) |*s| s.gain = muffled(s.gain, keep);
        for (&out.levels.values) |*l| l.gain = muffled(l.gain, keep);
        for (out.calls.items[0..out.calls.len]) |*call| call.gain = muffled(call.gain, keep);
    }
    // FIXME perf: the 308 B Heard is copied every tick (memcpy 0x134) and Game.step_ambience copies
    //   levels, room and calls again and re-puts every shot; Heard.shots is a full 32 entry Sounds
    //   for ~5 shots
    //   fix: sounds(where, out: *Heard), or write straight into game.sounds, beds, room and calls
    //   gain: 10-20 ns a tick release, more in debug
    return out;
}

fn muffled(gain: u8, by: f32) u8 {
    return @intFromFloat(@as(f32, @floatFromInt(gain)) * by);
}

test {
    _ = ambience_call;
    _ = @import("ambience/test_call.zig");
    _ = @import("ambience/test_bed.zig");
}
