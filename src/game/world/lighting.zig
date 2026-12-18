//! time of day and the light it casts: ambient color keyframes over 24 hours, light sources

const std = @import("std");

// a whole day lasts 6 minutes of play at 60 ticks per second
pub const ticks_per_hour = 900;
pub const ticks_per_day = engine_daylight.hours_per_day * ticks_per_hour;
pub const start_hour = 8;

const engine_daylight = @import("engine:daylight.zig");

const engine_shader_layout = @import("engine:shader/layout.zig");

const engine_vecmath = @import("engine:vecmath.zig");
const night: engine_daylight.Rgb = .{ 0.22, 0.25, 0.45 };
const day_sky: engine_daylight.Rgb = .{ 0.62, 0.64, 0.78 };
const day_sun: engine_daylight.Rgb = .{ 0.5, 0.45, 0.35 };

// by day sky + sun is full light (the art as painted), sky alone is one ramp step darker, so
// shadows read as shadows
const keys = [_]engine_daylight.Key{
    .{ .hour = 0, .sky = night, .sun = engine_daylight.dark },
    .{ .hour = 5, .sky = .{ 0.25, 0.27, 0.45 }, .sun = engine_daylight.dark },
    .{ .hour = 6.5, .sky = .{ 0.5, 0.42, 0.5 }, .sun = .{ 0.45, 0.3, 0.15 } },
    .{ .hour = 8, .sky = day_sky, .sun = day_sun },
    .{ .hour = 17, .sky = day_sky, .sun = day_sun },
    .{ .hour = 19, .sky = .{ 0.55, 0.4, 0.42 }, .sun = .{ 0.5, 0.3, 0.15 } },
    .{ .hour = 20.5, .sky = .{ 0.3, 0.3, 0.5 }, .sun = engine_daylight.dark },
    .{ .hour = 24, .sky = night, .sun = engine_daylight.dark },
};

// the renderer's shadow map reaches max_sun_shadow; the light shader's march needs y + 1 > 0
const sun_path: engine_daylight.SunPath = .{
    .sunrise = 6,
    .sunset = 20,
    .noon_elevation = 55.0 * std.math.rad_per_deg,
    .max_shadow = engine_shader_layout.max_sun_shadow,
    .north_squash = 0.5,
};

pub fn hour_of(day_tick: u32) f32 {
    return @as(f32, @floatFromInt(day_tick % ticks_per_day)) / ticks_per_hour;
}

pub fn ambient(hour: f32) engine_daylight.Rgb {
    return engine_daylight.at(&keys, hour, "sky");
}

pub fn sun(hour: f32) engine_daylight.Rgb {
    return engine_daylight.at(&keys, hour, "sun");
}

pub fn sun_shadow(hour: f32) [2]f32 {
    return engine_daylight.sun_shadow(sun_path, hour);
}

// FIXME perf: interpolates the whole sun (a key scan, an fdiv, 2 fmodf per daylight.at) and
//   compares with mem.eql, for an answer that changes twice a day; callers: system/world/use.zig
//   shied per shy mob per tick (every kind but the tripod), card/Worn.zig, view/form/vampire.zig
//   fix: `hour <= night_end or hour >= night_start`, both bounds derived at comptime from the sun
//   keys, with a test over every tick of the day (the probe matched all 21600 ticks); in shied test
//   `uses.flares` empty before is_night
//   gain: 4.5 -> 1.5 ns release, 32.5 -> 2.5 ns debug a call (measured): ~30 ns a tick release, 0.3
//   us debug at 10 awake mobs
pub fn is_night(hour: f32) bool {
    return std.mem.eql(f32, &sun(hour), &engine_daylight.dark);
}

pub fn by_night(color: u32, hour: f32) u32 {
    return engine_daylight.by_night(color, sun(hour));
}

pub const sunflower_glow = struct {
    pub const radius = 22;
    pub const color = 0x806820;
};

test "night is where the sun is down" {
    try std.testing.expect(is_night(0));
    try std.testing.expect(is_night(4.9));
    try std.testing.expect(is_night(21));
    try std.testing.expect(is_night(23.5));
    try std.testing.expect(!is_night(12));
    try std.testing.expect(!is_night(6.5));
    try std.testing.expect(!is_night(19));
    try std.testing.expect(is_night(20.5) and !is_night(20.4));
}

test "sky and sun keyframes" {
    const t = std.testing;
    try t.expectEqual(day_sky, ambient(12));
    try t.expectEqual(day_sun, sun(12));
    try t.expectEqual(engine_daylight.dark, sun(0));
    try t.expectEqual(ambient(0), ambient(24));
    // full light in the sun at noon, one ramp step darker in the shade
    for (ambient(12), sun(12)) |a, b| try t.expect(a + b >= 1);
    const shade = ambient(12);
    const luma = engine_daylight.luma(shade);
    try t.expect(luma > 0.45 and luma < 0.75);
    // continuous across every key
    for (keys[1 .. keys.len - 1]) |k| {
        const before = .{ ambient(k.hour - 0.001), sun(k.hour - 0.001) };
        const after = .{ ambient(k.hour + 0.001), sun(k.hour + 0.001) };
        inline for (0..2) |j| for (before[j], after[j]) |a, b| try t.expect(@abs(a - b) < 0.01);
    }
}

test "shadows turn with the sun and shrink toward noon" {
    const t = std.testing;
    const morning = sun_shadow(7);
    const noon = sun_shadow(13);
    const evening = sun_shadow(19);
    try t.expect(morning[0] < -1 and evening[0] > 1);
    try t.expect(@abs(noon[0]) < 0.1 and noon[1] < 0);
    const length = struct {
        fn of(offset: [2]f32) f32 {
            return engine_vecmath.len(offset);
        }
    }.of;
    try t.expect(length(noon) < 0.5 and length(morning) > length(noon));
    // the light shader needs the march to keep moving on screen: y + 1 stays positive
    for (0..48) |i| try t.expect(sun_shadow(@as(f32, @floatFromInt(i)) / 2)[1] > -0.9);
}

test "carried lights burn at night only" {
    try std.testing.expectEqual(@as(u32, 0xffb060), by_night(0xffb060, 0));
    try std.testing.expectEqual(@as(u32, 0), by_night(0xffb060, 12));
}

test "clock" {
    try std.testing.expectEqual(@as(f32, 0), hour_of(0));
    try std.testing.expectEqual(@as(f32, 1.5), hour_of(ticks_per_hour * 3 / 2));
    try std.testing.expectEqual(@as(f32, 0), hour_of(ticks_per_day));
}
