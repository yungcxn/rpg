//! the ambience beds: wind, water, rain, crickets and rustle, their levels per place

const std = @import("std");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineRng = @import("engine:Rng.zig");
const engine_audio_panning = @import("engine:audio/panning.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const air = @import("../air.zig");
const audio_sfx = @import("../../audio/sfx.zig");
const ground = @import("../ground.zig");
const Heard = @import("Heard.zig");
const Where = @import("Where.zig");
const hour = @import("hour.zig");

const gust_full = 2.0;
pub const whistle_from = 0.9;
pub const calm_blow = 0.25;
const rustle_full = 1.5;
const tip_swell = 1.5;
const tip_drive = 0.6;
pub const cricket_epoch = 90 * engine_shader_layout.ticks_per_second;
const cricket_salt = 60;
const cricket_near = 0.35;
pub const quiet_in_rain = 0.3;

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
pub const Levels = std.enums.EnumArray(Bed, EngineAudioMixer.Level);

fn cricket(
    hz: u16,
    syllables: u8,
    on_ms: u8,
    every_ms: u8,
    pace: i8,
    level: u8,
) EngineAudioMixer.Bed {
    return .{ .cricket = .{
        .hz = hz,
        .syllables = syllables,
        .on_ms = on_ms,
        .every_ms = every_ms,
        .pace = pace,
        .level = level,
    } };
}
pub const crickets = [_]Bed{ .cricket_a, .cricket_b, .cricket_c, .cricket_d, .cricket_e };

pub const beds = std.enums.EnumArray(Bed, EngineAudioMixer.Bed).init(.{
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

pub const meadow_room: EngineAudioMixer.Room = .{};
const forest_room: EngineAudioMixer.Room = .{
    .delay_ms = 45,
    .feedback = 0.3,
    .wet = 0.25,
    .damp = 0.75,
};
const cliff_room: EngineAudioMixer.Room = .{
    .delay_ms = 150,
    .feedback = 0.3,
    .wet = 0.35,
    .damp = 0.45,
};
const relic_room: EngineAudioMixer.Room = .{
    .delay_ms = 190,
    .feedback = 0.5,
    .wet = 0.35,
    .damp = 0.25,
};
const forest_room_heard = 5;
const cliff_room_heard = 4;
const relic_room_heard = 4;

fn nightness(day_hour: f32) f32 {
    if (day_hour >= hour.dark_from or day_hour < hour.dark_to) return 1;
    if (day_hour >= hour.dusk_fade_from) {
        return (day_hour - hour.dusk_fade_from) / hour.dusk_fade_hours;
    }
    if (day_hour < hour.dawn_fade_to) return hour.dawn_fade_to - day_hour;
    return 0;
}

pub fn room_of(near: ground.Near) EngineAudioMixer.Room {
    const parts = [_]struct { EngineAudioMixer.Room, f32 }{
        .{
            forest_room,
            Heard.closeness(near[@backingInt(ground.Place.forest)], forest_room_heard),
        },
        .{
            cliff_room,
            Heard.closeness(near[@backingInt(ground.Place.cliff)], cliff_room_heard),
        },
        .{
            relic_room,
            Heard.closeness(near[@backingInt(ground.Place.relic)], relic_room_heard),
        },
    };
    var sum: f32 = 0;
    for (parts) |part| sum += part[1];
    const scale = if (sum > 1) 1 / sum else 1;
    const open = 1 - @min(sum, 1);
    var room: EngineAudioMixer.Room = .{
        .delay_ms = meadow_room.delay_ms * open,
        .feedback = meadow_room.feedback * open,
        .wet = meadow_room.wet * open,
        .damp = meadow_room.damp * open,
    };
    for (parts) |part| {
        const weight = part[1] * scale;
        room.delay_ms += part[0].delay_ms * weight;
        room.feedback += part[0].feedback * weight;
        room.wet += part[0].wet * weight;
        room.damp += part[0].damp * weight;
    }
    return room;
}

pub fn set_beds(out: *Heard, where: Where, blow: f32) void {
    const rain = where.weather.rain();
    const near = where.near;
    const water = Heard.closeness(near[@backingInt(ground.Place.water)], water_bed_heard);
    const cliff = Heard.closeness(near[@backingInt(ground.Place.cliff)], cliff_heard);
    const relic = Heard.closeness(near[@backingInt(ground.Place.relic)], hum_heard);
    const water_pan = if (where.water) |offset| audio_sfx.pan_of(offset[0]) else 0;
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const drive = wind_drive(blow);
    const whistle = (blow - whistle_from) / (gust_full - whistle_from);
    out.levels.set(.air, .{ .gain = EngineAudioMixer.full, .drive = drive });
    out.levels.set(.whistle, .{
        .gain = EngineAudioMixer.full,
        .drive = EngineAudioMixer.gain_of(whistle),
    });
    out.levels.set(.rustle, rustle(where.crowns, blow));
    out.set_bed(.water, water, water_pan);
    out.set_bed(.insects, nightness(where.hour) * dry * 0.6, 0);
    out.levels.set(.cliff, .{ .gain = EngineAudioMixer.gain_of(cliff), .drive = drive });
    out.set_bed(.hum, relic * 0.8, 0);
    out.set_bed(.rain, rain, 0);
}

pub fn wind_drive(blow: f32) u8 {
    return EngineAudioMixer.gain_of(@sqrt(@min(blow, gust_full) / gust_full));
}

pub fn rustle(crowns: air.Crowns, blow: f32) EngineAudioMixer.Level {
    const wind_share = std.math.clamp((blow - calm_blow) / (rustle_full - calm_blow), 0, 1);
    const swell = @min(1, crowns.tipped * tip_swell) * tip_drive;
    return .{
        .gain = EngineAudioMixer.gain_of(crowns.around),
        .pan = @intFromFloat(std.math.clamp(
            crowns.side,
            -1,
            1,
        ) * audio_sfx.widest * engine_audio_panning.side),
        .drive = EngineAudioMixer.gain_of(wind_share * wind_share + swell),
    };
}

pub fn warmth(day_hour: f32, rain: f32) f32 {
    return 21 + 6 * @cos(std.math.tau * (day_hour - 15) / 24) - 3 * rain;
}

pub fn dolbear(celsius: f32) u8 {
    return @intFromFloat(std.math.clamp(7.2 * celsius - 32, 0, 255));
}

pub fn set_crickets(out: *Heard, where: Where, snapped: bool) void {
    const rain = where.weather.rain();
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const pond = Heard.closeness(
        where.near[@backingInt(ground.Place.water)],
        water_bed_heard,
    );
    const sing = nightness(where.hour) * dry * (1 - 0.5 * pond);
    // FIXME perf: values recomputed every tick whose inputs change on a tile change or slowly with
    //   the hour: this cosf even by day with sing = 0; set_crickets 5 hashes a tick for a 90 s
    //   epoch; Heard closeness and falloff ~10 times a tick (2 divss each, all from where.near);
    //   nightness twice, weather.rain() 3 times; caller.zig a `per_minute / 3600` divss per caller
    //   (20 a tick) and percent for non steady callers too
    //   fix: derive the near based values once per sounds() call; skip warmth when sing == 0 (check
    //   the listen tests); the / 3600 x 2^32 scale into the comptime table (may move a borderline
    //   roll: goldens)
    //   gain: 50-100 ns a tick; simpler
    const drive = dolbear(warmth(where.hour, rain));
    const epoch = where.tick / cricket_epoch;
    for (crickets, 0..) |bed, index| {
        const bits = EngineRng.hash(epoch, @intCast(cricket_salt + index));
        const away: f32 = @as(f32, @floatFromInt(bits % 100)) / 100;
        const hushed = snapped or (away < cricket_near and !where.still);
        const share = if (hushed) 0 else sing * (1 - 0.55 * away);
        out.levels.set(
            bed,
            .{
                .gain = EngineAudioMixer.gain_of(share),
                .pan = Heard.scatter(bits >> 8),
                .drive = drive,
            },
        );
    }
}
