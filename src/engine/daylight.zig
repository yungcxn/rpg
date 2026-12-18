//! a day's light from keyframes: sky and sun blended by hour, the sun's shadow, lamps in sun

const std = @import("std");

pub const Rgb = [3]f32;
pub const dark: Rgb = .{ 0, 0, 0 };
pub const hours_per_day = 24;

/// sky light everywhere and sunlight where nothing blocks it, at an hour
pub const Key = struct { hour: f32, sky: Rgb, sun: Rgb };

/// `field` (sky or sun) at `hour`: linear between keys (the first at 0, the last at 24),
/// wrapping at midnight
pub fn at(comptime keys: []const Key, hour: f32, comptime field: []const u8) Rgb {
    // FIXME perf: every game hour comes from lighting.hour_of, already in [0, 24): this @mod (a
    //   compiler_rt fmodf, ~8 tsc) and sun_shadow's do nothing but cost, inside by_night 17 times a
    //   frame (FIXMEs at view/world/light.zig lights and world/lighting.zig is_night)
    //   fix: drop both @mod (assert hour < 24); bit exact for [0, 24)
    //   gain: ~25-40 ns per light: 0.2-0.6 us a night frame with the light FIXMEs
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

/// the sun's path: it rises in the east (right), stands in the south at noon, sets in the west
pub const SunPath = struct {
    sunrise: f32,
    sunset: f32,
    noon_elevation: f32,
    // longest shadow per art px of height, at dawn and dusk
    max_shadow: f32,
    // shadows toward the north (up the screen) fall behind their caster: shortened by this
    north_squash: f32,
};

// the lowest sun the shadow math accepts, radians (keeps tan finite at the horizon)
const min_elevation = 0.01;

/// ground offset of a shadow per art px of height: west in the morning, north (up) at noon,
/// east in the evening, long when the sun is low
pub fn sun_shadow(path: SunPath, hour: f32) [2]f32 {
    const into_day = @mod(hour, hours_per_day) - path.sunrise;
    const progress = std.math.clamp(into_day / (path.sunset - path.sunrise), 0, 1);
    const angle = progress * std.math.pi;
    const elevation = @max(path.noon_elevation * @sin(angle), min_elevation);
    const length = @min(1 / @tan(elevation), path.max_shadow);
    return .{ -@cos(angle) * length, -@sin(angle) * length * path.north_squash };
}

// sun luma at which a carried light is fully out
const off_in_sun = 0.25;
const luma_red = 0.3;
const luma_green = 0.59;
const luma_blue = 0.11;
const channel_max = 255;

pub fn luma(c: Rgb) f32 {
    return c[0] * luma_red + c[1] * luma_green + c[2] * luma_blue;
}

/// a carried light's color under `sunlight`: full in the dark, fading out as the sun comes
/// up, so it does not wash out the shadows of the day
pub fn by_night(color: u32, sunlight: Rgb) u32 {
    const burn = 1 - std.math.clamp(luma(sunlight) / off_in_sun, 0, 1);

    var out: u32 = 0;
    inline for (.{ 16, 8, 0 }) |shift| {
        const channel: f32 = @floatFromInt(color >> shift & channel_max);
        out |= @as(u32, @intFromFloat(@round(channel * burn))) << shift;
    }
    return out;
}
