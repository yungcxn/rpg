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

    pub fn of(s: State, k: Kind) f32 {
        return if (s.kind == k) s.strength else 0;
    }

    // rain falls in rain and in storms
    pub fn rain(s: State) f32 {
        return s.of(.rain) + s.of(.storm);
    }

    // the wind's strength, times the usual gusts: 1 on a calm day, 2 in a full windy spell
    // (what the shaders sway the grass and crowns by)
    pub fn gusts(s: State) f32 {
        return 1 + s.of(.windy);
    }
};

const Spell = struct { kind: Kind, start: f32, hours: f32 };

const fade_hours = 1.0;
// shares of days, percent: the rest is clear
const rain_percent = 20;
const storm_percent = 8;
const fog_percent = 12;
const windy_percent = 10;

fn mix(v0: u32, salt: u32) u32 {
    var v = v0 *% 0x9E3779B1 +% salt *% 0x85EBCA77;
    v = (v ^ v >> 15) *% 0x2C1B3C6D;
    return v ^ v >> 12;
}

fn spell_of(day: u32) Spell {
    const v = mix(day, 21);
    const roll = v % 100;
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
    const a: f32 = @floatFromInt(v >> 8 & 255);
    const b: f32 = @floatFromInt(v >> 16 & 255);
    // fog lies in the early morning, the rest comes any time
    if (kind == .fog) return .{ .kind = kind, .start = 3 + a / 255 * 2, .hours = 3 + b / 255 * 2 };
    return .{ .kind = kind, .start = a / 255 * 24, .hours = 2 + b / 255 * 4 };
}

// the weather on day `day` at `hour`: today's spell, or yesterday's running past midnight
pub fn at(day: u32, hour: f32) State {
    var best: State = .{};
    for ([_]u32{ 0, 1 }) |back| {
        if (back > day) continue;
        const s = spell_of(day - back);
        if (s.kind == .clear) continue;
        const t = hour + @as(f32, @floatFromInt(back)) * 24 - s.start;
        if (t < 0 or t > s.hours) continue;
        const k = std.math.clamp(@min(t, s.hours - t) / fade_hours, 0, 1);
        if (k > best.strength) best = .{ .kind = s.kind, .strength = k };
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
const flash_sky: Rgb = .{ 0.95, 0.95, 1.0 };

pub const Light = struct { sky: Rgb, sun: Rgb };

// the day's light under the weather; a lightning flash lights everything for a moment
pub fn light(s: State, tick: u32, sky: Rgb, sun: Rgb) Light {
    const dim = s.of(.rain) * rain_dim + s.of(.storm) * storm_dim + s.of(.fog) * fog_dim;
    const cover = s.rain() + s.of(.fog) * 0.5;
    const gray = (sky[0] + sky[1] + sky[2]) / 3;
    var out: Light = undefined;
    for (&out.sky, sky, &out.sun, sun) |*o, c, *os, cs| {
        const grayed = c + (gray - c) * gray_share * @min(cover, 1);
        o.* = grayed * (1 - dim);
        os.* = cs * (1 - @min(cover, 1));
    }
    if (flashing(s, tick)) out.sky = flash_sky;
    return out;
}

// lightning: a storm at full strength strikes every 8 to 15 s, a flash lasts a few ticks
const strike_window = 600;
const flash_ticks = 5;
const storm_strikes = 0.6;

fn strike_in(window: u32) u32 {
    return mix(window, 22) % (strike_window - 120);
}

// ticks from the flash to its thunder: 0.4 s (overhead) to 2.5 s (far)
pub fn thunder_delay(window: u32) u32 {
    return 24 + mix(window, 23) % 126;
}

pub fn flashing(s: State, tick: u32) bool {
    if (s.of(.storm) < storm_strikes) return false;
    const off = tick % strike_window;
    const at_ = strike_in(tick / strike_window);
    return off >= at_ and off < at_ + flash_ticks;
}

// the thunder heard this tick, if any: how near it struck (1 = overhead, 0 = far)
pub fn thunder(s: State, tick: u32) ?f32 {
    if (s.of(.storm) < storm_strikes) return null;
    const window = tick / strike_window;
    const off = tick % strike_window;
    const d = thunder_delay(window);
    if (off != strike_in(window) + d) return null;
    return 1 - @as(f32, @floatFromInt(d - 24)) / 126;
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
