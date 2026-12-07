//! time of day and the light it casts: ambient color keyframes over 24 hours, light sources

const std = @import("std");
const art = @import("../art/art.zig");

// a whole day lasts 6 minutes of play at 60 ticks per second
pub const ticks_per_hour = 900;
pub const hours_per_day = 24;
pub const ticks_per_day = hours_per_day * ticks_per_hour;
pub const start_hour = 8;

const Rgb = [3]f32;
const dark: Rgb = .{ 0, 0, 0 };
const night: Rgb = .{ 0.22, 0.25, 0.45 };
const day_sky: Rgb = .{ 0.62, 0.64, 0.78 };
const day_sun: Rgb = .{ 0.5, 0.45, 0.35 };

// sky light everywhere and sunlight where nothing blocks it, linear between keys, wraps at
// midnight. by day sky + sun is full light (the art as painted), sky alone is one ramp step
// darker, so shadows read as shadows
const Key = struct { hour: f32, sky: Rgb, sun: Rgb };
const keys = [_]Key{
    .{ .hour = 0, .sky = night, .sun = dark },
    .{ .hour = 5, .sky = .{ 0.25, 0.27, 0.45 }, .sun = dark },
    .{ .hour = 6.5, .sky = .{ 0.5, 0.42, 0.5 }, .sun = .{ 0.45, 0.3, 0.15 } },
    .{ .hour = 8, .sky = day_sky, .sun = day_sun },
    .{ .hour = 17, .sky = day_sky, .sun = day_sun },
    .{ .hour = 19, .sky = .{ 0.55, 0.4, 0.42 }, .sun = .{ 0.5, 0.3, 0.15 } },
    .{ .hour = 20.5, .sky = .{ 0.3, 0.3, 0.5 }, .sun = dark },
    .{ .hour = 24, .sky = night, .sun = dark },
};

// the sun rises in the east (right), stands in the south at noon, sets in the west
const sunrise = 6.0;
const sunset = 20.0;
const noon_elevation = 55.0 * std.math.rad_per_deg;
// longest shadow per art px of height, at dawn and dusk (the renderer's shadow map reaches
// this far)
const max_shadow = art.max_sun_shadow;
// shadows toward the north (up the screen) fall behind their caster in this view: halved,
// and the light shader's march needs y + 1 > 0
const north_squash = 0.5;
// the lowest sun the shadow math accepts, radians (keeps tan finite at the horizon)
const min_elevation = 0.01;

pub fn hour_of(day_tick: u32) f32 {
    return @as(f32, @floatFromInt(day_tick % ticks_per_day)) / ticks_per_hour;
}

fn at(hour: f32, comptime field: []const u8) Rgb {
    const wrapped = @mod(hour, hours_per_day);
    for (keys[1..], 1..) |next, index| {
        if (wrapped <= next.hour) {
            const prev = keys[index - 1];
            const blend = (wrapped - prev.hour) / (next.hour - prev.hour);

            var out: Rgb = undefined;
            for (&out, @field(prev, field), @field(next, field)) |*channel, from, to| {
                channel.* = from + (to - from) * blend;
            }
            return out;
        }
    }
    return @field(keys[0], field);
}

pub fn ambient(hour: f32) Rgb {
    return at(hour, "sky");
}

pub fn sun(hour: f32) Rgb {
    return at(hour, "sun");
}

// ground offset of a shadow per art px of height: west in the morning, north (up) at noon,
// east in the evening, long when the sun is low
pub fn sun_shadow(hour: f32) [2]f32 {
    const into_day = @mod(hour, hours_per_day) - sunrise;
    const progress = std.math.clamp(into_day / (sunset - sunrise), 0, 1);
    const angle = progress * std.math.pi;
    const elevation = @max(noon_elevation * @sin(angle), min_elevation);
    const length = @min(1 / @tan(elevation), max_shadow);
    return .{ -@cos(angle) * length, -@sin(angle) * length * north_squash };
}

// sun luma at which a carried light is fully out
const off_in_sun = 0.25;
const luma_red = 0.3;
const luma_green = 0.59;
const luma_blue = 0.11;
const channel_max = 255;

pub fn is_night(hour: f32) bool {
    return std.mem.eql(f32, &sun(hour), &dark);
}

// a carried light's color at an hour: full at night, fading out as the sun comes up, so it
// does not wash out the shadows of the day
pub fn by_night(color: u32, hour: f32) u32 {
    const sunlight = sun(hour);
    const luma = sunlight[0] * luma_red + sunlight[1] * luma_green + sunlight[2] * luma_blue;
    const burn = 1 - std.math.clamp(luma / off_in_sun, 0, 1);

    var out: u32 = 0;
    inline for (.{ 16, 8, 0 }) |shift| {
        const channel: f32 = @floatFromInt(color >> shift & channel_max);
        out |= @as(u32, @intFromFloat(@round(channel * burn))) << shift;
    }
    return out;
}

pub const sunflower_glow = struct {
    pub const radius = 22;
    pub const color = 0x806820;
};

test "night is where the sun is down" {
    try std.testing.expect(is_night(0) and is_night(4.9) and is_night(21) and is_night(23.5));
    try std.testing.expect(!is_night(12) and !is_night(6.5) and !is_night(19));
    try std.testing.expect(is_night(20.5) and !is_night(20.4));
}

test "sky and sun keyframes" {
    const t = std.testing;
    try t.expectEqual(day_sky, ambient(12));
    try t.expectEqual(day_sun, sun(12));
    try t.expectEqual(dark, sun(0));
    try t.expectEqual(ambient(0), ambient(24));
    // full light in the sun at noon, one ramp step darker in the shade
    for (ambient(12), sun(12)) |a, b| try t.expect(a + b >= 1);
    const shade = ambient(12);
    const luma = shade[0] * luma_red + shade[1] * luma_green + shade[2] * luma_blue;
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
            return @sqrt(offset[0] * offset[0] + offset[1] * offset[1]);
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
