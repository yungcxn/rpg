//! the ambience beds: wind, water, rain, crickets and rustle, their levels per place

pub const std = @import("std");
pub const engine = @import("engine");
pub const air = @import("../../world/air.zig");
pub const sfx = @import("../sfx.zig");
pub const overworld = @import("../../world/overworld.zig");
pub const ambience = @import("../ambience.zig");
pub const roll = @import("engine").roll;

pub const Heard = ambience.Heard;
pub const Where = ambience.Where;
pub const Hours = ambience.Hours;
pub const gain_of = Heard.gain_of;
pub const scatter = Heard.scatter;
pub const closeness = Heard.closeness;
pub const hash = roll.hash;
pub const ticks_per_second = roll.ticks_per_second;

pub const gust_full = 2.0;
pub const whistle_from = 0.9;
pub const calm_blow = 0.25;
pub const rustle_full = 1.5;
pub const tip_swell = 1.5;
pub const tip_drive = 0.6;
pub const cricket_epoch = 90 * ticks_per_second;
pub const cricket_salt = 60;
pub const cricket_near = 0.35;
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
pub const crickets = [_]Bed{ .cricket_a, .cricket_b, .cricket_c, .cricket_d, .cricket_e };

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
pub const water_bed_heard = 7;
pub const cliff_heard = 6;
pub const hum_heard = 5;

pub const meadow_room: Room = .{};
pub const forest_room: Room = .{ .delay_ms = 45, .feedback = 0.3, .wet = 0.25, .damp = 0.75 };
pub const cliff_room: Room = .{ .delay_ms = 150, .feedback = 0.3, .wet = 0.35, .damp = 0.45 };
pub const relic_room: Room = .{ .delay_ms = 190, .feedback = 0.5, .wet = 0.35, .damp = 0.25 };
pub const forest_room_heard = 5;
pub const cliff_room_heard = 4;
pub const relic_room_heard = 4;

pub fn nightness(hour: f32) f32 {
    if (hour >= Hours.dark_from or hour < Hours.dark_to) return 1;
    if (hour >= Hours.dusk_fade_from) {
        return (hour - Hours.dusk_fade_from) / Hours.dusk_fade_hours;
    }
    if (hour < Hours.dawn_fade_to) return Hours.dawn_fade_to - hour;
    return 0;
}

pub fn room_of(near: overworld.Near) Room {
    const parts = [_]struct { Room, f32 }{
        .{ forest_room, closeness(near[@backingInt(overworld.Place.forest)], forest_room_heard) },
        .{ cliff_room, closeness(near[@backingInt(overworld.Place.cliff)], cliff_room_heard) },
        .{ relic_room, closeness(near[@backingInt(overworld.Place.relic)], relic_room_heard) },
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

pub fn set_beds(out: *Heard, where: Where, blow: f32) void {
    const rain = where.weather.rain();
    const near = where.near;
    const water = closeness(near[@backingInt(overworld.Place.water)], water_bed_heard);
    const cliff = closeness(near[@backingInt(overworld.Place.cliff)], cliff_heard);
    const relic = closeness(near[@backingInt(overworld.Place.relic)], hum_heard);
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

pub fn wind_drive(blow: f32) u8 {
    return gain_of(@sqrt(@min(blow, gust_full) / gust_full));
}

pub fn rustle(c: air.Crowns, blow: f32) engine.Audio.Level {
    const wind_share = std.math.clamp((blow - calm_blow) / (rustle_full - calm_blow), 0, 1);
    const swell = @min(1, c.tipped * tip_swell) * tip_drive;
    return .{
        .gain = gain_of(c.around),
        .pan = @intFromFloat(std.math.clamp(c.side, -1, 1) * sfx.widest * sfx.side),
        .drive = gain_of(wind_share * wind_share + swell),
    };
}

pub fn warmth(hour: f32, rain: f32) f32 {
    return 21 + 6 * @cos(std.math.tau * (hour - 15) / 24) - 3 * rain;
}

pub fn dolbear(celsius: f32) u8 {
    return @intFromFloat(std.math.clamp(7.2 * celsius - 32, 0, 255));
}

pub fn set_crickets(out: *Heard, where: Where, snapped: bool) void {
    const rain = where.weather.rain();
    const dry = 1 - std.math.clamp(rain / quiet_in_rain, 0, 1);
    const pond = closeness(where.near[@backingInt(overworld.Place.water)], water_bed_heard);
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
