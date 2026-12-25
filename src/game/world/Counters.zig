//! what the land remembers, a counter each: hour, day, tide, moon, river, wet ground

const std = @import("std");
const trig = @import("engine:trig.zig");
const lighting = @import("lighting.zig");
const weather = @import("weather.zig");

const Counters = @This();

// from one high water to the next, 12.42 hours: it comes at another hour each day
const tide_ticks = 11_178;
// from one new moon to the next: the moon passes over once in two tides, so it falls behind the
// sun by a whole turn in this many ticks and a full moon's flood comes at noon and midnight
const moon_ticks = @divFloor(
    lighting.ticks_per_day * 2 * tide_ticks,
    2 * tide_ticks - lighting.ticks_per_day,
);

// a wet week fills the river, six dry days empty it (over 2000 days: low on 7 of 10, near full
// on 1 of 50)
const river_full = 6 * lighting.ticks_per_day;
const river_rise = 16;
const river_fall = 1;

// the level of a common high water, and of a full moon's; low water is 0
const common_flood = 0.82;
const full_moon_flood = 1.36;

const start_moon = @divFloor(moon_ticks * 3, 14);
const start_tide = tide: {
    const sun_turn = @as(comptime_float, lighting.start_hour) / 24.0;
    const moon_turn = 3.0 / 14.0;
    break :tide @round(2 * (sun_turn - moon_turn) * tide_ticks);
};

day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
day: u32 = 0,
// 0 at high water
tide: u32 = start_tide,
// 0 at new moon
moon: u32 = start_moon,
river: u32 = 0,
wetness: u16 = 0,

/// a tick goes by
pub fn step(self: *Counters) void {
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
    if (self.day_tick == 0) self.day += 1;
    self.tide = (self.tide + 1) % tide_ticks;
    self.moon = (self.moon + 1) % moon_ticks;
}

/// a tick of `rain`, 0 to 1, on the ground and into the river
pub fn soak(self: *Counters, rain: f32) void {
    const soaked: u16 = @intFromFloat(@round(rain * weather.wet_full));
    self.wetness = if (soaked > self.wetness)
        @min(soaked, self.wetness + weather.soak_per_tick)
    else
        self.wetness -| weather.dry_per_tick;

    const inflow: u32 = @intFromFloat(@round(rain * river_rise));
    self.river = if (inflow > 0)
        @min(river_full, self.river + inflow)
    else
        self.river -| river_fall;
}

pub fn hour(self: *const Counters) f32 {
    return lighting.hour_of(self.day_tick);
}

/// another hour of the same day: tide and moon stand where they do at that hour
pub fn set_hour(self: *Counters, hours: f32) void {
    const day_tick: u32 = @intFromFloat(@mod(hours, 24) * lighting.ticks_per_hour);
    const shift = @as(i32, @intCast(day_tick)) - @as(i32, @intCast(self.day_tick));
    self.day_tick = day_tick;
    self.tide = shifted(self.tide, shift, tide_ticks);
    self.moon = shifted(self.moon, shift, moon_ticks);
}

/// `turn` of the way from one high water to the next
pub fn set_tide(self: *Counters, turn: f32) void {
    self.tide = @intFromFloat(@mod(turn, 1) * tide_ticks);
}

/// `turn` of the way from one new moon to the next: 0.5 is full
pub fn set_moon(self: *Counters, turn: f32) void {
    self.moon = @intFromFloat(@mod(turn, 1) * moon_ticks);
}

fn shifted(counter: u32, shift: i32, cycle: u31) u32 {
    return @intCast(@mod(@as(i32, @intCast(counter)) + shift, cycle));
}

/// how high the sea stands: 0 at low water, a full moon's flood climbs highest
pub fn sea_level(self: *const Counters) f32 {
    const full_moon: f32 = @floatCast(@max(0, -turn_cos(self.moon, moon_ticks)));
    const flood = common_flood + (full_moon_flood - common_flood) * full_moon;
    const share: f32 = @floatCast((1 + turn_cos(self.tide, tide_ticks)) / 2);
    return flood * share;
}

pub fn sea_rises(self: *const Counters) bool {
    return self.tide >= tide_ticks / 2;
}

/// 0 low to 1 full
pub fn river_share(self: *const Counters) f32 {
    return @as(f32, @floatFromInt(self.river)) / river_full;
}

fn turn_cos(counter: u32, cycle: comptime_int) f64 {
    return trig.cos(@as(f64, @floatFromInt(counter)) * (std.math.tau / @as(f64, cycle)));
}

const t = std.testing;

test "every cycle comes round whole, the tide at another hour each day" {
    var counters: Counters = .{};
    const start = counters;
    for (0..lighting.ticks_per_day) |_| counters.step();
    try t.expectEqual(start.day_tick, counters.day_tick);
    try t.expectEqual(start.day + 1, counters.day);
    try t.expectEqual((start.tide + lighting.ticks_per_day) % tide_ticks, counters.tide);
    for (lighting.ticks_per_day..moon_ticks) |_| counters.step();
    try t.expectEqual(start.moon, counters.moon);
}

test "one tide falls to 0 and climbs back, never a jump" {
    var counters: Counters = .{ .tide = 0 };
    var before = counters.sea_level();
    for (1..tide_ticks + 1) |tick| {
        counters.step();
        const level = counters.sea_level();
        try t.expect(@abs(level - before) < 0.001);
        if (tick < tide_ticks / 2) try t.expect(level <= before and !counters.sea_rises());
        before = level;
    }
    counters.tide = tide_ticks / 2;
    try t.expectApproxEqAbs(0, counters.sea_level(), 0.001);
}

test "the full moon's flood is the highest and comes at noon and midnight" {
    var counters: Counters = .{};
    var highest: f32 = 0;
    var highest_hour: f32 = 0;
    for (0..moon_ticks) |_| {
        counters.step();
        const level = counters.sea_level();
        if (level <= highest) continue;
        highest = level;
        highest_hour = counters.hour();
    }
    try t.expectApproxEqAbs(full_moon_flood, highest, 0.01);
    try t.expect(@abs(@mod(highest_hour + 6, 12) - 6) < 0.5);
    const half: Counters = .{ .tide = 0, .moon = moon_ticks / 4 };
    try t.expectApproxEqAbs(common_flood, half.sea_level(), 0.01);
}

test "every full moon for two years finds the tide where the sun is" {
    const start: Counters = .{};
    const half_day = lighting.ticks_per_day / 2;
    for (0..25) |month| {
        const ticks = month * moon_ticks + moon_ticks / 2 - start.moon;
        const tide: f32 = @floatFromInt((start.tide + ticks) % tide_ticks);
        const sun: f32 = @floatFromInt((start.day_tick + ticks) % half_day);
        const apart = tide / tide_ticks - sun / half_day;
        try t.expect(@abs(apart - @round(apart)) < 0.01);
    }
}

test "another hour and back leaves every counter as it was" {
    var hour_wanted: f32 = 0;
    while (hour_wanted < 24) : (hour_wanted += 0.25) {
        var counters: Counters = .{};
        var walked = counters;
        counters.set_hour(hour_wanted);
        if (hour_wanted >= lighting.start_hour) {
            while (walked.day_tick != counters.day_tick) walked.step();
            try t.expectEqual(walked, counters);
        }
        counters.set_hour(lighting.start_hour);
        try t.expectEqual(Counters{}, counters);
    }
}

test "the river fills over days of rain and falls slowly" {
    var counters: Counters = .{};
    var highest: f32 = 0;
    var low_days: u32 = 0;
    const days = 150;
    for (0..days) |_| {
        for (0..lighting.ticks_per_day) |_| {
            counters.step();
            const before = counters.river;
            counters.soak(weather.at(counters.day, counters.hour()).rain());
            try t.expect(counters.river + river_fall >= before);
        }
        highest = @max(highest, counters.river_share());
        low_days += @intFromBool(counters.river_share() < 0.3);
    }
    try t.expect(low_days > days / 2 and highest > 0.5);

    counters.river = river_full;
    for (0..lighting.ticks_per_day) |_| counters.soak(0);
    try t.expectApproxEqAbs(5.0 / 6.0, counters.river_share(), 0.001);
}
