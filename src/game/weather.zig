// the weather: a spell per in game day, picked from the day number (deterministic, no rng
// state): rain, a thunderstorm, morning fog or a windy spell, most days clear. a spell
// fades in and out over `fade_hours`. it only changes the look and the sound: the sky dims
// and grays, the sun goes behind clouds, lightning flashes in storms and thunder follows
// later the farther away it struck.
const std = @import("std");

pub const Kind = enum { clear, rain, storm, fog, windy };

pub const State = struct {
    kind: Kind = .clear,
    // 0 = none yet, 1 = full
    strength: f32 = 0,

    pub fn of(self: State, kind: Kind) f32 {
        return if (self.kind == kind) self.strength else 0;
    }

    // rain falls in rain and in storms
    pub fn rain(self: State) f32 {
        return self.of(.rain) + self.of(.storm);
    }

    // the wind's strength, times the usual gusts: 1 on a calm day, 2 in a full windy spell
    // (what the shaders sway the grass and crowns by)
    pub fn gusts(self: State) f32 {
        return 1 + self.of(.windy);
    }
};

const Spell = struct { kind: Kind, start: f32, hours: f32 };

const fade_hours = 1.0;
// shares of days, percent: the rest is clear
const rain_percent = 20;
const storm_percent = 8;
const fog_percent = 12;
const windy_percent = 10;

const hash_seed_mul = 0x9E3779B1;
const hash_salt_mul = 0x85EBCA77;
const hash_fold_mul = 0x2C1B3C6D;
const hash_shift_first = 15;
const hash_shift_last = 12;

const day_salt = 21;
const strike_salt = 22;
const thunder_salt = 23;

const hours_per_day = 24;
const byte_max = 255;
const start_shift = 8;
const length_shift = 16;

const fog_start_hour = 3;
const fog_start_span = 2;
const fog_length_min = 3;
const fog_length_span = 2;
const spell_length_min = 2;
const spell_length_span = 4;

fn mix(seed: u32, salt: u32) u32 {
    var hash = seed *% hash_seed_mul +% salt *% hash_salt_mul;
    hash = (hash ^ hash >> hash_shift_first) *% hash_fold_mul;
    return hash ^ hash >> hash_shift_last;
}

fn spell_of(day: u32) Spell {
    const hash = mix(day, day_salt);
    const roll = hash % 100;
    const kind: Kind = if (roll < rain_percent)
        .rain
    else if (roll < rain_percent + storm_percent)
        .storm
    else if (roll < rain_percent + storm_percent + fog_percent)
        .fog
    else if (roll < rain_percent + storm_percent + fog_percent + windy_percent)
        .windy
    else
        .clear;
    const start_roll: f32 = @floatFromInt(hash >> start_shift & byte_max);
    const length_roll: f32 = @floatFromInt(hash >> length_shift & byte_max);

    // fog lies in the early morning, the rest comes any time
    if (kind == .fog) return .{
        .kind = kind,
        .start = fog_start_hour + start_roll / byte_max * fog_start_span,
        .hours = fog_length_min + length_roll / byte_max * fog_length_span,
    };
    return .{
        .kind = kind,
        .start = start_roll / byte_max * hours_per_day,
        .hours = spell_length_min + length_roll / byte_max * spell_length_span,
    };
}

// the weather on day `day` at `hour`: today's spell, or yesterday's running past midnight
pub fn at(day: u32, hour: f32) State {
    var best: State = .{};
    for ([_]u32{ 0, 1 }) |back| {
        if (back > day) continue;
        const spell = spell_of(day - back);
        if (spell.kind == .clear) continue;

        const into = hour + @as(f32, @floatFromInt(back)) * 24 - spell.start;
        if (into < 0 or into > spell.hours) continue;

        const fade = std.math.clamp(@min(into, spell.hours - into) / fade_hours, 0, 1);
        if (fade > best.strength) best = .{ .kind = spell.kind, .strength = fade };
    }
    return best;
}

const Rgb = [3]f32;

// overcast: how much rain and storm dim and gray the sky and hide the sun
// (rain and storm keep the sky in the one step darker band at any daylight hour)
const rain_dim = 0.15;
const storm_dim = 0.22;
const fog_dim = 0.15;
const gray_share = 0.6;
const fog_cover_share = 0.5;
const flash_sky: Rgb = .{ 0.95, 0.95, 1.0 };

pub const Light = struct { sky: Rgb, sun: Rgb };

// the day's light under the weather; a lightning flash lights everything for a moment
pub fn light(state: State, tick: u32, sky: Rgb, sun: Rgb) Light {
    const dim = state.of(.rain) * rain_dim + state.of(.storm) * storm_dim +
        state.of(.fog) * fog_dim;
    const cover = state.rain() + state.of(.fog) * fog_cover_share;
    const gray = (sky[0] + sky[1] + sky[2]) / 3;

    var out: Light = undefined;
    for (&out.sky, sky, &out.sun, sun) |*out_sky, sky_channel, *out_sun, sun_channel| {
        const grayed = sky_channel + (gray - sky_channel) * gray_share * @min(cover, 1);
        out_sky.* = grayed * (1 - dim);
        out_sun.* = sun_channel * (1 - @min(cover, 1));
    }

    if (flashing(state, tick)) out.sky = flash_sky;
    return out;
}

// lightning: a storm at full strength strikes every 8 to 15 s, a flash lasts a few ticks
const strike_window = 600;
const flash_ticks = 5;
const storm_strikes = 0.6;
const strike_margin = 120;
const thunder_delay_min = 24;
const thunder_delay_span = 126;

fn strike_in(window: u32) u32 {
    return mix(window, strike_salt) % (strike_window - strike_margin);
}

// ticks from the flash to its thunder: 0.4 s (overhead) to 2.5 s (far)
pub fn thunder_delay(window: u32) u32 {
    return thunder_delay_min + mix(window, thunder_salt) % thunder_delay_span;
}

pub fn flashing(state: State, tick: u32) bool {
    if (state.of(.storm) < storm_strikes) return false;

    const offset = tick % strike_window;
    const strike = strike_in(tick / strike_window);
    return offset >= strike and offset < strike + flash_ticks;
}

// the thunder heard this tick, if any: how near it struck (1 = overhead, 0 = far)
pub fn thunder(state: State, tick: u32) ?f32 {
    if (state.of(.storm) < storm_strikes) return null;

    const window = tick / strike_window;
    const offset = tick % strike_window;
    const delay = thunder_delay(window);
    if (offset != strike_in(window) + delay) return null;

    return 1 - @as(f32, @floatFromInt(delay - thunder_delay_min)) / thunder_delay_span;
}

test "most days are clear, every kind comes, spells fade in and out" {
    const t = std.testing;
    var count = std.enums.EnumArray(Kind, u32).initFill(0);
    for (0..1000) |d| count.getPtr(spell_of(@intCast(d)).kind).* += 1;
    try t.expect(count.get(.clear) > 400 and count.get(.clear) < 600);
    for (std.enums.values(Kind)) |k| try t.expect(count.get(k) > 30);
    // find a rain day and walk through its spell
    var day: u32 = 0;
    while (spell_of(day).kind != .rain) day += 1;
    const s = spell_of(day);
    if (s.start + s.hours < 24) {
        try t.expectEqual(@as(f32, 0), at(day, s.start - 0.1).strength);
        try t.expect(at(day, s.start + 0.3).strength < 0.5);
        try t.expect(at(day, s.start + s.hours / 2).strength > 0.9);
        try t.expectEqual(Kind.rain, at(day, s.start + s.hours / 2).kind);
    }
}

test "fog lies in the morning" {
    for (0..500) |d| {
        const s = spell_of(@intCast(d));
        if (s.kind == .fog) try std.testing.expect(s.start >= 3 and s.start + s.hours <= 10);
    }
}

test "rain dims and grays the sky and hides the sun, clear weather changes nothing" {
    const t = std.testing;
    const sky: Rgb = .{ 0.62, 0.64, 0.78 };
    const sun: Rgb = .{ 0.5, 0.45, 0.35 };
    const clear = light(.{}, 0, sky, sun);
    try t.expectEqual(sky, clear.sky);
    try t.expectEqual(sun, clear.sun);
    const wet = light(.{ .kind = .rain, .strength = 1 }, 0, sky, sun);
    try t.expect(wet.sky[2] < sky[2] and wet.sky[2] - wet.sky[0] < sky[2] - sky[0]);
    try t.expectEqual(@as(f32, 0), wet.sun[0]);
}

test "storms flash now and then, thunder follows each flash later" {
    const t = std.testing;
    const storm: State = .{ .kind = .storm, .strength = 1 };
    var flashes: u32 = 0;
    var thunders: u32 = 0;
    var last_flash: ?u32 = null;
    for (0..60 * 60) |i| {
        const tick: u32 = @intCast(i);
        if (flashing(storm, tick) and !flashing(storm, tick -% 1)) {
            flashes += 1;
            last_flash = tick;
        }
        if (thunder(storm, tick)) |near| {
            thunders += 1;
            try t.expect(near >= 0 and near <= 1);
            try t.expect(tick - last_flash.? >= 24);
        }
    }
    try t.expect(flashes >= 4 and flashes <= 8);
    try t.expectEqual(flashes, thunders);
    for (0..60 * 60) |i| try t.expect(!flashing(.{ .kind = .rain, .strength = 1 }, @intCast(i)));
}
